<?php

namespace App\Services;

use Illuminate\Http\JsonResponse;
use Illuminate\Support\Str;

final class MobileApiResponse
{
    /** @param array<string, mixed> $data */
    public static function success(array $data, int $status = 200, ?string $requestId = null): JsonResponse
    {
        return response()->json([
            'data' => $data,
            'meta' => self::meta($requestId),
        ], $status);
    }

    /** @param array<string, mixed>|null $details */
    public static function error(
        string $code,
        string $message,
        int $status,
        ?array $details = null,
    ): JsonResponse {
        return response()->json([
            'message' => $message,
            'error_code' => $code,
            'errors' => $details ?? (object) [],
            'meta' => self::meta(),
        ], $status);
    }

    /** @return array{request_id: string, server_time: string} */
    private static function meta(?string $requestId = null): array
    {
        return [
            'request_id' => $requestId ?? (string) Str::uuid(),
            'server_time' => now()->toIso8601String(),
        ];
    }
}
