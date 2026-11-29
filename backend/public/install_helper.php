<?php
/**
 * Bisma Tailors — Hostinger 1-Click Database & App Initializer
 *
 * Usage: Visit https://tailors.bismamall.com/install_helper.php?token=bisma2026
 * Note: Delete or rename this file after completing setup.
 */

ini_set('display_errors', 1);
ini_set('display_startup_errors', 1);
error_reporting(E_ALL);

$requiredToken = 'bisma2026';

if (!isset($_GET['token']) || $_GET['token'] !== $requiredToken) {
    http_response_code(403);
    die('<h3 style="color:red;font-family:sans-serif;">403 Forbidden: Invalid setup token. Provide ?token=' . $requiredToken . '</h3>');
}

$rootDir = realpath(__DIR__ . '/..');
$testFile = $rootDir . '/vendor/symfony/deprecation-contracts/function.php';

// Self-healing: if vendor files are incomplete, diagnose and auto-extract zip if present
if (!file_exists($testFile)) {
    echo '<!DOCTYPE html><html><body style="background:#0c0a09;color:#e7e5e4;font-family:monospace;padding:30px;line-height:1.6;">';
    echo '<div style="background:#1c1917;border:1px solid #292524;border-radius:12px;padding:24px;max-width:850px;margin:0 auto;">';
    echo '<h2 style="color:#f59e0b;margin-top:0;">✦ Bisma Tailors — File Diagnostic & Auto-Extractor</h2>';
    echo '<p style="color:#fca5a5;">Notice: <code>vendor/symfony/deprecation-contracts/function.php</code> was not found on disk.</p>';

    $zipPath = $rootDir . '/bisma_tailors_hostinger_release.zip';
    if (file_exists($zipPath)) {
        echo '<p style="color:#38bdf8;">Found uploaded archive: <code>bisma_tailors_hostinger_release.zip</code> (' . round(filesize($zipPath) / 1048576, 2) . ' MB)</p>';
        echo '<p>Extracting archive natively via PHP ZipArchive to ensure full Linux directory tree...</p>';

        $zip = new ZipArchive();
        if ($zip->open($zipPath) === true) {
            $zip->extractTo($rootDir);
            $zip->close();
            echo '<p style="color:#4ade80;font-weight:bold;font-size:16px;">✓ Successfully extracted all files and directories!</p>';
            echo '<p style="margin-top:20px;"><a href="?token=bisma2026" style="display:inline-block;background:#f59e0b;color:#000;padding:10px 20px;border-radius:8px;font-weight:bold;text-decoration:none;">&gt;&gt; Click Here to Run Database Setup &lt;&lt;</a></p>';
            echo '</div></body></html>';
            exit;
        } else {
            echo '<p style="color:#ef4444;">Failed to open zip archive with ZipArchive.</p>';
        }
    }

    echo '<h3 style="color:#fbbf24;margin-top:20px;">Current Files in Root (' . htmlspecialchars($rootDir) . '):</h3>';
    echo '<pre style="background:#0c0a09;padding:12px;border-radius:8px;border:1px solid #292524;color:#a8a29e;max-height:250px;overflow:auto;">';
    print_r(scandir($rootDir));
    echo '</pre>';

    if (is_dir($rootDir . '/vendor')) {
        echo '<h3 style="color:#fbbf24;">Current Files in vendor/:</h3>';
        echo '<pre style="background:#0c0a09;padding:12px;border-radius:8px;border:1px solid #292524;color:#a8a29e;max-height:250px;overflow:auto;">';
        print_r(scandir($rootDir . '/vendor'));
        echo '</pre>';
    } else {
        echo '<p style="color:#ef4444;font-weight:bold;">Warning: <code>vendor</code> directory does not exist!</p>';
    }

    echo '</div></body></html>';
    exit;
}

// Bootstrap Laravel
define('LARAVEL_START', microtime(true));

require __DIR__ . '/../vendor/autoload.php';
$app = require_once __DIR__ . '/../bootstrap/app.php';

$kernel = $app->make(Illuminate\Contracts\Console\Kernel::class);
$kernel->bootstrap();

