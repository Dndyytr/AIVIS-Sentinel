<?php

namespace Tests\Feature\Auth;

use App\Models\AuditLog;
use App\Models\PersonalAccessToken;
use App\Models\User;
use App\Services\AccountAccessRevocationService;
use App\Services\MobilePersonalAccessTokenIssuer;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\URL;
use Illuminate\Support\Str;
use Laravel\Fortify\Contracts\TwoFactorAuthenticationProvider;
use Laravel\Fortify\Events\ValidTwoFactorAuthenticationCodeProvided;
use PragmaRX\Google2FA\Google2FA;
use Tests\TestCase;

class AccountDeactivationEnforcementTest extends TestCase
{
    use RefreshDatabase;

    private function fieldInspector(bool $deactivated = false): User
    {
        $user = User::factory()->create([
            'deactivated_at' => $deactivated ? now() : null,
        ]);

        DB::table('user_roles')->insert([
            'user_id' => $user->getKey(),
            'role_slug' => 'field_inspector',
        ]);

        return $user;
    }

    public function test_deactivated_user_cannot_authenticate_via_web_fortify_login(): void
    {
        $user = $this->fieldInspector(deactivated: true);

        $response = $this->post(route('login.store'), [
            'email' => $user->email,
            'password' => 'password',
        ]);

        $response->assertSessionHasErrors('email');
        $this->assertGuest();
    }

    public function test_deactivated_user_with_two_factor_cannot_start_web_2fa_challenge(): void
    {
        $user = User::factory()->withTwoFactor()->create([
            'deactivated_at' => now(),
        ]);

        $response = $this->post(route('login.store'), [
            'email' => $user->email,
            'password' => 'password',
        ]);

        $response->assertSessionHasErrors('email');
        $response->assertSessionMissing('login.id');
        $this->assertGuest();
    }

    public function test_deactivated_user_with_existing_web_session_is_logged_out_and_csrf_rotated(): void
    {
        $user = User::factory()->create();
        $user->forceFill(['deactivated_at' => now()])->save();

        $session = $this->app->make('session.store');
        $session->start();
        $oldToken = $session->token();

        $this->withSession(['_token' => $oldToken])
            ->actingAs($user)
            ->get(route('dashboard'))
            ->assertRedirect(route('login'));

        $this->assertGuest();
        $this->assertNotSame($oldToken, session()->token());
    }

    /**
     * @return array{0: User, 1: string, 2: string}
     */
    private function createActiveTwoFactorUser(): array
    {
        $google2fa = $this->app->make(Google2FA::class);
        $secret = $google2fa->generateSecretKey();
        $recoveryCode = 'recovery-code-'.Str::random(12);

        $user = User::factory()->create([
            'two_factor_secret' => encrypt($secret),
            'two_factor_recovery_codes' => encrypt(json_encode([$recoveryCode])),
            'two_factor_confirmed_at' => now(),
        ]);

        return [$user, $secret, $recoveryCode];
    }

    public function test_deactivated_user_cannot_complete_pending_totp_2fa_challenge_with_residual_session(): void
    {
        Event::fake([ValidTwoFactorAuthenticationCodeProvided::class]);
        $this->assertSame('array', config('session.driver'));

        [$user, $secret] = $this->createActiveTwoFactorUser();
        $otp = $this->app->make(Google2FA::class)->getCurrentOtp($secret);

        $this->post(route('login.store'), [
            'email' => $user->email,
            'password' => 'password',
            'remember' => true,
        ])
            ->assertRedirect(route('two-factor.login'))
            ->assertSessionHas('login.id', $user->getKey())
            ->assertSessionHas('login.remember', true);
        $this->assertGuest();

        $user->forceFill(['deactivated_at' => now()])->save();

        $response = $this->post(route('two-factor.login.store'), [
            'code' => $otp,
        ]);

        $response->assertRedirect(route('two-factor.login'))
            ->assertSessionHasErrors([
                'code' => __('The provided two factor authentication code was invalid.'),
            ])
            ->assertSessionMissing('login.id')
            ->assertSessionMissing('login.remember');
        $this->assertGuest();
        Event::assertNotDispatched(ValidTwoFactorAuthenticationCodeProvided::class);

        $this->get(route('two-factor.login'))->assertRedirect(route('login'));

        $this->post(route('two-factor.login.store'), [
            'code' => $otp,
        ])
            ->assertRedirect(route('two-factor.login'))
            ->assertSessionHasErrors('code')
            ->assertSessionMissing('login.id')
            ->assertSessionMissing('login.remember');
        $this->assertGuest();
    }

