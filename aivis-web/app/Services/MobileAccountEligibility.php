<?php

namespace App\Services;

use App\Exceptions\MobileAuthenticationRejected;
use App\Models\User;

final class MobileAccountEligibility
{
    public function assertEligible(User $user, bool $requireConfirmedTwoFactor = false): void
    {
        if ($user->deactivated_at !== null) {
            throw new MobileAuthenticationRejected(
                401,
                'ACCOUNT_INACTIVE',
                'Akun tidak aktif. Hubungi administrator untuk mendapatkan bantuan.',
            );
        }

        if ($user->email_verified_at === null) {
            throw new MobileAuthenticationRejected(
                403,
                'EMAIL_NOT_VERIFIED',
                'Verifikasi alamat email terlebih dahulu sebelum menggunakan AIVIS Field.',
            );
        }

        if (! $user->isEligibleForFieldMobile()) {
            throw new MobileAuthenticationRejected(
                403,
                'MOBILE_ACCESS_NOT_ALLOWED',
                'Akun tidak memiliki identitas yang memenuhi syarat untuk AIVIS Field.',
            );
        }

        if ($requireConfirmedTwoFactor && ! $user->hasEnabledTwoFactorAuthentication()) {
            throw new MobileAuthenticationRejected(
                401,
                'TWO_FACTOR_UNAVAILABLE',
                'Verifikasi dua faktor tidak lagi tersedia untuk akun ini. Silakan masuk kembali.',
            );
        }
    }
}
