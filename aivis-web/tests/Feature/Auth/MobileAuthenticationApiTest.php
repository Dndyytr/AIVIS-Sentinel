<?php

namespace Tests\Feature\Auth;

use App\Models\MobileAuthChallenge;
use App\Models\User;
use App\Services\MobilePersonalAccessTokenIssuer;
use Carbon\CarbonInterface;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Fortify\Contracts\TwoFactorAuthenticationProvider;
use Mockery;
use Tests\TestCase;

class MobileAuthenticationApiTest extends TestCase
{
    use RefreshDatabase;

    private function fieldInspector(bool $withTwoFactor = false): User
    {
        $user = $withTwoFactor
            ? User::factory()->withTwoFactor()->create()
            : User::factory()->create();

        DB::table('user_roles')->insert([
            'user_id' => $user->getKey(),
            'role_slug' => 'field_inspector',
        ]);

        return $user;
    }

    private function loginPayload(User $user, string $deviceId = '8e03978e-40d5-43e8-bc93-6894a57f9324'): array
    {
        return [
            'email' => $user->email,
            'password' => 'password',
            'device_id' => $deviceId,
            'device_name' => 'AIVIS Field - Test Device',
        ];
    }

    public function test_password_login_issues_a_field_mobile_pat_for_an_eligible_account(): void
    {
        $user = $this->fieldInspector();

        $response = $this->postJson('/api/v1/auth/login', $this->loginPayload($user));

        $response->assertOk()
            ->assertJsonPath('data.token_type', 'Bearer')
            ->assertJsonPath('data.user.role', 'field_inspector')
            ->assertJsonPath('data.user.account_type', 'staff')
            ->assertJsonPath('data.token', fn ($value) => is_string($value) && $value !== '')
            ->assertJsonPath('meta.request_id', fn ($value) => is_string($value) && $value !== '');

        $this->assertSame(1, $user->tokens()->count());
        $this->assertSame(['field:mobile'], $user->tokens()->first()->abilities);
    }

    public function test_two_factor_login_returns_a_challenge_without_issuing_a_pat(): void
    {
        $user = $this->fieldInspector(withTwoFactor: true);

        $response = $this->postJson('/api/v1/auth/login', $this->loginPayload($user));

        $response->assertStatus(202)
            ->assertJsonPath('data.verification_methods', ['totp', 'recovery_code']);

        $challengeId = $response->json('data.challenge_id');
        $this->assertIsString($challengeId);
        $this->assertSame(0, $user->tokens()->count());
        $this->assertDatabaseHas('mobile_auth_challenges', [
            'user_id' => $user->getKey(),
            'challenge_hash' => hash('sha256', $challengeId),
            'device_id' => $this->loginPayload($user)['device_id'],
            'failed_attempts' => 0,
        ]);
    }

    public function test_valid_totp_challenge_issues_a_pat_and_consumes_the_challenge(): void
    {
        $user = $this->fieldInspector(withTwoFactor: true);
        $login = $this->postJson('/api/v1/auth/login', $this->loginPayload($user));
        $challengeId = $login->json('data.challenge_id');

        $provider = Mockery::mock(TwoFactorAuthenticationProvider::class);
        $provider->shouldReceive('verify')->once()->with('secret', '123456')->andReturnTrue();
        $this->app->instance(TwoFactorAuthenticationProvider::class, $provider);

        $response = $this->postJson('/api/v1/auth/two-factor-challenge', [
            'challenge_id' => $challengeId,
            'method' => 'totp',
            'code' => '123456',
        ]);

        $response->assertOk()
            ->assertJsonPath('data.user.role', 'field_inspector');

        $this->assertSame(1, $user->tokens()->count());
        $this->assertSame(['field:mobile'], $user->tokens()->first()->abilities);
        $this->assertNotNull(MobileAuthChallenge::query()
            ->where('challenge_hash', hash('sha256', $challengeId))
            ->value('consumed_at'));
    }

