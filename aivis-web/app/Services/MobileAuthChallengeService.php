<?php

namespace App\Services;

use App\Exceptions\ActiveMobileDeviceLimitReached;
use App\Exceptions\MobileAuthenticationRejected;
use App\Models\MobileAuthChallenge;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Laravel\Fortify\Contracts\TwoFactorAuthenticationProvider;
use Laravel\Fortify\Fortify;
use Laravel\Sanctum\NewAccessToken;

final class MobileAuthChallengeService
{
    public const TTL_MINUTES = 5;

    public const MAX_FAILED_ATTEMPTS = 5;

    public function __construct(
        private readonly MobilePersonalAccessTokenIssuer $issuer,
        private readonly MobileAccountEligibility $eligibility,
        private readonly TwoFactorAuthenticationProvider $twoFactorProvider,
    ) {
    }

    /** @return array{challenge_id: string, verification_methods: array<int, string>, expires_at: string} */
    public function create(User $user, string $deviceId, string $deviceName): array
    {
        return DB::transaction(function () use ($user, $deviceId, $deviceName): array {
            $lockedUser = User::query()
                ->whereKey($user->getKey())
                ->lockForUpdate()
                ->firstOrFail();

            $this->eligibility->assertEligible($lockedUser, true);
            $this->issuer->assertDeviceSlotAvailable($lockedUser, $deviceId);

            $challengeId = Str::random(64);
            $expiresAt = now()->addMinutes(self::TTL_MINUTES);

            MobileAuthChallenge::query()->create([
                'user_id' => $lockedUser->getKey(),
                'challenge_hash' => hash('sha256', $challengeId),
                'device_id' => $deviceId,
                'device_name' => $deviceName,
                'failed_attempts' => 0,
                'expires_at' => $expiresAt,
                'consumed_at' => null,
            ]);

            return [
                'challenge_id' => $challengeId,
                'verification_methods' => ['totp', 'recovery_code'],
                'expires_at' => $expiresAt->toIso8601String(),
            ];
        });
    }

