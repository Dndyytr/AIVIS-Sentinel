<?php

namespace App\Http\Middleware;

use App\Models\PersonalAccessToken;
use App\Models\User;
use App\Services\MobileApiResponse;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

final class EnsureMobileFieldInspector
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

        $abilities = $token->abilities ?? [];

        if ($abilities !== ['field:mobile']) {
            return MobileApiResponse::error(
                'MOBILE_TOKEN_ABILITY_INVALID',
                'Token tidak memiliki kemampuan AIVIS Field yang diperlukan.',
                403,
            );
        }

        if ($user->deactivated_at !== null || $user->email_verified_at === null) {
            return MobileApiResponse::error(
                'ACCOUNT_UNAVAILABLE',
                'Akun tidak aktif atau belum terverifikasi.',
                401,
            );
        }

        if (! $user->isEligibleForFieldMobile()) {
            return MobileApiResponse::error(
                'MOBILE_ACCESS_NOT_ALLOWED',
                'Akun tidak lagi memenuhi syarat untuk menggunakan AIVIS Field.',
                403,
            );
        }

        return $next($request);
    }
}
