@echo off
title Bisma Tailors - Thermal Printer Bridge
color 0A

echo ======================================================
echo    BISMA TAILORS - THERMAL RECEIPT PRINT BRIDGE
echo ======================================================
echo.

cd /d "D:\"

echo [1/3] Adding Windows Firewall Rule for Port 9100...
netsh advfirewall firewall delete rule name="Bisma Tailors Print Bridge 9100" >nul 2>&1
netsh advfirewall firewall add rule name="Bisma Tailors Print Bridge 9100" dir=in action=allow protocol=TCP localport=9100 profile=any >nul 2>&1
if %errorlevel% equ 0 (
    echo       [OK] Port 9100 allowed through Windows Firewall.
) else (
    echo       [NOTE] Running as standard user. If prompted, please click 'Allow Access'.
)

echo [2/3] Checking bridge executable...
if not exist "D:\BismaPrintBridge.exe" (
    echo       [ERROR] D:\BismaPrintBridge.exe not found!
    pause
    exit /b
)

echo [3/3] Starting Print Bridge in Background...
taskkill /f /im BismaPrintBridge.exe >nul 2>&1
start "" "D:\BismaPrintBridge.exe"

timeout /t 2 /nobreak >nul

echo.
echo ======================================================
echo   SUCCESS: Print Bridge is RUNNING on Port 9100!
echo   Mobile phones on shop Wi-Fi can now print directly.
echo ======================================================
echo.
echo Log file is being written to: D:\BismaPrintBridge.log
echo You can close this window now.
echo.
pause

