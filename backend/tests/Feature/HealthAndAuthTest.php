<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class HealthAndAuthTest extends TestCase
{
    public function test_health_check_endpoint_returns_ok(): void
    {
        $response = $this->getJson('/api/v1/health');

        $response->assertStatus(200)
            ->assertJson([
                'status' => 'ok',
                'service' => 'Bisma Tailors Backend API',
                'database' => [
                    'status' => 'connected',
                ],
            ]);
    }

    public function test_login_fails_with_invalid_credentials(): void
    {
        $response = $this->postJson('/api/v1/auth/login', [
            'login' => '0308910018',
            'password' => 'wrongpassword',
        ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['login']);
    }

    public function test_login_succeeds_and_issues_token(): void
    {
        $response = $this->postJson('/api/v1/auth/login', [
            'login' => '0308910018',
            'password' => 'bisma123',
            'device_identifier' => 'test-device-uuid-123',
            'device_name' => 'OnePlus HD1900',
        ]);

        $response->assertStatus(200)
            ->assertJsonStructure([
                'message',
                'token',
                'user' => [
                    'id',
                    'name',
                    'phone',
                    'role',
                    'permissions',
                ],
            ]);

        $token = $response->json('token');
        $this->assertNotEmpty($token);

        // Test GET /api/v1/auth/me with Bearer token
        $meResponse = $this->withHeader('Authorization', 'Bearer ' . $token)
            ->getJson('/api/v1/auth/me');

        $meResponse->assertStatus(200)
            ->assertJson([
                'user' => [
                    'phone' => '0308910018',
                    'role' => 'owner',
                ],
            ]);

        // Test POST /api/v1/auth/logout
        $logoutResponse = $this->withHeader('Authorization', 'Bearer ' . $token)
            ->postJson('/api/v1/auth/logout');

        $logoutResponse->assertStatus(200)
            ->assertJson(['message' => 'Logged out successfully.']);
    }
}

