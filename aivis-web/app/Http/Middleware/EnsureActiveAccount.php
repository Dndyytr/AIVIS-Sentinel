<?php

namespace App\Http\Middleware;

use App\Models\User;
use App\Services\MobileApiResponse;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Symfony\Component\HttpFoundation\Response;

/**
 * Blocks deactivated accounts from authenticated Web/session routes (ADR-004 / OQ-11).
 * Intentionally skips Web logout so deactivated users can always terminate their session,
 * and skips API routes so POST /api/v1/auth/logout retains DP-AUTH-17 semantics.
 */
final class EnsureActiveAccount
{
    public function handle(Request $request, Closure $next): Response
    {
        if ($request->is('api/*') || $request->routeIs('logout')) {
            return $next($request);
        }

        $user = $request->user('web') ?? $request->user();

        if ($user instanceof User && ! $user->isActive()) {
            if ($request->expectsJson()) {
                Auth::guard('web')->logout();

                if ($request->hasSession()) {
                    $request->session()->invalidate();
                    $request->session()->regenerateToken();
                }

                return MobileApiResponse::error(
                    'ACCOUNT_UNAVAILABLE',
                    'Akun tidak aktif atau belum terverifikasi.',
                    401,
                );
            }

            Auth::guard('web')->logout();

            if ($request->hasSession()) {
                $request->session()->invalidate();
                $request->session()->regenerateToken();
            }

            return redirect()->route('login');
        }

        return $next($request);
    }
}
