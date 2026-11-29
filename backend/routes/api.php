<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CustomerController;
use App\Http\Controllers\Api\DashboardController;
use App\Http\Controllers\Api\HealthController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\OrderController;
use App\Http\Controllers\Api\SyncController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| API Routes — Bisma Tailors
|--------------------------------------------------------------------------
|
| Authoritative REST API consumed by the Flutter mobile application,
| management workroom, and integrated client services.
|
*/

// Health checks
Route::get('/health', [HealthController::class, 'check'])->name('api.health.root');
Route::get('/v1/health', [HealthController::class, 'check'])->name('api.v1.health');

// API Version 1
Route::prefix('v1')->group(function () {
    // Public Authentication
    Route::post('/auth/login', [AuthController::class, 'login'])->name('api.v1.auth.login');

    // Protected Staff Routes
    Route::middleware('auth:sanctum')->group(function () {
        // Auth
        Route::post('/auth/logout', [AuthController::class, 'logout'])->name('api.v1.auth.logout');
        Route::get('/auth/me', [AuthController::class, 'me'])->name('api.v1.auth.me');

        // Dashboard KPI & Feeds
        Route::get('/dashboard/summary', [DashboardController::class, 'summary'])->name('api.v1.dashboard.summary');

        // Customers
        Route::get('/customers', [CustomerController::class, 'index'])->name('api.v1.customers.index');
        Route::post('/customers', [CustomerController::class, 'store'])->name('api.v1.customers.store');
        Route::get('/customers/{id}', [CustomerController::class, 'show'])->name('api.v1.customers.show');
        Route::put('/customers/{id}', [CustomerController::class, 'update'])->name('api.v1.customers.update');
        Route::delete('/customers/{id}', [CustomerController::class, 'destroy'])->name('api.v1.customers.destroy');
        Route::post('/customers/{id}/measurements', [CustomerController::class, 'updateMeasurements'])->name('api.v1.customers.measurements');

        // Orders
        Route::get('/orders', [OrderController::class, 'index'])->name('api.v1.orders.index');
        Route::post('/orders', [OrderController::class, 'store'])->name('api.v1.orders.store');
        Route::get('/orders/{id}', [OrderController::class, 'show'])->name('api.v1.orders.show');
        Route::put('/orders/{id}', [OrderController::class, 'update'])->name('api.v1.orders.update');
        Route::delete('/orders/{id}', [OrderController::class, 'destroy'])->name('api.v1.orders.destroy');
        Route::patch('/orders/{id}/status', [OrderController::class, 'updateStatus'])->name('api.v1.orders.status');
        Route::post('/orders/{id}/payments', [OrderController::class, 'recordPayment'])->name('api.v1.orders.payments');
        Route::post('/orders/{id}/deliver', [OrderController::class, 'markDelivered'])->name('api.v1.orders.deliver');
        Route::post('/orders/{id}/photos', [OrderController::class, 'uploadPhoto'])->name('api.v1.orders.photos.upload');

        // Offline Batch & Downward Two-Way Sync
        Route::post('/sync/batch-intake', [SyncController::class, 'batchIntake'])->name('api.v1.sync.batch');
        Route::get('/sync/pull', [SyncController::class, 'pull'])->name('api.v1.sync.pull');

        // Multi-Device Real-Time App Notifications
        Route::get('/notifications/feed', [NotificationController::class, 'feed'])->name('api.v1.notifications.feed');
        Route::get('/notifications/stream', [NotificationController::class, 'stream'])->name('api.v1.notifications.stream');
        Route::post('/notifications/trigger-9am', function () {
            $created = NotificationController::generate9amDailyBriefing();
            return response()->json([
                'message' => '9 AM briefings dispatched',
                'count' => count($created),
                'notifications' => $created,
            ]);
        })->name('api.v1.notifications.trigger_9am');
    });
});
