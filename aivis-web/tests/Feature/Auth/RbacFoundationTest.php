<?php

namespace Tests\Feature\Auth;

use App\Enums\Permission;
use App\Enums\Role;
use App\Models\User;
use App\Services\Authorization\RoleAssignmentValidator;
use App\Services\Authorization\SegregationOfDutiesGuard;
use App\Services\Authorization\TenantScope;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use InvalidArgumentException;
use Tests\TestCase;

class RbacFoundationTest extends TestCase
{
    use RefreshDatabase;

    /** @param array<int, string> $roleSlugs */
    private function userWithRoles(array $roleSlugs, bool $deactivated = false, ?int $clientId = null): User
    {
        $user = User::factory()->create([
            'deactivated_at' => $deactivated ? now() : null,
        ]);

        foreach ($roleSlugs as $slug) {
            DB::table('user_roles')->insert([
                'user_id' => $user->getKey(),
                'role_slug' => $slug,
            ]);
        }

        if ($clientId !== null) {
            // Simulate an authoritative persisted client_id attribute without altering schema.
            $raw = $user->getAttributes();
            $raw['client_id'] = $clientId;
            $user->setRawAttributes($raw, true);
        }

        return $user;
    }

    public function test_role_enum_contains_exact_eight_verbatim_roles(): void
    {
        $expected = [
            'system_administrator',
            'sales_account_officer',
            'project_coordinator',
            'field_inspector',
            'technical_reviewer',
            'quality_approver',
            'finance_officer',
            'client_representative',
        ];

        $this->assertSame($expected, array_map(static fn (Role $role): string => $role->value, Role::cases()));
    }

    public function test_permission_enum_contains_only_eleven_ratified_workflow_permissions(): void
    {
        $expected = [
            'commercial_readiness.verify',
            'report.prepare',
            'report.review',
            'report.approve',
            'report.issue',
            'conflict.review_technical',
            'conflict.retain_quarantine',
            'conflict.authorize_revision',
            'conflict.reject_submission',
            'device_audit_recovery.create',
            'device_audit_recovery.approve',
        ];

        $this->assertSame($expected, array_map(static fn (Permission $p): string => $p->value, Permission::cases()));
    }

    public function test_role_assignment_validator_enforces_internal_external_exclusivity(): void
    {
        $validator = new RoleAssignmentValidator;

        $internal = $validator->validate(['project_coordinator', 'field_inspector']);
        $this->assertSame([Role::ProjectCoordinator, Role::FieldInspector], $internal);

        $external = $validator->validate(['client_representative']);
        $this->assertSame([Role::ClientRepresentative], $external);

        $this->expectException(InvalidArgumentException::class);
        $validator->validate(['field_inspector', 'client_representative']);
    }

    public function test_role_assignment_validator_rejects_unknown_slug(): void
    {
        $validator = new RoleAssignmentValidator;

        $this->expectException(InvalidArgumentException::class);
        $validator->validate(['commercial_officer']);
    }

    public function test_segregation_of_duties_guard_enforces_all_five_rules_plus_dp07b_and_es039(): void
    {
        $sod = new SegregationOfDutiesGuard;

        $this->assertFalse($sod->canApproveQuotation(10, 10));
        $this->assertTrue($sod->canApproveQuotation(10, 11));

        $this->assertFalse($sod->canVerifyCommercialReadiness(10, 10, []));
        $this->assertFalse($sod->canVerifyCommercialReadiness(12, 10, [12, 13]));
        $this->assertTrue($sod->canVerifyCommercialReadiness(14, 10, [12, 13]));

        $this->assertFalse($sod->canActAsTechnicalReviewer(20, 20));
        $this->assertTrue($sod->canActAsTechnicalReviewer(20, 21));

        $this->assertFalse($sod->canReviewReport(30, 30));
        $this->assertTrue($sod->canReviewReport(30, 31));

        $this->assertFalse($sod->canApproveReport(40, 40));
        $this->assertTrue($sod->canApproveReport(40, 41));

        $this->assertFalse($sod->canApproveDeviceAuditRecovery(50, 50));
        $this->assertTrue($sod->canApproveDeviceAuditRecovery(50, 51));
    }

