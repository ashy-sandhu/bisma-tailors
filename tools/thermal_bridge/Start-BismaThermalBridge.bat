@echo off
title Bisma Tailors - Thermal Printer Bridge (Port 9100)
color 0A

echo ==========================================================
echo        BISMA TAILORS - THERMAL RECEIPT BRIDGE LAUNCHER
echo ==========================================================
echo.
echo Opening Windows Firewall port 9100 (if not already opened)...
netsh advfirewall firewall add rule name="Bisma Thermal Print Port 9100" dir=in action=allow protocol=TCP localport=9100 >nul 2>&1

echo.
echo Starting TCP Bridge on Port 9100...
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0BismaThermalBridge.ps1"

pause