    public function test_invalid_two_factor_code_increments_attempts_without_issuing_a_pat(): void
    {
        $user = $this->fieldInspector(withTwoFactor: true);
        $login = $this->postJson('/api/v1/auth/login', $this->loginPayload($user));
        $challengeId = $login->json('data.challenge_id');

        $provider = Mockery::mock(TwoFactorAuthenticationProvider::class);
        $provider->shouldReceive('verify')->once()->andReturnFalse();
        $this->app->instance(TwoFactorAuthenticationProvider::class, $provider);

        $this->postJson('/api/v1/auth/two-factor-challenge', [
            'challenge_id' => $challengeId,
            'method' => 'totp',
            'code' => '000000',
        ])->assertUnauthorized();

        $this->assertSame(0, $user->tokens()->count());
        $this->assertDatabaseHas('mobile_auth_challenges', [
            'challenge_hash' => hash('sha256', $challengeId),
            'failed_attempts' => 1,
            'consumed_at' => null,
        ]);
    }

    public function test_fifth_failed_factor_attempt_consumes_the_challenge(): void
    {
        $user = $this->fieldInspector(withTwoFactor: true);
        $login = $this->postJson('/api/v1/auth/login', $this->loginPayload($user));
        $challengeId = $login->json('data.challenge_id');

        $provider = Mockery::mock(TwoFactorAuthenticationProvider::class);
        $provider->shouldReceive('verify')->times(5)->andReturnFalse();
        $this->app->instance(TwoFactorAuthenticationProvider::class, $provider);

        for ($attempt = 0; $attempt < 5; $attempt++) {
            $this->postJson('/api/v1/auth/two-factor-challenge', [
                'challenge_id' => $challengeId,
                'method' => 'totp',
                'code' => '000000',
            ])->assertUnauthorized();
        }

        $challenge = MobileAuthChallenge::query()
            ->where('challenge_hash', hash('sha256', $challengeId))
            ->firstOrFail();

        $this->assertSame(5, $challenge->failed_attempts);
        $this->assertNotNull($challenge->consumed_at);
        $this->assertSame(0, $user->tokens()->count());
    }

    public function test_unverified_account_cannot_receive_a_pat_or_a_two_factor_challenge(): void
    {
        $user = $this->fieldInspector();
        $user->forceFill(['email_verified_at' => null])->save();

        $this->postJson('/api/v1/auth/login', $this->loginPayload($user))
            ->assertUnauthorized()
            ->assertJsonPath('error_code', 'AUTHENTICATION_FAILED');

        $this->assertSame(0, $user->tokens()->count());
        $this->assertSame(0, MobileAuthChallenge::query()->count());
    }

    public function test_me_rechecks_role_eligibility_on_every_request(): void
    {
        $user = $this->fieldInspector();
        $issued = app(MobilePersonalAccessTokenIssuer::class)->issue(
            $user,
            '8e03978e-40d5-43e8-bc93-6894a57f9324',
            'AIVIS Field - Test Device',
        );

        $this->withToken($issued->plainTextToken)
            ->getJson('/api/v1/auth/me')
            ->assertOk();

        DB::table('user_roles')->where('user_id', $user->getKey())->delete();

        $this->withToken($issued->plainTextToken)
            ->getJson('/api/v1/auth/me')
            ->assertForbidden();
    }

    public function test_account_without_field_inspector_role_is_rejected_without_a_pat_or_challenge(): void
    {
        $user = User::factory()->withTwoFactor()->create();

        $this->postJson('/api/v1/auth/login', $this->loginPayload($user))
            ->assertUnauthorized()
            ->assertJsonPath('error_code', 'AUTHENTICATION_FAILED');

        $this->assertSame(0, $user->tokens()->count());
        $this->assertSame(0, MobileAuthChallenge::query()->count());
    }

    public function test_mixed_internal_and_client_representative_roles_are_rejected(): void
    {
        $user = $this->fieldInspector();
        DB::table('user_roles')->insert([
            'user_id' => $user->getKey(),
            'role_slug' => 'client_representative',
        ]);

        $this->postJson('/api/v1/auth/login', $this->loginPayload($user))
            ->assertUnauthorized()
            ->assertJsonPath('error_code', 'AUTHENTICATION_FAILED');

        $this->assertSame(0, $user->tokens()->count());
    }

    public function test_fourth_new_device_is_rejected_before_a_two_factor_challenge_is_created(): void
    {
        $user = $this->fieldInspector(withTwoFactor: true);
        $issuer = app(MobilePersonalAccessTokenIssuer::class);
        $deviceIds = [
            '8e03978e-40d5-43e8-bc93-6894a57f9321',
            '8e03978e-40d5-43e8-bc93-6894a57f9322',
            '8e03978e-40d5-43e8-bc93-6894a57f9323',
        ];

        foreach ($deviceIds as $index => $deviceId) {
            $issuer->issue($user, $deviceId, 'Existing Device '.($index + 1));
        }

        $this->postJson('/api/v1/auth/login', $this->loginPayload(
            $user,
            '8e03978e-40d5-43e8-bc93-6894a57f9324',
        ))->assertStatus(400)->assertJsonPath('error_code', 'DEVICE_LIMIT_REACHED');

        $this->assertSame(3, $user->tokens()->count());
        $this->assertSame(0, MobileAuthChallenge::query()->count());
    }