    public function test_tenant_scope_derives_trusted_client_id_and_fails_closed(): void
    {
        $scope = new TenantScope;
        $clientNoTenantMapping = $this->userWithRoles(['client_representative']);
        $clientWithTenant = $this->userWithRoles(['client_representative'], clientId: 101);
        $clientZeroTenant = $this->userWithRoles(['client_representative'], clientId: 0);
        $inactiveClient = $this->userWithRoles(['client_representative'], deactivated: true, clientId: 101);
        $staffWithTenant = $this->userWithRoles(['project_coordinator'], clientId: 101);
        $mixedWithTenant = $this->userWithRoles(['field_inspector', 'client_representative'], clientId: 101);
        $clientWithUnknownRole = $this->userWithRoles(['client_representative', 'legacy_unknown'], clientId: 101);

        // Current schema has no users.client_id -> fails closed!
        $this->assertFalse($scope->canAccessClientResource($clientNoTenantMapping, 101));

        // Authoritative persisted tenant matches / mismatches / invalid
        $this->assertTrue($scope->canAccessClientResource($clientWithTenant, 101));
        $this->assertFalse($scope->canAccessClientResource($clientWithTenant, 202));
        $this->assertFalse($scope->canAccessClientResource($clientWithTenant, null));
        $this->assertFalse($scope->canAccessClientResource($clientWithTenant, 0));
        $this->assertFalse($scope->canAccessClientResource($clientZeroTenant, 0));
        $this->assertFalse($scope->canAccessClientResource($inactiveClient, 101));
        $this->assertFalse($scope->canAccessClientResource($staffWithTenant, 101));
        $this->assertFalse($scope->canAccessClientResource($mixedWithTenant, 101));
        $this->assertFalse($scope->canAccessClientResource($clientWithUnknownRole, 101));
    }

    public function test_unknown_persisted_roles_fail_closed_across_helpers_and_policies(): void
    {
        $adminOnly = $this->userWithRoles(['system_administrator']);
        $adminPlusUnknown = $this->userWithRoles(['system_administrator', 'legacy_unknown']);
        $clientOnly = $this->userWithRoles(['client_representative'], clientId: 55);
        $clientPlusUnknown = $this->userWithRoles(['client_representative', 'legacy_unknown'], clientId: 55);
        $internalPlusUnknown = $this->userWithRoles(['project_coordinator', 'legacy_unknown']);
        $multiInternal = $this->userWithRoles(['project_coordinator', 'field_inspector']);
        $unknownOnly = $this->userWithRoles(['legacy_unknown']);
        $emptyRoles = $this->userWithRoles([]);
        $target = $this->userWithRoles(['sales_account_officer']);

        $this->assertFalse($adminOnly->hasUnknownRoleSlugs());
        $this->assertTrue($adminOnly->hasOnlyKnownRoles());
        $this->assertTrue($adminOnly->hasTrustedRoleState());

        // Unknown role detection is separate from mixed internal/external semantics (F-RBAC-02).
        $this->assertTrue($adminPlusUnknown->hasUnknownRoleSlugs());
        $this->assertFalse($adminPlusUnknown->hasMixedInternalExternalRoles());
        $this->assertFalse($adminPlusUnknown->hasOnlyKnownRoles());
        $this->assertFalse($adminPlusUnknown->hasTrustedRoleState());

        $this->assertTrue($clientOnly->hasTrustedRoleState());
        $this->assertTrue($clientPlusUnknown->hasUnknownRoleSlugs());
        $this->assertFalse($clientPlusUnknown->hasTrustedRoleState());

        $this->assertTrue($internalPlusUnknown->hasUnknownRoleSlugs());
        $this->assertFalse($internalPlusUnknown->hasTrustedRoleState());

        $this->assertTrue($multiInternal->hasTrustedRoleState());
        $this->assertTrue($unknownOnly->hasUnknownRoleSlugs());
        $this->assertFalse($unknownOnly->hasTrustedRoleState());
        $this->assertFalse($emptyRoles->hasOnlyKnownRoles());
        $this->assertFalse($emptyRoles->hasTrustedRoleState());

        // UserPolicy denies admin + unknown persisted role.
        $this->assertTrue(Gate::forUser($adminOnly)->allows('deactivate', $target));
        $this->assertFalse(Gate::forUser($adminPlusUnknown)->allows('deactivate', $target));
        $this->assertFalse(Gate::forUser($adminPlusUnknown)->allows('reactivate', $target));
        $this->assertFalse(Gate::forUser($unknownOnly)->allows('deactivate', $target));
        $this->assertFalse(Gate::forUser($emptyRoles)->allows('deactivate', $target));
        $this->assertFalse(Gate::forUser($adminOnly)->allows('delete', $target));
        $this->assertFalse(Gate::forUser($adminOnly)->allows('forceDelete', $target));
        $this->assertFalse(Gate::forUser($adminOnly)->allows('report.issue'));
        $this->assertFalse(Gate::forUser($adminOnly)->allows('nonexistent.permission'));
    }
}