echo '<!DOCTYPE html><html><head><title>Bisma Tailors — Hostinger Initializer</title>';
echo '<style>body{background:#0c0a09;color:#e7e5e4;font-family:monospace;padding:30px;line-height:1.6;}';
echo '.box{background:#1c1917;border:1px solid #292524;border-radius:12px;padding:24px;max-width:800px;margin:0 auto;}';
echo '.success{color:#4ade80;font-weight:bold;} .info{color:#38bdf8;} .cmd{color:#f59e0b;}</style></head><body>';
echo '<div class="box">';
echo '<h2 style="color:#f59e0b;margin-top:0;">✦ Bisma Tailors — Hostinger Setup Initializer</h2>';

function runArtisan($command, $label) {
    echo "<p class='cmd'>&gt; Running: {$label} (<code>{$command}</code>)...</p>";
    try {
        $output = '';
        \Illuminate\Support\Facades\Artisan::call($command);
        $output = \Illuminate\Support\Facades\Artisan::output();
        echo "<pre style='background:#0c0a09;padding:12px;border-radius:8px;border:1px solid #292524;color:#a8a29e;'>";
        echo htmlspecialchars($output ?: 'Done (No output returned).');
        echo "</pre>";
        echo "<p class='success'>✓ {$label} completed successfully.</p>";
    } catch (\Throwable $e) {
        echo "<pre style='background:#450a0a;padding:12px;border-radius:8px;color:#fca5a5;'>";
        echo "ERROR: " . htmlspecialchars($e->getMessage());
        echo "</pre>";
    }
}

// 0. Auto-sync logo image if uploaded to public_html/images/
$parentLogo = $rootDir . '/images/logo.png';
$publicImagesDir = __DIR__ . '/images';
$publicLogo = $publicImagesDir . '/logo.png';

if (file_exists($parentLogo)) {
    if (!is_dir($publicImagesDir)) {
        @mkdir($publicImagesDir, 0755, true);
    }
    if (@copy($parentLogo, $publicLogo)) {
        echo "<p class='success'>✓ Auto-detected & copied logo.png from public_html/images/ to public_html/public/images/logo.png</p>";
    }
}

// 1. Run Migrations
runArtisan('migrate --force', 'Database Migrations');

// 2. Storage Link
runArtisan('storage:link', 'Storage Public Symlink');

// 2.5 Wipe Test Data if requested via ?action=clear_data
if (isset($_GET['action']) && $_GET['action'] === 'clear_data') {
    echo "<p class='cmd'>&gt; Executing Complete Test Data Wipe...</p>";
    try {
        \Illuminate\Support\Facades\DB::statement('SET FOREIGN_KEY_CHECKS=0;');
        \Illuminate\Support\Facades\DB::table('fabric_photos')->truncate();
        \Illuminate\Support\Facades\DB::table('order_measurements')->truncate();
        \Illuminate\Support\Facades\DB::table('order_items')->truncate();
        \Illuminate\Support\Facades\DB::table('order_status_history')->truncate();
        \Illuminate\Support\Facades\DB::table('payments')->truncate();
        \Illuminate\Support\Facades\DB::table('deliveries')->truncate();
        \Illuminate\Support\Facades\DB::table('orders')->truncate();
        \Illuminate\Support\Facades\DB::table('customer_measurements')->truncate();
        \Illuminate\Support\Facades\DB::table('customers')->truncate();
        \Illuminate\Support\Facades\DB::table('enquiries')->truncate();
        \Illuminate\Support\Facades\DB::statement('SET FOREIGN_KEY_CHECKS=1;');

        echo "<div style='background:#14532d;border:1px solid #22c55e;color:#bbf7d0;padding:14px;border-radius:8px;margin:12px 0;'>";
        echo "<strong>✓ SUCCESS: All test customers, orders, measurements, items, and payments have been permanently wiped!</strong><br>";
        echo "<span style='font-size:12px;'>Auto-increment IDs have been reset to 1. The next customer and order created will start fresh from #1. Staff logins and roles were preserved.</span>";
        echo "</div>";
    } catch (\Throwable $e) {
        echo "<p style='color:#ef4444;'>Failed to wipe test data: " . htmlspecialchars($e->getMessage()) . "</p>";
    }
}

