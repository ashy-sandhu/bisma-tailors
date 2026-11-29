$targetIp = "192.168.100.34"

Write-Host "--- 1. Testing TCP Port 445 (SMB) ---"
$tcp445 = New-Object System.Net.Sockets.TcpClient
try {
    $async445 = $tcp445.BeginConnect($targetIp, 445, $null, $null)
    $ok445 = $async445.AsyncWaitHandle.WaitOne(2000, $false)
    if ($ok445 -and $tcp445.Connected) {
        Write-Host "TCP 445 (SMB) is REACHABLE." -ForegroundColor Green
    } else {
        Write-Host "TCP 445 (SMB) is UNREACHABLE / TIMEOUT." -ForegroundColor Red
    }
} catch {
    Write-Host "TCP 445 Error: $_" -ForegroundColor Red
} finally {
    $tcp445.Close()
}

Write-Host "--- 2. Testing TCP Port 9100 (Print Bridge) ---"
$tcp9100 = New-Object System.Net.Sockets.TcpClient
try {
    $async9100 = $tcp9100.BeginConnect($targetIp, 9100, $null, $null)
    $ok9100 = $async9100.AsyncWaitHandle.WaitOne(2000, $false)
    if ($ok9100 -and $tcp9100.Connected) {
        Write-Host "TCP 9100 (Print Bridge) is OPEN AND LISTENING!" -ForegroundColor Green
    } else {
        Write-Host "TCP 9100 (Print Bridge) is NOT OPEN / NOT LISTENING." -ForegroundColor Yellow
    }
} catch {
    Write-Host "TCP 9100 Error: $_" -ForegroundColor Red
} finally {
    $tcp9100.Close()
}

Write-Host "--- 3. Checking SMB Share and Files ---"
try {
    $dPath = "\\$targetIp\D\BismaPrintBridge.exe"
    if (Test-Path $dPath) {
        $item = Get-Item $dPath
        Write-Host "Found file on D: $($item.FullName) (Size: $($item.Length) bytes, LastWrite: $($item.LastWriteTime))" -ForegroundColor Green
    } else {
        Write-Host "File not found at $dPath" -ForegroundColor Yellow
    }

    $startupPath = "\\$targetIp\Users\Bisma Cloth\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup\BismaPrintBridge.exe"
    if (Test-Path $startupPath) {
        $sItem = Get-Item $startupPath
        Write-Host "Found file in Startup: $($sItem.FullName) (Size: $($sItem.Length) bytes, LastWrite: $($sItem.LastWriteTime))" -ForegroundColor Green
    } else {
        Write-Host "File not found at $startupPath" -ForegroundColor Yellow
    }
} catch {
    Write-Host "SMB Access Error: $_" -ForegroundColor Red
}

Write-Host "--- 4. Checking Remote Printer Status via WMI/CIM ---"
try {
    $printers = Get-CimInstance -ClassName Win32_Printer -ComputerName $targetIp -ErrorAction SilentlyContinue
    if ($printers) {
        foreach ($p in $printers) {
            Write-Host "Printer: $($p.Name) | Status: $($p.PrinterStatus) | Default: $($p.Default) | WorkOffline: $($p.WorkOffline)"
        }
    } else {
        Write-Host "Could not query WMI directly (may need credentials or firewall allows only SMB)."
    }
} catch {
    Write-Host "WMI Error: $_"
}

