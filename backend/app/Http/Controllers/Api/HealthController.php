<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Throwable;

class HealthController extends Controller
{
    /**
     * Check backend system and database health.
     */
    public function check(): JsonResponse
    {
        $databaseStatus = 'disconnected';
        $databaseLatencyMs = null;

        try {
            $start = microtime(true);
            DB::connection()->getPdo();
            $databaseLatencyMs = round((microtime(true) - $start) * 1000, 2);
            $databaseStatus = 'connected';
        } catch (Throwable $e) {
            $databaseStatus = 'error: ' . $e->getMessage();
        }

        $isHealthy = $databaseStatus === 'connected';

        return response()->json([
            'status' => $isHealthy ? 'ok' : 'degraded',
            'service' => 'Bisma Tailors Backend API',
            'version' => '1.0.0',
            'environment' => config('app.env'),
            'timestamp' => now()->toIso8601String(),
            'php_version' => PHP_VERSION,
            'database' => [
                'status' => $databaseStatus,
                'latency_ms' => $databaseLatencyMs,
                'driver' => config('database.default'),
            ],
            'domains' => [
                'public' => config('domains.public'),
                'workroom' => config('domains.workroom'),
                'api' => config('domains.api'),
            ],
        ], $isHealthy ? 200 : 503);
    }
}