    public function test_same_device_can_request_a_two_factor_challenge_when_three_devices_are_registered(): void
    {
        $user = $this->fieldInspector(withTwoFactor: true);
        $issuer = app(MobilePersonalAccessTokenIssuer::class);
        $sameDeviceId = '8e03978e-40d5-43e8-bc93-6894a57f9321';

        $issuer->issue($user, $sameDeviceId, 'Current Device');
        $issuer->issue($user, '8e03978e-40d5-43e8-bc93-6894a57f9322', 'Other Device 2');
        $issuer->issue($user, '8e03978e-40d5-43e8-bc93-6894a57f9323', 'Other Device 3');

        $this->postJson('/api/v1/auth/login', $this->loginPayload($user, $sameDeviceId))
            ->assertStatus(202);

        $this->assertSame(3, $user->tokens()->count());
        $this->assertSame(1, MobileAuthChallenge::query()->count());
    }

    public function test_challenge_is_invalidated_when_mobile_role_is_removed_after_password_login(): void
    {
        $user = $this->fieldInspector(withTwoFactor: true);
        $login = $this->postJson('/api/v1/auth/login', $this->loginPayload($user));
        $challengeId = $login->json('data.challenge_id');

        DB::table('user_roles')->where('user_id', $user->getKey())->delete();

        $this->postJson('/api/v1/auth/two-factor-challenge', [
            'challenge_id' => $challengeId,
            'method' => 'totp',
            'code' => '123456',
        ])->assertUnauthorized()->assertJsonPath('error_code', 'INVALID_CHALLENGE');

        $this->assertSame(0, $user->tokens()->count());
        $this->assertNotNull(MobileAuthChallenge::query()
            ->where('challenge_hash', hash('sha256', $challengeId))
            ->value('consumed_at'));
    }

    public function test_recovery_code_is_removed_after_successful_single_use(): void
    {
        $user = $this->fieldInspector(withTwoFactor: true);
        $login = $this->postJson('/api/v1/auth/login', $this->loginPayload($user));
        $challengeId = $login->json('data.challenge_id');

        $this->postJson('/api/v1/auth/two-factor-challenge', [
            'challenge_id' => $challengeId,
            'method' => 'recovery_code',
            'code' => 'recovery-code-1',
        ])->assertOk();

        $this->assertNotContains('recovery-code-1', $user->fresh()->recoveryCodes());
    }

    public function test_multiple_internal_roles_are_allowed_but_effective_mobile_identity_stays_field_inspector(): void
    {
        $user = $this->fieldInspector();
        DB::table('user_roles')->insert([
            'user_id' => $user->getKey(),
            'role_slug' => 'technical_reviewer',
        ]);

        $this->postJson('/api/v1/auth/login', $this->loginPayload($user))
            ->assertOk()
            ->assertJsonPath('data.user.role', 'field_inspector')
            ->assertJsonPath('data.user.account_type', 'staff');

        $this->assertSame(1, $user->tokens()->count());
    }

    public function test_deactivated_account_cannot_login_or_continue_using_an_existing_pat(): void
    {
        $user = $this->fieldInspector();
        $issued = app(MobilePersonalAccessTokenIssuer::class)->issue(
            $user,
            '8e03978e-40d5-43e8-bc93-6894a57f9324',
            'AIVIS Field - Test Device',
        );

        $user->forceFill(['deactivated_at' => now()])->save();

        $this->postJson('/api/v1/auth/login', $this->loginPayload($user))
            ->assertUnauthorized()
            ->assertJsonPath('error_code', 'AUTHENTICATION_FAILED');

        $this->withToken($issued->plainTextToken)
            ->getJson('/api/v1/auth/me')
            ->assertUnauthorized()
            ->assertJsonPath('error_code', 'ACCOUNT_UNAVAILABLE');

        $this->assertSame(1, $user->tokens()->count());
    }

