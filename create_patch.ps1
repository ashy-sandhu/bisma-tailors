$ProgressPreference = 'SilentlyContinue'
$distDir = "backend\dist"
if (!(Test-Path $distDir)) { New-Item -ItemType Directory -Path $distDir | Out-Null }
$zipPath = Join-Path $distDir "bisma_tailors_patch_update.zip"
if (Test-Path $zipPath) { Remove-Item -Force $zipPath }

$tempDir = Join-Path $distDir "patch_temp"
if (Test-Path $tempDir) { Remove-Item -Recurse -Force $tempDir }
New-Item -ItemType Directory -Path $tempDir | Out-Null

$files = @(
    "app\Models\Order.php",
    "app\Models\OrderExtra.php",
    "app\Models\FabricPhoto.php",
    "app\Models\AppNotification.php",
    "app\Models\OrderMeasurement.php",
    "app\Models\CustomerMeasurement.php",
    "app\Http\Controllers\Api\OrderController.php",
    "app\Http\Controllers\Api\SyncController.php",
    "app\Http\Controllers\Api\CustomerController.php",
    "app\Http\Controllers\Api\DashboardController.php",
    "app\Http\Controllers\Api\NotificationController.php",
    "app\Http\Controllers\Web\WorkroomCustomerController.php",
    "app\Console\Commands\SendDaily9amNotificationsCommand.php",
    "database\migrations\2026_11_16_000008_add_cuff_width_and_stitch_type_to_measurements.php",
    "database\migrations\2026_11_17_000009_add_is_urgent_to_orders_table.php",
    "database\migrations\2026_11_17_000010_add_cuff_length_and_fields_to_measurements.php",
    "database\migrations\2026_11_17_000011_add_order_source_to_orders_table.php",
    "database\migrations\2026_11_17_000012_add_extra_amount_and_order_extras.php",
    "database\migrations\2026_11_18_000013_create_app_notifications_table.php",
    "public\install_helper.php",
    "resources\views\public\layouts\app.blade.php",
    "resources\views\public\track.blade.php",
    "resources\views\public\contact.blade.php",
    "resources\views\public\home.blade.php",
    "resources\views\public\services.blade.php",
    "resources\views\workroom\layouts\app.blade.php",
    "resources\views\workroom\orders\show.blade.php",
    "resources\views\workroom\orders\print_slip.blade.php",
    "resources\views\workroom\customers\show.blade.php",
    "routes\web.php",
    "routes\api.php",
    "routes\console.php"
)

foreach ($f in $files) {
    $src = Join-Path "backend" $f
    $dest = Join-Path $tempDir $f
    $parent = Split-Path $dest -Parent
    if (!(Test-Path $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
    Copy-Item $src $dest -Force
}

Compress-Archive -Path "$tempDir\*" -DestinationPath $zipPath -Force
Remove-Item -Recurse -Force $tempDir
Get-Item $zipPath | Select-Object FullName, Length
