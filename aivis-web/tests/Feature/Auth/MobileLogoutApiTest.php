<?php

namespace Tests\Feature\Auth;

use App\Models\AuditLog;
use App\Models\PersonalAccessToken;
use App\Models\User;
use App\Services\MobilePersonalAccessTokenIssuer;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Str;
use Laravel\Sanctum\NewAccessToken;
use Laravel\Sanctum\Sanctum;
use LogicException;
use RuntimeException;
use Tests\TestCase;

class MobileLogoutApiTest extends TestCase
{
    use RefreshDatabase;

    private function fieldInspector(bool $verified = true, bool $deactivated = false): User
    {
        $factory = User::factory();
        if (! $verified) {
            $factory = $factory->unverified();
        }

        $user = $factory->create([
            'deactivated_at' => $deactivated ? now() : null,
        ]);

        DB::table('user_roles')->insert([
            'user_id' => $user->getKey(),
            'role_slug' => 'field_inspector',
        ]);

        return $user;
    }

    private function issueMobileToken(User $user, ?string $deviceId = null, string $deviceName = 'AIVIS Field - Device'): NewAccessToken
    {
        /** @var MobilePersonalAccessTokenIssuer $issuer */
        $issuer = $this->app->make(MobilePersonalAccessTokenIssuer::class);

        return $issuer->issue($user, $deviceId ?? (string) Str::uuid(), $deviceName);
    }

    /** @param list<string> $abilities */
    private function createTokenWithAbilities(User $user, array $abilities): NewAccessToken
    {
        $plainSecret = Str::random(40);
        $token = new PersonalAccessToken([
            'name' => 'Test Token',
            'token' => hash('sha256', $plainSecret),
            'abilities' => $abilities,
            'expires_at' => now()->addDays(7),
            'device_id' => (string) Str::uuid(),
            'device_name' => 'Test Device',
        ]);
        $token->tokenable()->associate($user);
        $token->save();

        return new NewAccessToken($token, $token->getKey().'|'.$plainSecret);
    }

    public function test_valid_field_mobile_pat_logs_out_and_revokes_only_current_token(): void
    {
        $user = $this->fieldInspector();
        $current = $this->issueMobileToken($user, deviceName: 'Device One');
        $other = $this->issueMobileToken($user, deviceName: 'Device Two');

        $response = $this->withHeader('Authorization', 'Bearer '.$current->plainTextToken)
            ->withHeader('User-Agent', 'AIVIS-Field/1.0 (Android)')
            ->postJson('/api/v1/auth/logout');

        $response->assertOk()
            ->assertExactJson([
                'data' => [
                    'revoked' => true,
                ],
                'meta' => [
                    'request_id' => $response->json('meta.request_id'),
                    'server_time' => $response->json('meta.server_time'),
                ],
            ]);

        $requestId = $response->json('meta.request_id');
        $this->assertIsString($requestId);
        $this->assertMatchesRegularExpression('/\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/', $requestId);

        $this->assertDatabaseMissing('personal_access_tokens', ['id' => $current->accessToken->getKey()]);
        $this->assertDatabaseHas('personal_access_tokens', ['id' => $other->accessToken->getKey()]);

        $this->assertSame(1, AuditLog::query()->count());
        $audit = AuditLog::query()->firstOrFail();

        $this->assertSame((int) $user->getKey(), $audit->actor_user_id);
        $this->assertSame('user', $audit->actor_type);
        $this->assertSame('auth.logout', $audit->action);
        $this->assertSame('personal_access_token', $audit->entity_type);
        $this->assertSame((string) $current->accessToken->getKey(), $audit->entity_id);
        $this->assertNull($audit->client_id);
        $this->assertSame($requestId, $audit->request_id);
        $this->assertNull($audit->correlation_id);
        $this->assertNull($audit->causation_event_id);
        $this->assertNull($audit->target_user_id);
        $this->assertSame([
            'schema_version' => 1,
            'channel' => 'mobile_api',
        ], $audit->context_json);
        $this->assertSame('127.0.0.1', $audit->ip_address);
        $this->assertSame('AIVIS-Field/1.0 (Android)', $audit->user_agent);
        $this->assertSame('UTC', $audit->created_at->getTimezone()->getName());

        $rawAudit = json_encode($audit->getAttributes(), JSON_THROW_ON_ERROR);
        $plainSecret = explode('|', $current->plainTextToken, 2)[1];
        $this->assertStringNotContainsString($current->plainTextToken, $rawAudit);
        $this->assertStringNotContainsString($plainSecret, $rawAudit);
        $this->assertStringNotContainsString(hash('sha256', $plainSecret), $rawAudit);
        $this->assertStringNotContainsString('Bearer', $rawAudit);
        $this->assertStringNotContainsString('password', $rawAudit);
    }

