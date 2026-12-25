<?php

namespace App\Http\Controllers\Auth;

use App\Http\Requests\Auth\TwoFactorLoginRequest as ActiveTwoFactorLoginRequest;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Timebox;
use Laravel\Fortify\Contracts\FailedTwoFactorLoginResponse;
use Laravel\Fortify\Contracts\TwoFactorLoginResponse;
use Laravel\Fortify\Events\TwoFactorAuthenticationFailed;
use Laravel\Fortify\Events\ValidTwoFactorAuthenticationCodeProvided;
use Laravel\Fortify\Http\Controllers\TwoFactorAuthenticatedSessionController as FortifyTwoFactorAuthenticatedSessionController;
use Laravel\Fortify\Http\Requests\TwoFactorLoginRequest;

/**
 * Re-verifies account active status under a row lock immediately before recovery-code
 * consumption and guard->login() so concurrent deactivation cannot slip through.
 */
class TwoFactorAuthenticatedSessionController extends FortifyTwoFactorAuthenticatedSessionController
{
    /**
     * Attempt to authenticate a new session using the two factor authentication code.
     *
     * @return mixed
     */
    public function store(TwoFactorLoginRequest $request)
    {
        if (! $request instanceof ActiveTwoFactorLoginRequest) {
            return app(FailedTwoFactorLoginResponse::class)->toResponse($request);
        }

        $user = $request->challengedUser();
        $recoveryCode = $request->validRecoveryCode();

        if ($recoveryCode === null && ! $request->hasValidCode()) {
            event(new TwoFactorAuthenticationFailed($user));

            return app(FailedTwoFactorLoginResponse::class)->toResponse($request);
        }

        $outcome = (new Timebox)->call(function (Timebox $timebox) use ($request, $user, $recoveryCode): User|string|null {
            $result = DB::transaction(function () use ($request, $user, $recoveryCode): User|string|null {
                $freshUser = User::query()
                    ->whereKey($user->getKey())
                    ->lockForUpdate()
                    ->first();

                if (! $freshUser instanceof User || ! $freshUser->isActive()) {
                    return null;
                }

                if ($recoveryCode !== null) {
                    $stillValid = $request->findMatchingRecoveryCode($freshUser, $recoveryCode);

                    if ($stillValid === null) {
                        return 'invalid_recovery_code';
                    }

                    $freshUser->replaceRecoveryCode($stillValid);
                }

                $this->guard->login($freshUser, $request->remember());

                return $freshUser;
            });

            if ($result instanceof User) {
                $timebox->returnEarly();
            }

            return $result;
        }, (int) config('auth.timebox_duration', 200000));

        if (! $outcome instanceof User) {
            $request->clearPendingChallenge();

            if ($outcome === 'invalid_recovery_code') {
                event(new TwoFactorAuthenticationFailed($user));
            }

            return app(FailedTwoFactorLoginResponse::class)->toResponse($request);
        }

        event(new ValidTwoFactorAuthenticationCodeProvided($outcome));

        $request->session()->regenerate();

        return app(TwoFactorLoginResponse::class);
    }
}
