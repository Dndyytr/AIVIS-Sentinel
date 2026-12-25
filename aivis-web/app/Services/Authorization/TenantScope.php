<?php

namespace App\Services\Authorization;

use App\Models\User;

/**
 * Fail-closed client tenant isolation guard (Rule #20, Stage A3 Group A3, F-RBAC-01, F-RBAC-02).
 *
 * Derives tenant identity strictly from the authenticated User's persisted tenantClientId()
 * attribute — never from a caller-supplied scalar. Because the canonical users.client_id
 * schema has not yet been ratified/migrated, persisted users currently return null and fail closed.
 */
final class TenantScope
{
    public function canAccessClientResource(User $user, ?int $resourceClientId): bool
    {
        if (! $user->isActive() || ! $user->hasTrustedRoleState()) {
            return false;
        }

        if (! $user->hasExternalRole()) {
            return false;
        }

        $userClientId = $user->tenantClientId();
        if ($userClientId === null || $userClientId <= 0) {
            return false;
        }

        if ($resourceClientId === null || $resourceClientId <= 0) {
            return false;
        }

        return $userClientId === $resourceClientId;
    }
}
