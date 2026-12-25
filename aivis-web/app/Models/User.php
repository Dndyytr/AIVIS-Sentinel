<?php

namespace App\Models;

use App\Enums\Role;
use Database\Factories\UserFactory;
use Illuminate\Contracts\Auth\MustVerifyEmail;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Laravel\Fortify\TwoFactorAuthenticatable;
use Laravel\Sanctum\HasApiTokens;

/**
 * @property int $id
 * @property string $name
 * @property string $email
 * @property Carbon|null $email_verified_at
 * @property Carbon|null $deactivated_at
 * @property string $password
 * @property string|null $two_factor_secret
 * @property string|null $two_factor_recovery_codes
 * @property Carbon|null $two_factor_confirmed_at
 * @property string|null $remember_token
 * @property Carbon|null $created_at
 * @property Carbon|null $updated_at
 */
#[Fillable(['name', 'email', 'password'])]
#[Hidden(['password', 'two_factor_secret', 'two_factor_recovery_codes', 'remember_token'])]
class User extends Authenticatable implements MustVerifyEmail
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable, TwoFactorAuthenticatable;

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'deactivated_at' => 'datetime',
            'password' => 'hashed',
            'two_factor_confirmed_at' => 'datetime',
        ];
    }

    public function isActive(): bool
    {
        return $this->deactivated_at === null;
    }

    /** @return array<int, string> */
    public function roleSlugs(): array
    {
        return $this->mobileRoleSlugs();
    }

    public function hasRole(Role $role): bool
    {
        return in_array($role->value, $this->roleSlugs(), true);
    }

    /** @param array<int, Role> $roles */
    public function hasAnyRole(array $roles): bool
    {
        $assigned = $this->roleSlugs();

        foreach ($roles as $role) {
            if (in_array($role->value, $assigned, true)) {
                return true;
            }
        }

        return false;
    }

    public function hasInternalRole(): bool
    {
        foreach ($this->roleSlugs() as $slug) {
            $role = Role::tryFrom($slug);
            if ($role !== null && $role->isInternal()) {
                return true;
            }
        }

        return false;
    }

    public function hasExternalRole(): bool
    {
        return in_array(Role::ClientRepresentative->value, $this->roleSlugs(), true);
    }

    public function hasMixedInternalExternalRoles(): bool
    {
        return $this->hasInternalRole() && $this->hasExternalRole();
    }

    public function hasUnknownRoleSlugs(): bool
    {
        foreach ($this->roleSlugs() as $slug) {
            if (Role::tryFrom($slug) === null) {
                return true;
            }
        }

        return false;
    }

    public function hasOnlyKnownRoles(): bool
    {
        $slugs = $this->roleSlugs();

        return $slugs !== [] && ! $this->hasUnknownRoleSlugs();
    }

    public function hasTrustedRoleState(): bool
    {
        return $this->hasOnlyKnownRoles() && ! $this->hasMixedInternalExternalRoles();
    }

    /**
     * Authoritative tenant identifier derived strictly from persisted model attributes.
     * Returns null (fail-closed) when users.client_id is absent, null, or non-positive.
     */
    public function tenantClientId(): ?int
    {
        if (! array_key_exists('client_id', $this->attributes)) {
            return null;
        }

        $raw = $this->attributes['client_id'];

        if (is_int($raw)) {
            return $raw > 0 ? $raw : null;
        }

        if (is_string($raw) && ctype_digit($raw)) {
            $parsed = (int) $raw;

            return $parsed > 0 ? $parsed : null;
        }

        return null;
    }

    /** @return array<int, string> */
    public function mobileRoleSlugs(): array
    {
        return DB::table('user_roles')
            ->where('user_id', $this->getKey())
            ->orderBy('role_slug')
            ->pluck('role_slug')
            ->map(static fn ($slug): string => (string) $slug)
            ->all();
    }

    public function isEligibleForFieldMobile(): bool
    {
        $roleSlugs = $this->mobileRoleSlugs();

        if (! in_array(Role::FieldInspector->value, $roleSlugs, true)) {
            return false;
        }

        // Unknown role values and mixed internal/external identities fail closed.
        foreach ($roleSlugs as $roleSlug) {
            if (Role::tryFrom($roleSlug) === null || $roleSlug === Role::ClientRepresentative->value) {
                return false;
            }
        }

        return true;
    }
}
