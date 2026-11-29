$targetIp = "192.168.100.34"
$srcExe = "BismaPrintBridge.exe"
$srcBat = "START_PRINT_BRIDGE.bat"

Write-Host "Deploying to BISMACLOTH-PC ($targetIp)..."

# 1. Copy to D:\
$destD = "\\$targetIp\D"
Copy-Item $srcExe (Join-Path $destD "BismaPrintBridge.exe") -Force
Copy-Item $srcBat (Join-Path $destD "START_PRINT_BRIDGE.bat") -Force
Write-Host "  [OK] Copied to D:\" -ForegroundColor Green

# 2. Copy to Startup
$startupDir = "\\$targetIp\Users\Bisma Cloth\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup"
Copy-Item $srcExe (Join-Path $startupDir "BismaPrintBridge.exe") -Force
Write-Host "  [OK] Copied to Startup" -ForegroundColor Green

# 3. Copy to Desktop for 1-click launch
$desktopDir = "\\$targetIp\Users\Bisma Cloth\Desktop"
Copy-Item $srcBat (Join-Path $desktopDir "START_PRINT_BRIDGE.bat") -Force
Write-Host "  [OK] Copied START_PRINT_BRIDGE.bat to Desktop" -ForegroundColor Green

# 4. Unblock all deployed files
Unblock-File (Join-Path $destD "BismaPrintBridge.exe")
Unblock-File (Join-Path $destD "START_PRINT_BRIDGE.bat")
Unblock-File (Join-Path $startupDir "BismaPrintBridge.exe")
Unblock-File (Join-Path $desktopDir "START_PRINT_BRIDGE.bat")
Write-Host "  [OK] Unblocked all files" -ForegroundColor Green

Write-Host "`nAll deployment items placed successfully!" -ForegroundColor Cyan