    public function test_unauthenticated_logout_returns_401_without_audit_event(): void
    {
        $this->postJson('/api/v1/auth/logout')
            ->assertUnauthorized()
            ->assertJsonPath('error_code', 'UNAUTHENTICATED');

        $this->assertSame(0, AuditLog::query()->count());
    }

    public function test_wildcard_ability_token_is_rejected_without_revoking_or_auditing(): void
    {
        $user = $this->fieldInspector();
        $token = $this->createTokenWithAbilities($user, ['*']);

        $this->withHeader('Authorization', 'Bearer '.$token->plainTextToken)
            ->postJson('/api/v1/auth/logout')
            ->assertForbidden()
            ->assertJsonPath('error_code', 'MOBILE_TOKEN_ABILITY_INVALID');

        $this->assertDatabaseHas('personal_access_tokens', ['id' => $token->accessToken->getKey()]);
        $this->assertSame(0, AuditLog::query()->count());
    }

    public function test_token_with_extra_ability_is_rejected_without_revoking_or_auditing(): void
    {
        $user = $this->fieldInspector();
        $token = $this->createTokenWithAbilities($user, ['field:mobile', 'admin:all']);

        $this->withHeader('Authorization', 'Bearer '.$token->plainTextToken)
            ->postJson('/api/v1/auth/logout')
            ->assertForbidden()
            ->assertJsonPath('error_code', 'MOBILE_TOKEN_ABILITY_INVALID');

        $this->assertDatabaseHas('personal_access_tokens', ['id' => $token->accessToken->getKey()]);
        $this->assertSame(0, AuditLog::query()->count());
    }

    public function test_transient_spa_token_is_rejected_without_auditing(): void
    {
        $user = $this->fieldInspector();
        Sanctum::actingAs($user, ['field:mobile']);

        $this->postJson('/api/v1/auth/logout')
            ->assertForbidden()
            ->assertJsonPath('error_code', 'MOBILE_TOKEN_REQUIRED');

        $this->assertSame(0, AuditLog::query()->count());
    }

    public function test_deactivated_user_can_still_logout(): void
    {
        $user = $this->fieldInspector();
        $token = $this->issueMobileToken($user);
        $user->forceFill(['deactivated_at' => now()])->save();

        $this->withHeader('Authorization', 'Bearer '.$token->plainTextToken)
            ->postJson('/api/v1/auth/logout')
            ->assertOk()
            ->assertJsonPath('data.revoked', true);

        $this->assertDatabaseMissing('personal_access_tokens', ['id' => $token->accessToken->getKey()]);
        $this->assertSame(1, AuditLog::query()->count());
    }

    public function test_user_whose_field_inspector_role_was_removed_can_still_logout(): void
    {
        $user = $this->fieldInspector();
        $token = $this->issueMobileToken($user);
        DB::table('user_roles')->where('user_id', $user->getKey())->delete();

        $this->withHeader('Authorization', 'Bearer '.$token->plainTextToken)
            ->postJson('/api/v1/auth/logout')
            ->assertOk()
            ->assertJsonPath('data.revoked', true);

        $this->assertDatabaseMissing('personal_access_tokens', ['id' => $token->accessToken->getKey()]);
        $this->assertSame(1, AuditLog::query()->count());
    }

    public function test_user_with_unverified_email_can_still_logout(): void
    {
        $user = $this->fieldInspector();
        $token = $this->issueMobileToken($user);
        $user->forceFill(['email_verified_at' => null])->save();

        $this->withHeader('Authorization', 'Bearer '.$token->plainTextToken)
            ->postJson('/api/v1/auth/logout')
            ->assertOk()
            ->assertJsonPath('data.revoked', true);

        $this->assertDatabaseMissing('personal_access_tokens', ['id' => $token->accessToken->getKey()]);
        $this->assertSame(1, AuditLog::query()->count());
    }