    public function test_deactivated_user_pending_totp_challenge_json_returns_generic_validation_error(): void
    {
        Event::fake([ValidTwoFactorAuthenticationCodeProvided::class]);
        $this->assertSame('array', config('session.driver'));

        [$user, $secret] = $this->createActiveTwoFactorUser();
        $otp = $this->app->make(Google2FA::class)->getCurrentOtp($secret);

        $this->post(route('login.store'), [
            'email' => $user->email,
            'password' => 'password',
            'remember' => true,
        ])
            ->assertRedirect(route('two-factor.login'))
            ->assertSessionHas('login.id', $user->getKey());
        $this->assertGuest();

        $user->forceFill(['deactivated_at' => now()])->save();

        $this->postJson(route('two-factor.login.store'), [
            'code' => $otp,
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('code')
            ->assertJsonMissing(['error_code' => 'ACCOUNT_UNAVAILABLE'])
            ->assertSessionMissing('login.id')
            ->assertSessionMissing('login.remember');
        $this->assertGuest();
        Event::assertNotDispatched(ValidTwoFactorAuthenticationCodeProvided::class);
    }

    public function test_deactivated_user_cannot_complete_pending_recovery_code_2fa_challenge_and_code_not_consumed(): void
    {
        Event::fake([ValidTwoFactorAuthenticationCodeProvided::class]);
        $this->assertSame('array', config('session.driver'));

        [$user, , $recoveryCode] = $this->createActiveTwoFactorUser();

        $this->post(route('login.store'), [
            'email' => $user->email,
            'password' => 'password',
            'remember' => true,
        ])
            ->assertRedirect(route('two-factor.login'))
            ->assertSessionHas('login.id', $user->getKey())
            ->assertSessionHas('login.remember', true);
        $this->assertGuest();

        $user->forceFill(['deactivated_at' => now()])->save();

        $this->post(route('two-factor.login.store'), [
            'recovery_code' => $recoveryCode,
        ])
            ->assertRedirect(route('two-factor.login'))
            ->assertSessionHasErrors([
                'recovery_code' => __('The provided two factor recovery code was invalid.'),
            ])
            ->assertSessionMissing('login.id')
            ->assertSessionMissing('login.remember');
        $this->assertGuest();
        Event::assertNotDispatched(ValidTwoFactorAuthenticationCodeProvided::class);
        $this->assertContains($recoveryCode, $user->fresh()->recoveryCodes());

        $this->get(route('two-factor.login'))->assertRedirect(route('login'));

        $this->post(route('two-factor.login.store'), [
            'recovery_code' => $recoveryCode,
        ])
            ->assertRedirect(route('two-factor.login'))
            ->assertSessionHasErrors('recovery_code');
        $this->assertGuest();
    }

    public function test_deactivated_user_pending_recovery_code_json_fails_generically_and_preserves_code(): void
    {
        Event::fake([ValidTwoFactorAuthenticationCodeProvided::class]);

        [$user, , $recoveryCode] = $this->createActiveTwoFactorUser();

        $this->post(route('login.store'), [
            'email' => $user->email,
            'password' => 'password',
            'remember' => true,
        ])->assertRedirect(route('two-factor.login'));
        $this->assertGuest();

        $user->forceFill(['deactivated_at' => now()])->save();

        $this->postJson(route('two-factor.login.store'), [
            'recovery_code' => $recoveryCode,
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('recovery_code')
            ->assertJsonMissing(['error_code' => 'ACCOUNT_UNAVAILABLE'])
            ->assertSessionMissing('login.id')
            ->assertSessionMissing('login.remember');
        $this->assertGuest();
        $this->assertContains($recoveryCode, $user->fresh()->recoveryCodes());
        Event::assertNotDispatched(ValidTwoFactorAuthenticationCodeProvided::class);
    }

    public function test_get_two_factor_challenge_clears_pending_session_when_user_deactivated(): void
    {
        [$user] = $this->createActiveTwoFactorUser();

        $this->post(route('login.store'), [
            'email' => $user->email,
            'password' => 'password',
            'remember' => true,
        ])
            ->assertRedirect(route('two-factor.login'))
            ->assertSessionHas('login.id', $user->getKey())
            ->assertSessionHas('login.remember', true);

        $user->forceFill(['deactivated_at' => now()])->save();

        $this->get(route('two-factor.login'))
            ->assertRedirect(route('login'))
            ->assertSessionMissing('login.id')
            ->assertSessionMissing('login.remember');
        $this->assertGuest();
    }

    public function test_user_deactivated_during_totp_verification_is_blocked_before_guard_login(): void
    {
        Event::fake([ValidTwoFactorAuthenticationCodeProvided::class]);

        [$user, $secret] = $this->createActiveTwoFactorUser();
        $otp = $this->app->make(Google2FA::class)->getCurrentOtp($secret);

        $this->post(route('login.store'), [
            'email' => $user->email,
            'password' => 'password',
            'remember' => true,
        ])->assertRedirect(route('two-factor.login'));
        $this->assertGuest();

        $this->mock(TwoFactorAuthenticationProvider::class)
            ->shouldReceive('verify')
            ->once()
            ->andReturnUsing(function () use ($user): bool {
                $user->forceFill(['deactivated_at' => now()])->save();

                return true;
            });

        $this->post(route('two-factor.login.store'), [
            'code' => $otp,
        ])
            ->assertRedirect(route('two-factor.login'))
            ->assertSessionHasErrors([
                'code' => __('The provided two factor authentication code was invalid.'),
            ])
            ->assertSessionMissing('login.id')
            ->assertSessionMissing('login.remember');
        $this->assertGuest();
        Event::assertNotDispatched(ValidTwoFactorAuthenticationCodeProvided::class);
    }

    public function test_active_user_can_still_complete_totp_recovery_code_and_normal_web_login(): void
    {
        [$totpUser, $secret] = $this->createActiveTwoFactorUser();
        $otp = $this->app->make(Google2FA::class)->getCurrentOtp($secret);

        $this->post(route('login.store'), [
            'email' => $totpUser->email,
            'password' => 'password',
        ])->assertRedirect(route('two-factor.login'));
        $this->assertGuest();

        $this->post(route('two-factor.login.store'), [
            'code' => $otp,
        ])
            ->assertRedirect(route('dashboard'))
            ->assertSessionMissing('login.id')
            ->assertSessionMissing('login.remember');
        $this->assertAuthenticatedAs($totpUser);
        $this->post(route('logout'))->assertRedirect(route('home'));
        $this->assertGuest();

        [$recoveryUser, , $recoveryCode] = $this->createActiveTwoFactorUser();

        $this->post(route('login.store'), [
            'email' => $recoveryUser->email,
            'password' => 'password',
        ])->assertRedirect(route('two-factor.login'));

        $this->post(route('two-factor.login.store'), [
            'recovery_code' => $recoveryCode,
        ])
            ->assertRedirect(route('dashboard'))
            ->assertSessionMissing('login.id')
            ->assertSessionMissing('login.remember');
        $this->assertAuthenticatedAs($recoveryUser);
        $this->assertNotContains($recoveryCode, $recoveryUser->fresh()->recoveryCodes());
        $this->post(route('logout'))->assertRedirect(route('home'));

        $normalUser = User::factory()->create();
        $this->post(route('login.store'), [
            'email' => $normalUser->email,
            'password' => 'password',
        ])->assertRedirect(route('dashboard'));
        $this->assertAuthenticatedAs($normalUser);
    }

    public function test_failed_web_login_does_not_enumerate_account_existence_or_deactivation_state(): void
    {
        $active = User::factory()->create();
        $deactivated = User::factory()->create(['deactivated_at' => now()]);
        $expectedMessage = trans('auth.failed');

        $cases = [
            ['email' => 'missing-'.Str::random(8).'@example.test', 'password' => 'password'],
            ['email' => $active->email, 'password' => 'wrong-password'],
            ['email' => $deactivated->email, 'password' => 'password'],
        ];

        foreach ($cases as $payload) {
            $response = $this->post(route('login.store'), $payload);
            $response->assertSessionHasErrors(['email' => $expectedMessage]);
            $this->assertGuest();
        }
    }

    public function test_deactivated_user_is_blocked_on_verification_verify_and_two_factor_confirm_routes(): void
    {
        $unverified = User::factory()->unverified()->create(['deactivated_at' => now()]);
        $signedUrl = URL::temporarySignedRoute(
            'verification.verify',
            now()->addMinutes(60),
            ['id' => $unverified->getKey(), 'hash' => sha1($unverified->email)],
        );

        $session = $this->app->make('session.store');
        $session->start();
        $oldToken = $session->token();

        $this->withSession(['_token' => $oldToken])
            ->actingAs($unverified)
            ->get($signedUrl)
            ->assertRedirect(route('login'));
        $this->assertGuest();
        $this->assertNotSame($oldToken, session()->token());
        $this->assertNull($unverified->fresh()->email_verified_at);

        $this->actingAs($unverified)
            ->getJson($signedUrl)
            ->assertUnauthorized()
            ->assertJsonPath('error_code', 'ACCOUNT_UNAVAILABLE');
        $this->assertGuest();
        $this->assertNull($unverified->fresh()->email_verified_at);

        $secret = $this->app->make(Google2FA::class)->generateSecretKey();
        $otp = $this->app->make(Google2FA::class)->getCurrentOtp($secret);
        $twoFactorPending = User::factory()->create([
            'deactivated_at' => now(),
            'two_factor_secret' => encrypt($secret),
            'two_factor_recovery_codes' => encrypt(json_encode(['recovery-code-confirm'])),
            'two_factor_confirmed_at' => null,
        ]);

        $session->start();
        $oldTokenConfirm = $session->token();

        $this->withSession([
            '_token' => $oldTokenConfirm,
            'auth.password_confirmed_at' => time(),
        ])
            ->actingAs($twoFactorPending)
            ->post(route('two-factor.confirm'), ['code' => $otp])
            ->assertRedirect(route('login'));
        $this->assertGuest();
        $this->assertNotSame($oldTokenConfirm, session()->token());
        $this->assertNull($twoFactorPending->fresh()->two_factor_confirmed_at);

        $this->withSession([
            'auth.password_confirmed_at' => time(),
        ])
            ->actingAs($twoFactorPending)
            ->postJson(route('two-factor.confirm'), ['code' => $otp])
            ->assertUnauthorized()
            ->assertJsonPath('error_code', 'ACCOUNT_UNAVAILABLE');
        $this->assertGuest();
        $this->assertNull($twoFactorPending->fresh()->two_factor_confirmed_at);
    }

    public function test_deactivated_user_is_blocked_across_authenticated_fortify_web_routes(): void
    {
        $user = User::factory()->unverified()->create(['deactivated_at' => now()]);

        $cases = [
            ['GET', route('dashboard')],
            ['GET', route('profile.edit')],
            ['GET', route('security.edit')],
            ['GET', route('appearance.edit')],
            ['GET', route('verification.notice')],
            ['POST', route('verification.send')],
            ['GET', route('password.confirm')],
            ['POST', route('password.confirm.store')],
            ['GET', route('password.confirmation')],
            ['POST', route('two-factor.enable')],
            ['DELETE', route('two-factor.disable')],
            ['GET', route('two-factor.qr-code')],
            ['GET', route('two-factor.secret-key')],
            ['GET', route('two-factor.recovery-codes')],
            ['POST', route('two-factor.regenerate-recovery-codes')],
        ];

        foreach ($cases as [$method, $uri]) {
            $this->actingAs($user)
                ->call($method, $uri)
                ->assertRedirect(route('login'));
            $this->assertGuest();

            $this->actingAs($user)
                ->json($method, $uri)
                ->assertUnauthorized()
                ->assertJsonPath('error_code', 'ACCOUNT_UNAVAILABLE');
            $this->assertGuest();
        }
    }

    public function test_deactivated_user_can_still_use_web_logout(): void
    {
        $user = User::factory()->create(['deactivated_at' => now()]);

        $this->actingAs($user)
            ->post(route('logout'))
            ->assertRedirect(route('home'));

        $this->assertGuest();
    }

    public function test_active_user_can_still_access_authenticated_web_and_fortify_routes(): void
    {
        $user = User::factory()->create();

        $this->actingAs($user)->get(route('dashboard'))->assertOk();
        $this->actingAs($user)->getJson(route('password.confirmation'))->assertOk();
    }

    public function test_revocation_service_revokes_only_target_users_tokens_and_sessions_and_preserves_user_row(): void
    {
        $target = $this->fieldInspector();
        $other = $this->fieldInspector();

        /** @var MobilePersonalAccessTokenIssuer $issuer */
        $issuer = $this->app->make(MobilePersonalAccessTokenIssuer::class);
        $t1 = $issuer->issue($target, (string) Str::uuid(), 'Target Dev 1');
        $t2 = $issuer->issue($target, (string) Str::uuid(), 'Target Dev 2');
        $o1 = $issuer->issue($other, (string) Str::uuid(), 'Other Dev 1');

        DB::table('sessions')->insert([
            [
                'id' => 'target-session-1',
                'user_id' => $target->getKey(),
                'ip_address' => '127.0.0.1',
                'user_agent' => 'Browser A',
                'payload' => 'payload-a',
                'last_activity' => time(),
            ],
            [
                'id' => 'target-session-2',
                'user_id' => $target->getKey(),
                'ip_address' => '127.0.0.1',
                'user_agent' => 'Browser B',
                'payload' => 'payload-b',
                'last_activity' => time(),
            ],
            [
                'id' => 'other-session-1',
                'user_id' => $other->getKey(),
                'ip_address' => '127.0.0.1',
                'user_agent' => 'Browser C',
                'payload' => 'payload-c',
                'last_activity' => time(),
            ],
        ]);

        /** @var AccountAccessRevocationService $service */
        $service = $this->app->make(AccountAccessRevocationService::class);
        $result = $service->deactivateAndRevokeAll($target);

        $this->assertSame(2, $result['revoked_tokens']);
        $this->assertSame(2, $result['revoked_sessions']);
        $this->assertNotNull($target->fresh()->deactivated_at);
        $this->assertNull($other->fresh()->deactivated_at);

        $this->assertDatabaseMissing('personal_access_tokens', ['id' => $t1->accessToken->getKey()]);
        $this->assertDatabaseMissing('personal_access_tokens', ['id' => $t2->accessToken->getKey()]);
        $this->assertDatabaseHas('personal_access_tokens', ['id' => $o1->accessToken->getKey()]);

        $this->assertDatabaseMissing('sessions', ['id' => 'target-session-1']);
        $this->assertDatabaseMissing('sessions', ['id' => 'target-session-2']);
        $this->assertDatabaseHas('sessions', ['id' => 'other-session-1']);
    }

    public function test_deactivated_user_still_cannot_access_mobile_me_but_can_logout_existing_pat(): void
    {
        $user = $this->fieldInspector();
        /** @var MobilePersonalAccessTokenIssuer $issuer */
        $issuer = $this->app->make(MobilePersonalAccessTokenIssuer::class);
        $issued = $issuer->issue($user, (string) Str::uuid(), 'Device Before Deactivation');

        $user->forceFill(['deactivated_at' => now()])->save();

        $this->withHeader('Authorization', 'Bearer '.$issued->plainTextToken)
            ->getJson('/api/v1/auth/me')
            ->assertUnauthorized()
            ->assertJsonPath('error_code', 'ACCOUNT_UNAVAILABLE');

        $this->withHeader('Authorization', 'Bearer '.$issued->plainTextToken)
            ->postJson('/api/v1/auth/logout')
            ->assertOk()
            ->assertJsonPath('data.revoked', true);

        $this->assertSame(0, PersonalAccessToken::query()->whereKey($issued->accessToken->getKey())->count());
        $this->assertSame(1, AuditLog::query()->where('action', 'auth.logout')->count());
    }
}
