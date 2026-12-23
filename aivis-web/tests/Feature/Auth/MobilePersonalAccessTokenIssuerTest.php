<?php

namespace Tests\Feature\Auth;

use App\Exceptions\ActiveMobileDeviceLimitReached;
use App\Models\User;
use App\Services\MobilePersonalAccessTokenIssuer;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class MobilePersonalAccessTokenIssuerTest extends TestCase
{
    use RefreshDatabase;

    private function fieldInspector(): User
    {
        $user = User::factory()->create();

        DB::table('user_roles')->insert([
            'user_id' => $user->getKey(),
            'role_slug' => 'field_inspector',
        ]);

        return $user;
    }

    public function test_it_issues_a_device_bound_token_with_an_absolute_90_day_expiry(): void
    {
        $user = $this->fieldInspector();
        $issuedBefore = now();
        $deviceId = '8e03978e-40d5-43e8-bc93-6894a57f9324';
        $deviceName = 'AIVIS Field - Pixel';

        $issued = app(MobilePersonalAccessTokenIssuer::class)->issue($user, $deviceId, $deviceName);
        $issuedAfter = now();
        $storedToken = $issued->accessToken->fresh();

        $this->assertSame($deviceName, $storedToken->name);
        $this->assertSame($deviceId, $storedToken->device_id);
        $this->assertSame($deviceName, $storedToken->device_name);
        $this->assertSame(['field:mobile'], $storedToken->abilities);
        $this->assertGreaterThanOrEqual($issuedBefore->copy()->addDays(90)->timestamp, $storedToken->expires_at->timestamp);
        $this->assertLessThanOrEqual($issuedAfter->copy()->addDays(90)->timestamp, $storedToken->expires_at->timestamp);
        $this->assertSame(1, $user->tokens()->count());
        $this->assertNotSame('', $issued->plainTextToken);
    }

    public function test_relogin_from_the_same_device_replaces_only_that_devices_token(): void
    {
        $user = $this->fieldInspector();
        $issuer = app(MobilePersonalAccessTokenIssuer::class);
        $deviceId = '8e03978e-40d5-43e8-bc93-6894a57f9324';

        $first = $issuer->issue($user, $deviceId, 'AIVIS Field - Pixel');
        $second = $issuer->issue($user, $deviceId, 'AIVIS Field - Pixel Updated');

        $this->assertDatabaseMissing('personal_access_tokens', ['id' => $first->accessToken->getKey()]);
        $this->assertDatabaseHas('personal_access_tokens', [
            'id' => $second->accessToken->getKey(),
            'tokenable_id' => $user->getKey(),
            'device_id' => $deviceId,
        ]);
        $this->assertSame(1, $user->tokens()->count());

        $this->withToken($first->plainTextToken)->getJson('/api/v1/auth/me')->assertUnauthorized();
        $this->withToken($second->plainTextToken)->getJson('/api/v1/auth/me')->assertOk();
    }

    public function test_it_rejects_a_fourth_active_device_without_removing_existing_tokens(): void
    {
        $user = $this->fieldInspector();
        $issuer = app(MobilePersonalAccessTokenIssuer::class);

        $issuer->issue($user, '8e03978e-40d5-43e8-bc93-6894a57f9321', 'Device 1');
        $issuer->issue($user, '8e03978e-40d5-43e8-bc93-6894a57f9322', 'Device 2');
        $issuer->issue($user, '8e03978e-40d5-43e8-bc93-6894a57f9323', 'Device 3');

        try {
            $issuer->issue($user, '8e03978e-40d5-43e8-bc93-6894a57f9324', 'Device 4');
            $this->fail('A fourth active device should be rejected.');
        } catch (ActiveMobileDeviceLimitReached) {
            $this->assertSame(3, $user->tokens()->count());
        }
    }

    public function test_expired_tokens_do_not_consume_a_device_slot_and_are_rejected_by_sanctum(): void
    {
        $user = $this->fieldInspector();
        $issuer = app(MobilePersonalAccessTokenIssuer::class);

        $expired = $issuer->issue($user, '8e03978e-40d5-43e8-bc93-6894a57f9321', 'Expired device');
        $expired->accessToken->forceFill(['expires_at' => now()->subSecond()])->save();

        $issuer->issue($user, '8e03978e-40d5-43e8-bc93-6894a57f9322', 'Device 2');
        $issuer->issue($user, '8e03978e-40d5-43e8-bc93-6894a57f9323', 'Device 3');
        $fourth = $issuer->issue($user, '8e03978e-40d5-43e8-bc93-6894a57f9324', 'Device 4');

        $this->assertSame(4, $user->tokens()->count());
        $this->withToken($expired->plainTextToken)->getJson('/api/v1/auth/me')->assertUnauthorized();
        $this->withToken($fourth->plainTextToken)->getJson('/api/v1/auth/me')->assertOk();
    }

    public function test_it_stores_only_the_sha256_hash_and_hides_sensitive_token_metadata(): void
    {
        $user = $this->fieldInspector();
        $issued = app(MobilePersonalAccessTokenIssuer::class)->issue(
            $user,
            '8e03978e-40d5-43e8-bc93-6894a57f9324',
            'AIVIS Field - Pixel',
        );

        $storedToken = $issued->accessToken->fresh();
        $parts = explode('|', $issued->plainTextToken, 2);

        $this->assertCount(2, $parts);
        $this->assertSame(hash('sha256', $parts[1]), $storedToken->getRawOriginal('token'));
        $this->assertNotSame($parts[1], $storedToken->getRawOriginal('token'));
        $storedHash = $storedToken->getRawOriginal('token');

        $serialized = $storedToken->toArray();
        $this->assertArrayNotHasKey('token', $serialized);
        $this->assertArrayNotHasKey('device_id', $serialized);
        $this->assertArrayNotHasKey('device_name', $serialized);

        $json = $storedToken->toJson();
        $this->assertStringNotContainsString($parts[1], $json);
        $this->assertStringNotContainsString($storedHash, $json);
        $this->assertStringNotContainsString($storedToken->device_id, $json);
        $jsonData = json_decode($json, true, 512, JSON_THROW_ON_ERROR);
        $this->assertArrayNotHasKey('device_id', $jsonData);
        $this->assertArrayNotHasKey('device_name', $jsonData);
        $this->assertArrayNotHasKey('token', $jsonData);
    }

    public function test_rotating_one_device_does_not_revoke_another_devices_token(): void
    {
        $user = $this->fieldInspector();
        $issuer = app(MobilePersonalAccessTokenIssuer::class);
        $deviceA = '8e03978e-40d5-43e8-bc93-6894a57f9321';
        $deviceB = '8e03978e-40d5-43e8-bc93-6894a57f9322';

        $firstA = $issuer->issue($user, $deviceA, 'Device A');
        $tokenB = $issuer->issue($user, $deviceB, 'Device B');
        $secondA = $issuer->issue($user, $deviceA, 'Device A Updated');

        $this->assertDatabaseMissing('personal_access_tokens', ['id' => $firstA->accessToken->getKey()]);
        $this->assertDatabaseHas('personal_access_tokens', [
            'id' => $secondA->accessToken->getKey(),
            'device_id' => $deviceA,
        ]);
        $this->assertDatabaseHas('personal_access_tokens', [
            'id' => $tokenB->accessToken->getKey(),
            'device_id' => $deviceB,
        ]);
        $this->assertSame(2, $user->tokens()->count());
        $this->withToken($tokenB->plainTextToken)->getJson('/api/v1/auth/me')->assertOk();
    }

    public function test_device_uniqueness_is_scoped_to_the_account(): void
    {
        $firstUser = $this->fieldInspector();
        $secondUser = $this->fieldInspector();
        $issuer = app(MobilePersonalAccessTokenIssuer::class);
        $deviceId = '8e03978e-40d5-43e8-bc93-6894a57f9324';

        $firstIssued = $issuer->issue($firstUser, $deviceId, 'First account device');
        $secondIssued = $issuer->issue($secondUser, $deviceId, 'Second account device');

        $this->assertSame(1, $firstUser->tokens()->count());
        $this->assertSame(1, $secondUser->tokens()->count());
        $this->assertNotSame($firstIssued->accessToken->getKey(), $secondIssued->accessToken->getKey());

        try {
            $firstUser->tokens()->create([
                'name' => 'Duplicate device',
                'token' => hash('sha256', bin2hex(random_bytes(32))),
                'abilities' => ['field:mobile'],
                'expires_at' => now()->addDays(90),
                'device_id' => $deviceId,
                'device_name' => 'Duplicate device',
            ]);

            $this->fail('The database must reject a duplicate device for the same account.');
        } catch (\Illuminate\Database\QueryException) {
            $this->assertSame(1, $firstUser->tokens()->count());
        }
    }

    public function test_rejecting_a_fourth_device_preserves_the_exact_existing_tokens(): void
    {
        $user = $this->fieldInspector();
        $issuer = app(MobilePersonalAccessTokenIssuer::class);

        $issuer->issue($user, '8e03978e-40d5-43e8-bc93-6894a57f9321', 'Device 1');
        $issuer->issue($user, '8e03978e-40d5-43e8-bc93-6894a57f9322', 'Device 2');
        $issuer->issue($user, '8e03978e-40d5-43e8-bc93-6894a57f9323', 'Device 3');

        $before = $user->tokens()
            ->orderBy('id')
            ->get(['id', 'device_id'])
            ->map(fn ($token): array => [(int) $token->id, $token->device_id])
            ->all();

        try {
            $issuer->issue($user, '8e03978e-40d5-43e8-bc93-6894a57f9324', 'Device 4');
            $this->fail('A fourth active device should be rejected.');
        } catch (ActiveMobileDeviceLimitReached) {
            $after = $user->tokens()
                ->orderBy('id')
                ->get(['id', 'device_id'])
                ->map(fn ($token): array => [(int) $token->id, $token->device_id])
                ->all();

            $this->assertSame($before, $after);
            $this->assertCount(3, $after);
        }
    }
}
