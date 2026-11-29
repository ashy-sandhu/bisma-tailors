<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Device;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    /**
     * Authenticate staff user via phone or email and issue Sanctum token.
     */
    public function login(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'login' => 'required|string', // phone number or email
            'password' => 'required|string',
            'device_identifier' => 'nullable|string|max:100',
            'device_name' => 'nullable|string|max:100',
            'platform' => 'nullable|string|max:50',
            'app_version' => 'nullable|string|max:20',
            'fcm_token' => 'nullable|string',
        ]);

        $login = trim($validated['login']);

        // Normalize phone number if digits-only or starts with 0/92
        $user = User::with(['role.permissions'])
            ->where(function ($query) use ($login) {
                $query->where('phone', $login)
                    ->orWhere('email', $login);
            })
            ->first();

        if (!$user || !Hash::check($validated['password'], $user->password)) {
            throw ValidationException::withMessages([
                'login' => ['Invalid phone number or password provided.'],
            ]);
        }

        if (!$user->is_active) {
            return response()->json([
                'message' => 'Your staff account is currently inactive. Please contact the administrator.',
            ], 403);
        }

        // Track or register physical device
        $deviceIdentifier = $validated['device_identifier'] ?? 'web-session';
        if ($deviceIdentifier !== 'web-session') {
            Device::updateOrCreate(
                [
                    'user_id' => $user->id,
                    'device_identifier' => $deviceIdentifier,
                ],
                [
                    'device_name' => $validated['device_name'] ?? 'Android Device',
                    'platform' => $validated['platform'] ?? 'android',
                    'app_version' => $validated['app_version'] ?? '1.0.0',
                    'fcm_token' => $validated['fcm_token'] ?? null,
                    'ip_address' => $request->ip(),
                    'last_seen_at' => now(),
                ]
            );
        }

        // Update last login
        $user->forceFill(['last_login_at' => now()])->save();

        // Determine token abilities
        $abilities = $user->isOwner()
            ? ['*']
            : $user->role->permissions->pluck('slug')->toArray();

        $tokenName = sprintf('%s-%s', $user->role->slug ?? 'staff', substr($deviceIdentifier, 0, 16));
        $plainTextToken = $user->createToken($tokenName, $abilities)->plainTextToken;

        // Record Audit Log
        AuditLog::record(
            action: 'user.login',
            entityType: 'User',
            entityId: $user->id,
            newValues: [
                'device_identifier' => $deviceIdentifier,
                'device_name' => $validated['device_name'] ?? null,
                'ip' => $request->ip(),
            ],
            userId: $user->id
        );

        return response()->json([
            'message' => 'Authentication successful.',
            'token' => $plainTextToken,
            'user' => [
                'id' => $user->id,
                'name' => $user->name,
                'phone' => $user->phone,
                'email' => $user->email,
                'role' => $user->role->slug,
                'role_name' => $user->role->name,
                'permissions' => $abilities,
                'last_login_at' => $user->last_login_at?->toIso8601String(),
            ],
        ]);
    }

    /**
     * Terminate the current session token.
     */
    public function logout(Request $request): JsonResponse
    {
        $user = $request->user();

        if ($user && $user->currentAccessToken()) {
            AuditLog::record(
                action: 'user.logout',
                entityType: 'User',
                entityId: $user->id,
                newValues: ['token_id' => $user->currentAccessToken()->id],
                userId: $user->id
            );

            $user->currentAccessToken()->delete();
        }

        return response()->json([
            'message' => 'Logged out successfully.',
        ]);
    }

    /**
     * Retrieve authenticated user profile and active permissions.
     */
    public function me(Request $request): JsonResponse
    {
        $user = $request->user();
        $user->loadMissing(['role.permissions', 'devices']);

        return response()->json([
            'user' => [
                'id' => $user->id,
                'name' => $user->name,
                'phone' => $user->phone,
                'email' => $user->email,
                'role' => $user->role?->slug,
                'role_name' => $user->role?->name,
                'permissions' => $user->isOwner() ? ['*'] : $user->role?->permissions->pluck('slug')->toArray(),
                'devices_count' => $user->devices->count(),
                'last_login_at' => $user->last_login_at?->toIso8601String(),
            ],
        ]);
    }
}

