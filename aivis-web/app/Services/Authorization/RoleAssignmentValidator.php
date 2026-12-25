<?php

namespace App\Services\Authorization;

use App\Enums\Role;
use InvalidArgumentException;

/**
 * Server-side exclusivity guard (Stage A3 Group C):
 * - Rejects unknown role slugs (fail-closed).
 * - Forbids combining client_representative with any of the 7 internal roles.
 * - Permits multiple internal roles on the same user (SoD still enforced separately).
 */
final class RoleAssignmentValidator
{
    /**
     * @param  array<int, string>  $roleSlugs
     * @return list<Role>
     */
    public function validate(array $roleSlugs): array
    {
        $roles = [];
        $hasInternal = false;
        $hasExternal = false;

        foreach ($roleSlugs as $slug) {
            $role = Role::tryFrom($slug);

            if ($role === null) {
                throw new InvalidArgumentException("Unknown role slug: {$slug}");
            }

            if ($role->isInternal()) {
                $hasInternal = true;
            } else {
                $hasExternal = true;
            }

            if (! in_array($role, $roles, true)) {
                $roles[] = $role;
            }
        }

        if ($hasInternal && $hasExternal) {
            throw new InvalidArgumentException(
                'Cannot combine client_representative with internal staff roles.',
            );
        }

        return $roles;
    }
}