    public function test_login_canonicalizes_device_uuid_and_trims_device_name(): void
    {
        $user = $this->fieldInspector();
        $deviceId = '8E03978E-40D5-43E8-BC93-6894A57F9324';
        $payload = $this->loginPayload($user, $deviceId);
        $payload['device_name'] = '  AIVIS Field - Test Device  ';

        $this->postJson('/api/v1/auth/login', $payload)->assertOk();

        $token = $user->tokens()->firstOrFail();
        $this->assertSame(strtolower($deviceId), $token->device_id);
        $this->assertSame('AIVIS Field - Test Device', $token->device_name);
    }

    public function test_login_rate_limit_is_independent_and_returns_the_mobile_error_envelope(): void
    {
        $payload = [
            'email' => 'missing@example.test',
            'password' => 'wrong-password',
            'device_id' => '8e03978e-40d5-43e8-bc93-6894a57f9324',
            'device_name' => 'AIVIS Field - Test Device',
        ];

        for ($attempt = 0; $attempt < 5; $attempt++) {
            $this->postJson('/api/v1/auth/login', $payload)->assertUnauthorized();
        }

        $this->postJson('/api/v1/auth/login', $payload)
            ->assertStatus(429)
            ->assertJsonPath('error_code', 'RATE_LIMITED');
    }

    public function test_two_factor_challenge_remains_valid_just_before_expiry_and_casts_timestamps(): void
    {
        $this->travelTo('2026-12-24 10:00:00');
        $user = $this->fieldInspector(withTwoFactor: true);
        $login = $this->postJson('/api/v1/auth/login', $this->loginPayload($user));
        $challengeId = $login->json('data.challenge_id');

        $challenge = MobileAuthChallenge::query()
            ->where('challenge_hash', hash('sha256', $challengeId))
            ->firstOrFail();

        $this->assertInstanceOf(CarbonInterface::class, $challenge->expires_at);
        $this->assertSame('2026-12-24T10:05:00+00:00', $challenge->expires_at->toIso8601String());
        $this->assertNull($challenge->consumed_at);

        $this->travel(4)->minutes();
        $this->travel(59)->seconds();

        $provider = Mockery::mock(TwoFactorAuthenticationProvider::class);
        $provider->shouldReceive('verify')->once()->with('secret', '123456')->andReturnTrue();
        $this->app->instance(TwoFactorAuthenticationProvider::class, $provider);

        $response = $this->postJson('/api/v1/auth/two-factor-challenge', [
            'challenge_id' => $challengeId,
            'method' => 'totp',
            'code' => '123456',
        ]);

        $response->assertOk()
            ->assertJsonPath('data.user.role', 'field_inspector');

        $consumedChallenge = $challenge->fresh();
        $this->assertNotNull($consumedChallenge);
        $this->assertInstanceOf(CarbonInterface::class, $consumedChallenge->consumed_at);
        $this->assertSame(1, $user->tokens()->count());
    }

    public function test_expired_two_factor_challenge_is_rejected_with_unauthorized_and_consumed(): void
    {
        $this->travelTo('2026-12-24 10:00:00');
        $user = $this->fieldInspector(withTwoFactor: true);
        $login = $this->postJson('/api/v1/auth/login', $this->loginPayload($user));
        $challengeId = $login->json('data.challenge_id');

        $challenge = MobileAuthChallenge::query()
            ->where('challenge_hash', hash('sha256', $challengeId))
            ->firstOrFail();

        $this->assertInstanceOf(CarbonInterface::class, $challenge->expires_at);
        $this->assertSame('2026-12-24T10:05:00+00:00', $challenge->expires_at->toIso8601String());

        $this->travel(5)->minutes();
        $this->travel(1)->seconds();

        $provider = Mockery::mock(TwoFactorAuthenticationProvider::class);
        $provider->shouldNotReceive('verify');
        $this->app->instance(TwoFactorAuthenticationProvider::class, $provider);

        $response = $this->postJson('/api/v1/auth/two-factor-challenge', [
            'challenge_id' => $challengeId,
            'method' => 'totp',
            'code' => '123456',
        ]);

        $response->assertUnauthorized()
            ->assertJsonPath('error_code', 'INVALID_CHALLENGE');

        $consumedChallenge = $challenge->fresh();
        $this->assertNotNull($consumedChallenge);
        $this->assertInstanceOf(CarbonInterface::class, $consumedChallenge->consumed_at);
        $this->assertSame(0, $user->tokens()->count());
    }
}
