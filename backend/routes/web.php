<?php

use App\Http\Controllers\Web\PublicWebsiteController;
use App\Http\Controllers\Web\WorkroomAuthController;
use App\Http\Controllers\Web\WorkroomCustomerController;
use App\Http\Controllers\Web\WorkroomDashboardController;
use App\Http\Controllers\Web\WorkroomFinanceController;
use App\Http\Controllers\Web\WorkroomOrderController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| Web Routes — Domain-Based Multi-Portal Routing
|--------------------------------------------------------------------------
|
| - tailors.bismamall.com: Public customer-facing website
| - workroom.tailors.bismamall.com: Private staff & management portal
|
*/

$publicDomain = config('domains.public', 'tailors.bismamall.com');
$workroomDomain = config('domains.workroom', 'workroom.tailors.bismamall.com');

// Helper callback registering all workroom routes
$registerWorkroomRoutes = function () {
    // Guest authentication
    Route::middleware('guest')->group(function () {
        Route::get('/login', [WorkroomAuthController::class, 'showLoginForm'])->name('workroom.login');
        Route::post('/login', [WorkroomAuthController::class, 'login'])->name('workroom.login.submit');
    });

    // Protected management routes
    Route::middleware('auth')->group(function () {
        Route::post('/logout', [WorkroomAuthController::class, 'logout'])->name('workroom.logout');

        // Dashboard
        Route::get('/', [WorkroomDashboardController::class, 'index'])->name('workroom.home');

        // Orders & Slips
        Route::get('/orders', [WorkroomOrderController::class, 'index'])->name('workroom.orders.index');
        Route::get('/orders/{id}', [WorkroomOrderController::class, 'show'])->name('workroom.orders.show');
        Route::patch('/orders/{id}/status', [WorkroomOrderController::class, 'updateStatus'])->name('workroom.orders.status');
        Route::post('/orders/{id}/payment', [WorkroomOrderController::class, 'recordPayment'])->name('workroom.orders.payment');
        Route::post('/orders/{id}/deliver', [WorkroomOrderController::class, 'deliver'])->name('workroom.orders.deliver');
        Route::get('/orders/{id}/print', [WorkroomOrderController::class, 'printSlip'])->name('workroom.orders.print');

        // Customers
        Route::get('/customers', [WorkroomCustomerController::class, 'index'])->name('workroom.customers.index');
        Route::get('/customers/{id}', [WorkroomCustomerController::class, 'show'])->name('workroom.customers.show');
        Route::put('/customers/{id}', [WorkroomCustomerController::class, 'update'])->name('workroom.customers.update');
        Route::post('/customers/{id}/measurements', [WorkroomCustomerController::class, 'updateMeasurements'])->name('workroom.customers.measurements');

        // Finance Ledger
        Route::get('/payments', [WorkroomFinanceController::class, 'payments'])->name('workroom.finance.payments');

        // System Settings & Audit Logs
        Route::get('/devices', [WorkroomFinanceController::class, 'devices'])->name('workroom.settings.devices');
        Route::get('/enquiries', [WorkroomFinanceController::class, 'enquiries'])->name('workroom.settings.enquiries');
        Route::patch('/enquiries/{id}/status', [WorkroomFinanceController::class, 'updateEnquiryStatus'])->name('workroom.settings.enquiries.status');
        Route::get('/audit-logs', [WorkroomFinanceController::class, 'auditLogs'])->name('workroom.settings.audit_logs');
    });
};

// 1. Production Domain: workroom.tailors.bismamall.com
Route::domain($workroomDomain)->group($registerWorkroomRoutes);

// 2. Production Domain: tailors.bismamall.com (Customer Website)
Route::domain($publicDomain)->group(function () {
    Route::get('/', [PublicWebsiteController::class, 'home'])->name('public.home');
    Route::get('/services', [PublicWebsiteController::class, 'services'])->name('public.services');
    Route::get('/cloth-collection', [PublicWebsiteController::class, 'cloth'])->name('public.cloth');
    Route::get('/contact', [PublicWebsiteController::class, 'contact'])->name('public.contact');
    Route::post('/enquire', [PublicWebsiteController::class, 'storeEnquiry'])->name('public.enquire');
    Route::get('/track', [PublicWebsiteController::class, 'trackOrder'])->name('public.track');
});

// 3. Local & Single-Domain Fallbacks (e.g. tailors.bismamall.com/workroom or localhost:8000)
Route::get('/login', [WorkroomAuthController::class, 'showLoginForm'])->name('login');
Route::post('/login', [WorkroomAuthController::class, 'login'])->name('login.submit');
Route::get('/workroom/login', [WorkroomAuthController::class, 'showLoginForm']);
Route::post('/workroom/login', [WorkroomAuthController::class, 'login']);
Route::prefix('workroom')->group($registerWorkroomRoutes);

Route::get('/', function () {
    $host = request()->getHost();
    if (str_starts_with($host, 'workroom.')) {
        return redirect()->route('workroom.home');
    }
    return app(PublicWebsiteController::class)->home();
})->name('home.fallback');

Route::get('/services', [PublicWebsiteController::class, 'services']);
Route::get('/cloth-collection', [PublicWebsiteController::class, 'cloth']);
Route::get('/contact', [PublicWebsiteController::class, 'contact']);
Route::post('/enquire', [PublicWebsiteController::class, 'storeEnquiry']);
Route::get('/track', [PublicWebsiteController::class, 'trackOrder']);
