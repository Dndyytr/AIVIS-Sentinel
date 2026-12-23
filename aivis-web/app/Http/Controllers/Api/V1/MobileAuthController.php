<?php

namespace App\Http\Controllers\Api\V1;

use App\Exceptions\ActiveMobileDeviceLimitReached;
use App\Exceptions\MobileAuthenticationRejected;
use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\MobileAccountEligibility;
use App\Services\MobileApiResponse;
use App\Services\MobileAuthChallengeService;
use App\Services\MobilePersonalAccessTokenIssuer;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;
use Laravel\Sanctum\NewAccessToken;

final class MobileAuthController extends Controller
{
    public function __construct(
        private readonly MobileAccountEligibility $eligibility,
        private readonly MobilePersonalAccessTokenIssuer $issuer,
        private readonly MobileAuthChallengeService $challenges,
    ) {
    }

    public function login(Request $request): JsonResponse
    {
        $input = $request->all();
        $input['email'] = is_string($input['email'] ?? null)
            ? Str::lower(trim($input['email']))
            : '';
        $input['device_id'] = is_string($input['device_id'] ?? null)
            ? Str::lower(trim($input['device_id']))
            : '';
        $input['device_name'] = is_string($input['device_name'] ?? null)
            ? trim($input['device_name'])
            : '';

        $validator = Validator::make($input, [
            'email' => ['required', 'string', 'email', 'max:255'],
            'password' => ['required', 'string', 'max:255'],
            'device_id' => [
                'required',
                'string',
                'regex:/\A[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\z/i',
            ],
            'device_name' => ['required', 'string', 'min:1', 'max:255'],
        ]);

        if ($validator->fails()) {
            return MobileApiResponse::error(
                'VALIDATION_ERROR',
                'Data permintaan tidak valid.',
                422,
                $validator->errors()->toArray(),
            );
        }

        $user = User::query()->where('email', $input['email'])->first();

        if ($user === null || ! Hash::check($input['password'], $user->password)) {
            return MobileApiResponse::error(
                'AUTHENTICATION_FAILED',
                'Email atau kata sandi tidak valid.',
                401,
            );
        }

        try {
            $this->eligibility->assertEligible($user);

            if ($user->hasEnabledTwoFactorAuthentication()) {
                $challenge = $this->challenges->create(
                    $user,
                    $input['device_id'],
                    $input['device_name'],
                );

                return MobileApiResponse::success($challenge, 202);
            }

            $issued = $this->issuer->issue(
                $user,
                $input['device_id'],
                $input['device_name'],
            );

            return $this->authenticatedResponse($user, $issued);
        } catch (ActiveMobileDeviceLimitReached) {
            return MobileApiResponse::error(
                'DEVICE_LIMIT_REACHED',
                'Batas tiga perangkat aktif telah tercapai. Kelola perangkat yang sudah terdaftar.',
                400,
            );
        } catch (MobileAuthenticationRejected) {
            // Keep account state and mobile-role eligibility from becoming an account-enumeration signal.
            return MobileApiResponse::error(
                'AUTHENTICATION_FAILED',
                'Akun tidak dapat masuk ke AIVIS Field. Pastikan email telah terverifikasi dan akun masih aktif; hubungi administrator bila kendala berlanjut.',
                401,
            );
        }
    }

    public function twoFactorChallenge(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'challenge_id' => ['required', 'string', 'min:32', 'max:128'],
            'method' => ['required', 'string', 'in:totp,recovery_code'],
            'code' => ['required', 'string', 'min:1', 'max:255'],
        ]);

        if ($validator->fails()) {
            return MobileApiResponse::error(
                'VALIDATION_ERROR',
                'Data permintaan tidak valid.',
                422,
                $validator->errors()->toArray(),
            );
        }

        $result = $this->challenges->complete(
            $request->string('challenge_id')->toString(),
            $request->string('method')->toString(),
            $request->string('code')->toString(),
        );

        if (isset($result['failure'])) {
            $failure = $result['failure'];

            return MobileApiResponse::error(
                $failure->errorCode,
                $failure->getMessage(),
                $failure->httpStatus,
            );
        }

        return $this->authenticatedResponse($result['user'], $result['issued']);
    }

    public function me(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return MobileApiResponse::success([
            'user' => $this->userIdentity($user),
        ]);
    }

    private function authenticatedResponse(User $user, NewAccessToken $issued): JsonResponse
    {
        return MobileApiResponse::success([
            'token' => $issued->plainTextToken,
            'token_type' => 'Bearer',
            'expires_at' => $issued->accessToken->expires_at->toIso8601String(),
            'user' => $this->userIdentity($user),
        ]);
    }

    /** @return array{id: int, name: string, email: string, role: string, account_type: string} */
    private function userIdentity(User $user): array
    {
        return [
            'id' => (int) $user->getKey(),
            'name' => (string) $user->name,
            'email' => (string) $user->email,
            'role' => 'field_inspector',
            'account_type' => 'staff',
        ];
    }
}
