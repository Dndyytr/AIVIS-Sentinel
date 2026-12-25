<?php

namespace App\Http\Requests\Auth;

use App\Models\User;
use Illuminate\Auth\EloquentUserProvider;
use Illuminate\Contracts\Auth\StatefulGuard;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Support\Timebox;
use Laravel\Fortify\Contracts\FailedTwoFactorLoginResponse;
use Laravel\Fortify\Contracts\TwoFactorAuthenticationProvider;
use Laravel\Fortify\Fortify;
use Laravel\Fortify\Http\Requests\TwoFactorLoginRequest as FortifyTwoFactorLoginRequest;

/**
 * Enforces active-account state against the database on pending Fortify 2FA challenges.
 * Prevents deactivated users from completing TOTP or recovery-code login via residual sessions.
 */
class TwoFactorLoginRequest extends FortifyTwoFactorLoginRequest
{
    /**
     * Determine if there is an active challenged user in the current session.
     */
    public function hasChallengedUser(): bool
    {
        $user = $this->resolveActiveChallengedUser();

        if ($user === null) {
            $this->clearPendingChallenge();

            return false;
        }

        $this->challengedUser = $user;

        return true;
    }

    /**
     * Retrieve the active challenged user from the database, failing generically inside Timebox.
     */
    public function challengedUser(): User
    {
        /** @var User $user */
        $user = (new Timebox)->call(function (Timebox $timebox): User {
            $resolved = $this->resolveActiveChallengedUser();

            if ($resolved === null) {
                $this->clearPendingChallenge();

                throw new HttpResponseException(
                    app(FailedTwoFactorLoginResponse::class)->toResponse($this)
                );
            }

            $timebox->returnEarly();

            return $resolved;
        }, (int) config('auth.timebox_duration', 200000));

        return $this->challengedUser = $user;
    }

    /**
     * Determine if the request carries a valid TOTP code for an active challenged user.
     */
    public function hasValidCode(): bool
    {
        if (! is_string($this->code) || $this->code === '') {
            return false;
        }

        $user = $this->challengedUser();

        if (! is_string($user->two_factor_secret) || $user->two_factor_secret === '') {
            return false;
        }

        $verified = (bool) app(TwoFactorAuthenticationProvider::class)->verify(
            Fortify::currentEncrypter()->decrypt($user->two_factor_secret),
            $this->code,
        );

        if ($verified) {
            $this->session()->forget('login.id');
        }

        return $verified;
    }

    /**
     * Retrieve a valid recovery code for an active challenged user without consuming it yet.
     */
    public function validRecoveryCode(): ?string
    {
        if (! is_string($this->recovery_code) || $this->recovery_code === '') {
            return null;
        }

        $user = $this->challengedUser();
        $matched = $this->findMatchingRecoveryCode($user, $this->recovery_code);

        if ($matched !== null) {
            $this->session()->forget('login.id');
        }

        return $matched;
    }

    /**
     * Match a submitted recovery code against the user's current recovery codes in constant time.
     */
    public function findMatchingRecoveryCode(User $user, string $submittedCode): ?string
    {
        /** @var array<int, string> $recoveryCodes */
        $recoveryCodes = $user->recoveryCodes();

        foreach ($recoveryCodes as $code) {
            if (hash_equals($code, $submittedCode)) {
                return $code;
            }
        }

        return null;
    }

    /**
     * Clear all Fortify pending 2FA challenge session keys and cached model state.
     */
    public function clearPendingChallenge(): void
    {
        $this->session()->forget(['login.id', 'login.remember']);
        $this->challengedUser = null;
    }

    /**
     * Re-read the challenged user directly from the database and require active account status.
     */
    private function resolveActiveChallengedUser(): ?User
    {
        if (! $this->session()->has('login.id')) {
            return null;
        }

        $loginId = $this->session()->get('login.id');

        if ($loginId === null || $loginId === '') {
            return null;
        }

        $provider = app(StatefulGuard::class)->getProvider();

        if (! $provider instanceof EloquentUserProvider) {
            return null;
        }

        $model = $provider->getModel();

        if (! is_a($model, User::class, true)) {
            return null;
        }

        $user = $model::query()->find($loginId);

        if (! $user instanceof User || ! $user->isActive()) {
            return null;
        }

        return $user;
    }
}
