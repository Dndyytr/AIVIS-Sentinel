<?php

namespace App\Http\Middleware;

use App\Models\PersonalAccessToken;
use App\Models\User;
use App\Services\MobileApiResponse;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Guard for mobile logout (DP-AUTH-17): requires a persisted Sanctum PAT
 * bound to the authenticated user with exact ['field:mobile'] ability.
 * Does NOT run dynamic account/role/email-verification eligibility checks.
 */
final class EnsureMobilePatAbility
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();

        if (! $user instanceof User) {
            return MobileApiResponse::error('UNAUTHENTICATED', 'Autentikasi diperlukan.', 401);
        }

        $token = $user->currentAccessToken();

        if (! $token instanceof PersonalAccessToken) {
            return MobileApiResponse::error(
                'MOBILE_TOKEN_REQUIRED',
                'Endpoint ini hanya menerima token AIVIS Field.',
                403,
            );
        }

        if ($token->tokenable_type !== $user->getMorphClass() || (int) $token->tokenable_id !== (int) $user->getKey()) {
            return MobileApiResponse::error(
                'MOBILE_TOKEN_REQUIRED',
                'Token tidak terikat pada pengguna terautentikasi.',
                403,
            );
        }

        $abilities = $token->abilities ?? [];

        if ($abilities !== ['field:mobile']) {
            return MobileApiResponse::error(
                'MOBILE_TOKEN_ABILITY_INVALID',
                'Token tidak memiliki kemampuan AIVIS Field yang diperlukan.',
                403,
            );
        }

        return $next($request);
    }
}