    /**
     * @return array{user: User, issued: NewAccessToken}|array{failure: MobileAuthenticationRejected}
     */
    public function complete(string $challengeId, string $method, string $code): array
    {
        $challengeHash = hash('sha256', $challengeId);
        $candidate = MobileAuthChallenge::query()
            ->where('challenge_hash', $challengeHash)
            ->first();

        if ($candidate === null) {
            return ['failure' => new MobileAuthenticationRejected(
                401,
                'INVALID_CHALLENGE',
                'Tantangan autentikasi tidak valid atau sudah tidak berlaku.',
            )];
        }

        return DB::transaction(function () use ($candidate, $challengeHash, $method, $code): array {
            // Lock the user first so concurrent attempts for this account serialize consistently.
            $lockedUser = User::query()
                ->whereKey($candidate->user_id)
                ->lockForUpdate()
                ->first();

            $challenge = MobileAuthChallenge::query()
                ->whereKey($candidate->getKey())
                ->where('challenge_hash', $challengeHash)
                ->lockForUpdate()
                ->first();

            if ($lockedUser === null || $challenge === null) {
                return ['failure' => new MobileAuthenticationRejected(
                    401,
                    'INVALID_CHALLENGE',
                    'Tantangan autentikasi tidak valid atau sudah tidak berlaku.',
                )];
            }

            if ($challenge->consumed_at !== null || $challenge->expires_at->isPast()) {
                if ($challenge->consumed_at === null) {
                    $challenge->forceFill(['consumed_at' => now()])->save();
                }

                return ['failure' => new MobileAuthenticationRejected(
                    401,
                    'INVALID_CHALLENGE',
                    'Tantangan autentikasi tidak valid atau sudah tidak berlaku.',
                )];
            }

            try {
                $this->eligibility->assertEligible($lockedUser, true);
            } catch (MobileAuthenticationRejected) {
                $challenge->forceFill(['consumed_at' => now()])->save();

                return ['failure' => new MobileAuthenticationRejected(
                    401,
                    'INVALID_CHALLENGE',
                    'Tantangan autentikasi tidak valid atau sudah tidak berlaku.',
                )];
            }

            if ($challenge->failed_attempts >= self::MAX_FAILED_ATTEMPTS) {
                $challenge->forceFill(['consumed_at' => now()])->save();

                return ['failure' => new MobileAuthenticationRejected(
                    401,
                    'CHALLENGE_EXHAUSTED',
                    'Batas percobaan verifikasi telah tercapai. Silakan masuk kembali.',
                )];
            }

            $matchedRecoveryCode = null;
            $valid = false;

            if ($method === 'totp') {
                $valid = $this->verifyTotp($lockedUser, $code);
            } elseif ($method === 'recovery_code') {
                $matchedRecoveryCode = $this->matchingRecoveryCode($lockedUser, $code);
                $valid = $matchedRecoveryCode !== null;
            }

            if (! $valid) {
                $failedAttempts = $challenge->failed_attempts + 1;
                $challenge->forceFill([
                    'failed_attempts' => $failedAttempts,
                    'consumed_at' => $failedAttempts >= self::MAX_FAILED_ATTEMPTS ? now() : null,
                ])->save();

                return ['failure' => new MobileAuthenticationRejected(
                    401,
                    $failedAttempts >= self::MAX_FAILED_ATTEMPTS ? 'CHALLENGE_EXHAUSTED' : 'INVALID_CHALLENGE_CODE',
                    $failedAttempts >= self::MAX_FAILED_ATTEMPTS
                        ? 'Batas percobaan verifikasi telah tercapai. Silakan masuk kembali.'
                        : 'Kode verifikasi tidak valid.',
                )];
            }

            try {
                // issue() repeats eligibility and device-limit checks while holding the user row lock.
                $issued = $this->issuer->issue(
                    $lockedUser,
                    $challenge->device_id,
                    $challenge->device_name,
                    true,
                );
            } catch (ActiveMobileDeviceLimitReached) {
                $challenge->forceFill(['consumed_at' => now()])->save();

                return ['failure' => new MobileAuthenticationRejected(
                    400,
                    'DEVICE_LIMIT_REACHED',
                    'Batas tiga perangkat aktif telah tercapai. Kelola perangkat yang sudah terdaftar.',
                )];
            } catch (MobileAuthenticationRejected) {
                $challenge->forceFill(['consumed_at' => now()])->save();

                return ['failure' => new MobileAuthenticationRejected(
                    401,
                    'INVALID_CHALLENGE',
                    'Tantangan autentikasi tidak valid atau sudah tidak berlaku.',
                )];
            }

            if ($method === 'recovery_code' && $matchedRecoveryCode !== null) {
                $remainingCodes = array_values(array_filter(
                    $lockedUser->recoveryCodes(),
                    fn (string $storedCode): bool => ! hash_equals($storedCode, $matchedRecoveryCode),
                ));

                $lockedUser->forceFill([
                    'two_factor_recovery_codes' => Fortify::currentEncrypter()->encrypt(
                        json_encode($remainingCodes, JSON_THROW_ON_ERROR),
                    ),
                ])->save();
            }

            $challenge->forceFill(['consumed_at' => now()])->save();

            return [
                'user' => $lockedUser,
                'issued' => $issued,
            ];
        });
    }

    private function verifyTotp(User $user, string $code): bool
    {
        if (! $user->hasEnabledTwoFactorAuthentication() || $user->two_factor_secret === null) {
            return false;
        }

        $secret = Fortify::currentEncrypter()->decrypt($user->two_factor_secret);

        return $this->twoFactorProvider->verify($secret, $code);
    }

    private function matchingRecoveryCode(User $user, string $submittedCode): ?string
    {
        if (! $user->hasEnabledTwoFactorAuthentication() || $user->two_factor_recovery_codes === null) {
            return null;
        }

        foreach ($user->recoveryCodes() as $storedCode) {
            if (is_string($storedCode) && hash_equals($storedCode, $submittedCode)) {
                return $storedCode;
            }
        }

        return null;
    }
}