    public function test_audit_insert_failure_rolls_back_pat_revocation(): void
    {
        $user = $this->fieldInspector();
        $token = $this->issueMobileToken($user);
        $event = 'eloquent.creating: '.AuditLog::class;

        Event::listen($event, function (): void {
            throw new RuntimeException('Simulated audit insert failure.');
        });

        try {
            $this->withHeader('Authorization', 'Bearer '.$token->plainTextToken)
                ->postJson('/api/v1/auth/logout')
                ->assertStatus(500)
                ->assertJsonPath('error_code', 'INTERNAL_SERVER_ERROR');
        } finally {
            Event::forget($event);
        }

        $this->assertDatabaseHas('personal_access_tokens', ['id' => $token->accessToken->getKey()]);
        $this->assertSame(0, AuditLog::query()->count());
    }

    public function test_pat_revoke_failure_rolls_back_audit_insert(): void
    {
        $user = $this->fieldInspector();
        $token = $this->issueMobileToken($user);
        $event = 'eloquent.deleting: '.PersonalAccessToken::class;

        Event::listen($event, fn (): bool => false);

        try {
            $this->withHeader('Authorization', 'Bearer '.$token->plainTextToken)
                ->postJson('/api/v1/auth/logout')
                ->assertStatus(500)
                ->assertJsonPath('error_code', 'INTERNAL_SERVER_ERROR');
        } finally {
            Event::forget($event);
        }

        $this->assertDatabaseHas('personal_access_tokens', ['id' => $token->accessToken->getKey()]);
        $this->assertSame(0, AuditLog::query()->count());
    }

    public function test_audit_log_model_is_append_only(): void
    {
        $user = $this->fieldInspector();
        $token = $this->issueMobileToken($user);

        $this->withHeader('Authorization', 'Bearer '.$token->plainTextToken)
            ->postJson('/api/v1/auth/logout')
            ->assertOk();

        $audit = AuditLog::query()->firstOrFail();

        try {
            $audit->update(['action' => 'auth.tampered']);
            $this->fail('Expected LogicException when updating AuditLog.');
        } catch (LogicException) {
            // Expected append-only guard.
        }

        try {
            $audit->action = 'auth.tampered';
            $audit->save();
            $this->fail('Expected LogicException when saving existing AuditLog.');
        } catch (LogicException) {
            // Expected append-only guard.
        }

        try {
            $audit->delete();
            $this->fail('Expected LogicException when deleting AuditLog.');
        } catch (LogicException) {
            // Expected append-only guard.
        }

        try {
            $audit->forceDelete();
            $this->fail('Expected LogicException when force-deleting AuditLog.');
        } catch (LogicException) {
            // Expected append-only guard.
        }

        $fresh = AuditLog::query()->findOrFail($audit->getKey());
        $this->assertSame('auth.logout', $fresh->action);
    }

    public function test_revoked_token_cannot_call_me_or_logout_again(): void
    {
        $user = $this->fieldInspector();
        $token = $this->issueMobileToken($user);

        $this->withHeader('Authorization', 'Bearer '.$token->plainTextToken)
            ->postJson('/api/v1/auth/logout')
            ->assertOk();

        $this->app['auth']->forgetGuards();

        $this->withHeader('Authorization', 'Bearer '.$token->plainTextToken)
            ->getJson('/api/v1/auth/me')
            ->assertUnauthorized()
            ->assertJsonPath('error_code', 'UNAUTHENTICATED');

        $this->withHeader('Authorization', 'Bearer '.$token->plainTextToken)
            ->postJson('/api/v1/auth/logout')
            ->assertUnauthorized()
            ->assertJsonPath('error_code', 'UNAUTHENTICATED');
    }

    public function test_me_endpoint_still_enforces_dynamic_eligibility_checks(): void
    {
        $user = $this->fieldInspector();
        $token = $this->issueMobileToken($user);
        $user->forceFill(['deactivated_at' => now()])->save();

        $this->withHeader('Authorization', 'Bearer '.$token->plainTextToken)
            ->getJson('/api/v1/auth/me')
            ->assertUnauthorized()
            ->assertJsonPath('error_code', 'ACCOUNT_UNAVAILABLE');
    }
}
