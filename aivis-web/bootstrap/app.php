<?php

use App\Http\Middleware\EnsureActiveAccount;
use App\Http\Middleware\EnsureMobileFieldInspector;
use App\Http\Middleware\EnsureMobilePatAbility;
use App\Http\Middleware\HandleAppearance;
use App\Http\Middleware\HandleInertiaRequests;
use App\Http\Middleware\RateLimitMobileAuthentication;
use App\Services\MobileApiResponse;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Middleware\AddLinkHeadersForPreloadedAssets;
use Illuminate\Http\Request;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->encryptCookies(except: ['appearance', 'sidebar_state']);

        $middleware->web(append: [
            HandleAppearance::class,
            HandleInertiaRequests::class,
            AddLinkHeadersForPreloadedAssets::class,
            EnsureActiveAccount::class,
        ]);

        $middleware->alias([
            'account.active' => EnsureActiveAccount::class,
            'mobile.field' => EnsureMobileFieldInspector::class,
            'mobile.pat' => EnsureMobilePatAbility::class,
            'mobile.auth.rate' => RateLimitMobileAuthentication::class,
        ]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );

        $exceptions->render(function (AuthenticationException $exception, Request $request) {
            if ($request->is('api/*')) {
                return MobileApiResponse::error(
                    'UNAUTHENTICATED',
                    'Autentikasi diperlukan.',
                    401,
                );
            }

            return null;
        });

        // Keep unexpected mobile-auth API failures inside the approved error envelope.
        $exceptions->render(function (Throwable $exception, Request $request) {
            if (! $request->is('api/v1/auth/*')) {
                return null;
            }

            if ($exception instanceof HttpExceptionInterface && $exception->getStatusCode() < 500) {
                return MobileApiResponse::error(
                    'HTTP_ERROR',
                    'Permintaan tidak dapat diproses.',
                    $exception->getStatusCode(),
                );
            }

            return MobileApiResponse::error(
                'INTERNAL_SERVER_ERROR',
                'Terjadi kesalahan internal. Silakan coba kembali.',
                500,
            );
        });
    })->create();
