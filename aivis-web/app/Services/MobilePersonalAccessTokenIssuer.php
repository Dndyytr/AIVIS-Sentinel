<?php

namespace App\Services;

use App\Exceptions\ActiveMobileDeviceLimitReached;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\NewAccessToken;

final class MobilePersonalAccessTokenIssuer
{
    public const TOKEN_TTL_DAYS = 90;

    public const MAX_ACTIVE_DEVICES = 3;

    public function __construct(private readonly MobileAccountEligibility $eligibility)
    {
    }

    /**
     * Check the device limit before exposing a 2FA challenge.
     * The final check is repeated atomically by issue().
     */
    public function assertDeviceSlotAvailable(User $user, string $deviceId): void
    {
        DB::transaction(function () use ($user, $deviceId): void {
            $lockedUser = User::query()
                ->whereKey($user->getKey())
                ->lockForUpdate()
                ->firstOrFail();

            $this->eligibility->assertEligible($lockedUser);
            $this->assertDeviceSlot($lockedUser, $deviceId);
        });
    }

    public function issue(
        User $user,
        string $deviceId,
        string $deviceName,
        bool $requireConfirmedTwoFactor = false,
    ): NewAccessToken {
        return DB::transaction(function () use (
            $user,
            $deviceId,
            $deviceName,
            $requireConfirmedTwoFactor,
        ): NewAccessToken {
            // Serialize registrations for the same account (effective with MySQL/InnoDB row locks).
            $lockedUser = User::query()
                ->whereKey($user->getKey())
                ->lockForUpdate()
                ->firstOrFail();

            // Recheck identity and account state immediately before issuing the PAT.
            $this->eligibility->assertEligible($lockedUser, $requireConfirmedTwoFactor);

            // A re-login from the same physical device rotates only that device's PAT.
            $lockedUser->tokens()->where('device_id', $deviceId)->delete();

            $now = now();
            $activeTokenCount = $lockedUser->tokens()
                ->where(function ($query) use ($now): void {
                    $query->whereNull('expires_at')
                        ->orWhere('expires_at', '>', $now);
                })
                ->count();

            if ($activeTokenCount >= self::MAX_ACTIVE_DEVICES) {
                throw new ActiveMobileDeviceLimitReached();
            }

            $expiresAt = $now->copy()->addDays(self::TOKEN_TTL_DAYS);
            $plainTextToken = $lockedUser->generateTokenString();

            // Create the custom token in one INSERT so NOT NULL device metadata is present immediately.
            $accessToken = $lockedUser->tokens()->create([
                'name' => $deviceName,
                'token' => hash('sha256', $plainTextToken),
                'abilities' => ['field:mobile'],
                'expires_at' => $expiresAt,
                'device_id' => $deviceId,
                'device_name' => $deviceName,
            ]);

            return new NewAccessToken(
                $accessToken,
                $accessToken->getKey().'|'.$plainTextToken,
            );
        });
    }

    private function assertDeviceSlot(User $user, string $deviceId): void
    {
        $now = now();
        $activeOtherDeviceCount = $user->tokens()
            ->where('device_id', '<>', $deviceId)
            ->where(function ($query) use ($now): void {
                $query->whereNull('expires_at')
                    ->orWhere('expires_at', '>', $now);
            })
            ->count();

        if ($activeOtherDeviceCount >= self::MAX_ACTIVE_DEVICES) {
            throw new ActiveMobileDeviceLimitReached();
        }
    }
}
