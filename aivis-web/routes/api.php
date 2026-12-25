<?php

use App\Http\Controllers\Api\V1\MobileAuthController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1/auth')->group(function (): void {
    Route::post('/login', [MobileAuthController::class, 'login'])
        ->middleware('mobile.auth.rate:login');

    Route::post('/two-factor-challenge', [MobileAuthController::class, 'twoFactorChallenge'])
        ->middleware('mobile.auth.rate:two-factor');

    Route::middleware(['auth:sanctum', 'mobile.field'])
        ->get('/me', [MobileAuthController::class, 'me']);

    Route::middleware(['auth:sanctum', 'mobile.pat'])
        ->post('/logout', [MobileAuthController::class, 'logout']);
});