// 2.6 Instant Trigger for 9:00 AM Notifications & Multi-Device Test
if (isset($_GET['action']) && $_GET['action'] === 'test_notifications') {
    echo "<p class='cmd'>&gt; Calculating and Broadcasting 9:00 AM Daily Briefing & Overdue Alerts...</p>";
    try {
        $created = \App\Http\Controllers\Api\NotificationController::generate9amDailyBriefing();
        echo "<div style='background:#14532d;border:1px solid #22c55e;color:#bbf7d0;padding:14px;border-radius:8px;margin:12px 0;'>";
        echo "<strong>✓ SUCCESS: Dispatched " . count($created) . " notification(s) to all logged-in phones!</strong><br>";
        foreach ($created as $notif) {
            echo "<span style='font-size:13px;'>• [{$notif->type}] {$notif->title} — {$notif->body}</span><br>";
        }
        echo "</div>";
    } catch (\Throwable $e) {
        echo "<p style='color:#ef4444;'>Failed: " . htmlspecialchars($e->getMessage()) . "</p>";
    }
}

if (isset($_GET['action']) && $_GET['action'] === 'test_booking') {
    echo "<p class='cmd'>&gt; Broadcasting simulated new booking alert...</p>";
    try {
        $notif = \App\Models\AppNotification::create([
            'type' => 'order_booked',
            'title' => '🧵 New Order Booked: Slip #TEST-99',
            'body' => 'Muhammad Imran • 2 Suit(s) • Due: Tomorrow (Live Test Alert)',
            'payload' => [
                'slip_number' => 'TEST-99',
                'customer_name' => 'Muhammad Imran',
                'suit_quantity' => 2,
                'delivery_date' => date('d-M-Y', strtotime('+1 day')),
                'is_urgent' => false,
            ],
            'device_identifier' => 'test_trigger',
        ]);
        echo "<div style='background:#14532d;border:1px solid #22c55e;color:#bbf7d0;padding:14px;border-radius:8px;margin:12px 0;'>";
        echo "<strong>✓ SUCCESS: Simulated booking alert sent! Check your phone's notification bar.</strong>";
        echo "</div>";
    } catch (\Throwable $e) {
        echo "<p style='color:#ef4444;'>Failed: " . htmlspecialchars($e->getMessage()) . "</p>";
    }
}

// 3. Cache Optimizations & Recaching
runArtisan('route:clear', 'Clear Old Route Cache');
runArtisan('config:clear', 'Clear Old Config Cache');
runArtisan('view:clear', 'Clear Old View Cache');
runArtisan('config:cache', 'Configuration Cache');
runArtisan('route:cache', 'Route Cache');
runArtisan('view:cache', 'Blade View Cache');

echo '<hr style="border:0;border-top:1px solid #292524;margin:24px 0;">';
echo '<h3 style="color:#f59e0b;margin-bottom:8px;">✦ Instant Notification Testing Shortcuts:</h3>';
echo '<p style="margin:6px 0;"><a style="display:inline-block;background:#0284c7;color:#fff;padding:8px 16px;border-radius:6px;font-weight:bold;text-decoration:none;" href="?token=bisma2026&action=test_notifications">&gt;&gt; Test 9:00 AM Today Deliveries & Overdue Alerts &lt;&lt;</a></p>';
echo '<p style="margin:6px 0;"><a style="display:inline-block;background:#16a34a;color:#fff;padding:8px 16px;border-radius:6px;font-weight:bold;text-decoration:none;" href="?token=bisma2026&action=test_booking">&gt;&gt; Test Real-Time Suit Booking Alert on Phones &lt;&lt;</a></p>';

echo '<hr style="border:0;border-top:1px solid #292524;margin:24px 0;">';
echo '<p class="info" style="font-size:14px;"><strong>All steps completed!</strong> You can now visit:</p>';
echo '<ul>';
echo '<li><a style="color:#fbbf24;" href="/" target="_blank">Public Website &rarr;</a></li>';
echo '<li><a style="color:#fbbf24;" href="/workroom" target="_blank">Workroom Management Portal &rarr;</a></li>';
echo '<li><a style="color:#fbbf24;" href="/api/v1/health" target="_blank">API Status Check &rarr;</a></li>';
echo '</ul>';
echo '<p style="color:#ef4444;font-size:12px;"><strong>Security notice:</strong> For security, please delete this <code>install_helper.php</code> file from <code>public/</code> now that setup is complete.</p>';
echo '</div></body></html>';
