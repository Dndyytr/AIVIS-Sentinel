<?php

namespace App\Services;

use App\Models\PersonalAccessToken;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Atomic access-revocation primitive for account deactivation (ADR-004 / OQ-11).
 *
 * Revokes all Sanctum PATs and database-backed Web sessions belonging solely to the target
 * user while preserving the users row and leaving all other users unaffected.
 *
 * NOTE: The ACCOUNT_DEACTIVATED audit event JSON Schema and admin HTTP endpoint remain
 * gated pending OQ-11 closure; callers must wire authorized audit/Policy layers separately.
 */
final class AccountAccessRevocationService
{
    /** @return array{deactivated_at: CarbonImmutable, revoked_tokens: int, revoked_sessions: int} */
    public function deactivateAndRevokeAll(User $target): array
    {
        return DB::transaction(function () use ($target): array {
            $lockedUser = User::query()
                ->whereKey($target->getKey())
                ->lockForUpdate()
                ->firstOrFail();

            $deactivatedAt = $lockedUser->deactivated_at !== null
                ? CarbonImmutable::instance($lockedUser->deactivated_at)->utc()
                : CarbonImmutable::now('UTC');

            if ($lockedUser->deactivated_at === null) {
                $lockedUser->forceFill(['deactivated_at' => $deactivatedAt])->save();
            }

            $revokedTokens = PersonalAccessToken::query()
                ->where('tokenable_type', $lockedUser->getMorphClass())
                ->where('tokenable_id', $lockedUser->getKey())
                ->delete();

            $revokedSessions = 0;
            if (Schema::hasTable('sessions')) {
                $revokedSessions = DB::table('sessions')
                    ->where('user_id', $lockedUser->getKey())
                    ->delete();
            }

            return [
                'deactivated_at' => $deactivatedAt,
                'revoked_tokens' => (int) $revokedTokens,
                'revoked_sessions' => (int) $revokedSessions,
            ];
        });
    }
}
