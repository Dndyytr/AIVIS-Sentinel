<?php

namespace App\Policies;

use App\Enums\Role;
use App\Models\User;

/**
 * Default-deny UserPolicy aligned with ADR-004 / OQ-11 / F-RBAC-02:
 * - Hard delete and force delete are unconditionally forbidden.
 * - Deactivation/reactivation require an active system_administrator with only known,
 *   non-mixed persisted roles (unknown persisted role slugs fail closed).
 * - Non-workflow user CRUD remains closed pending OQ-07 / ES-OPEN-10.
 */
final class UserPolicy
{
    public function deactivate(User $actor, User $target): bool
    {
        return $this->isActiveSystemAdministrator($actor);
    }

    public function reactivate(User $actor, User $target): bool
    {
        return $this->isActiveSystemAdministrator($actor);
    }

    public function delete(User $actor, User $target): bool
    {
        return false;
    }

    public function forceDelete(User $actor, User $target): bool
    {
        return false;
    }

    private function isActiveSystemAdministrator(User $actor): bool
    {
        if (! $actor->isActive() || ! $actor->hasTrustedRoleState()) {
            return false;
        }

        return $actor->hasRole(Role::SystemAdministrator);
    }
}
