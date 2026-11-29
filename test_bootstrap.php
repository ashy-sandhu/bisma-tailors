<?php
define('LARAVEL_START', microtime(true));

require __DIR__ . '/backend/vendor/autoload.php';
$app = require_once __DIR__ . '/backend/bootstrap/app.php';

echo "App class: " . get_class($app) . PHP_EOL;

try {
    $kernel = $app->make(Illuminate\Contracts\Console\Kernel::class);
    $kernel->bootstrap();
    
    Illuminate\Support\Facades\Artisan::call('migrate:status');
    echo "Artisan output: " . Illuminate\Support\Facades\Artisan::output() . PHP_EOL;
} catch (Throwable $e) {
    echo "ERROR: " . $e->getMessage() . PHP_EOL;
    echo "TRACE: " . $e->getTraceAsString() . PHP_EOL;
}

