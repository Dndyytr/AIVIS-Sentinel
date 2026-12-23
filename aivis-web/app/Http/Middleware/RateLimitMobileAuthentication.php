<?php

namespace App\Http\Middleware;

use App\Models\MobileAuthChallenge;
use App\Services\MobileApiResponse;
use Closure;
use Illuminate\Cache\RateLimiter;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Symfony\Component\HttpFoundation\Response;

final class RateLimitMobileAuthentication
{
    public function __construct(private readonly RateLimiter $limiter)
    {
    }

    public function handle(Request $request, Closure $next, string $bucket): Response
    {
        $ip = (string) ($request->ip() ?? 'unknown');

        if ($bucket === 'login') {
            $email = Str::lower(trim((string) $request->input('email', '')));
            $identity = $email.'|'.$ip;
        } elseif ($bucket === 'two-factor') {
            $challengeId = (string) $request->input('challenge_id', '');
            $userId = null;

            if ($challengeId !== '') {
                $userId = MobileAuthChallenge::query()
                    ->where('challenge_hash', hash('sha256', $challengeId))
                    ->value('user_id');
            }

            $identity = $userId === null
                ? 'ip-only|'.$ip
                : 'user:'.$userId.'|'.$ip;
        } else {
            return MobileApiResponse::error(
                'RATE_LIMIT_CONFIGURATION_ERROR',
                'Konfigurasi pembatasan permintaan tidak valid.',
                500,
            );
        }

        $key = 'mobile-auth:'.$bucket.':'.hash('sha256', $identity);

        if ($this->limiter->tooManyAttempts($key, 5)) {
            return MobileApiResponse::error(
                'RATE_LIMITED',
                'Terlalu banyak percobaan. Silakan coba kembali setelah jeda.',
                429,
                ['retry_after_seconds' => $this->limiter->availableIn($key)],
            );
        }

        $this->limiter->hit($key, 60);

        return $next($request);
    }
}
