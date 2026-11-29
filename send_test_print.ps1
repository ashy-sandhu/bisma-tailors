$printerPath = "\\192.168.100.34\Cloth-Printer 80C"
$testFile = "test_receipt.bin"

# Build ESC/POS Byte Array
$bytes = [System.Collections.Generic.List[byte]]::new()

# Initialize printer (ESC @)
$bytes.AddRange([byte[]]@(0x1B, 0x40))

# Center Align (ESC a 1)
$bytes.AddRange([byte[]]@(0x1B, 0x61, 0x01))

# Double Height & Double Width (GS ! 0x11)
$bytes.AddRange([byte[]]@(0x1D, 0x21, 0x11))
$bytes.AddRange([System.Text.Encoding]::ASCII.GetBytes("BISMA TAILORS`n"))

# Normal font (GS ! 0x00)
$bytes.AddRange([byte[]]@(0x1D, 0x21, 0x00))
$bytes.AddRange([System.Text.Encoding]::ASCII.GetBytes("Bisma Shopping Mall Ecosystem`n"))
$bytes.AddRange([System.Text.Encoding]::ASCII.GetBytes("Phone: 0300-4828629 / 0306-4571000`n"))
$bytes.AddRange([System.Text.Encoding]::ASCII.GetBytes("================================`n`n"))

# Left Align (ESC a 0)
$bytes.AddRange([byte[]]@(0x1B, 0x61, 0x00))
$bytes.AddRange([System.Text.Encoding]::ASCII.GetBytes("TEST PRINT SUCCESSFUL!`n"))
$bytes.AddRange([System.Text.Encoding]::ASCII.GetBytes("Target: BISMACLOTH-PC`n"))
$bytes.AddRange([System.Text.Encoding]::ASCII.GetBytes("Printer: Cloth-Printer 80C`n"))
$bytes.AddRange([System.Text.Encoding]::ASCII.GetBytes("IP: 192.168.100.34`n"))
$timeStr = (Get-Date).ToString("dd-MMM-yyyy hh:mm tt")
$bytes.AddRange([System.Text.Encoding]::ASCII.GetBytes("Date: $timeStr`n"))
$bytes.AddRange([System.Text.Encoding]::ASCII.GetBytes("--------------------------------`n"))

# Center Align
$bytes.AddRange([byte[]]@(0x1B, 0x61, 0x01))
$bytes.AddRange([System.Text.Encoding]::ASCII.GetBytes("Thermal Connection Verified!`n"))
$bytes.AddRange([System.Text.Encoding]::ASCII.GetBytes("Ready to print order slips.`n`n`n`n`n"))

# Paper Cut (GS V 66 0 - Partial cut with feed)
$bytes.AddRange([byte[]]@(0x1D, 0x56, 0x42, 0x00))

[System.IO.File]::WriteAllBytes($testFile, $bytes.ToArray())

Write-Host "Sending test raw job to $printerPath..." -ForegroundColor Cyan

try {
    # Attempt 1: Copy-Item / cmd copy
    cmd.exe /c "copy /b $testFile `"$printerPath`"" 2>&1
    Write-Host "`nJob dispatched via copy!" -ForegroundColor Green
} catch {
    Write-Host "Copy method error: $_" -ForegroundColor Yellow
}

try {
    # Attempt 2: Direct FileStream write
    $fs = [System.IO.File]::OpenWrite($printerPath)
    $rawBytes = $bytes.ToArray()
    $fs.Write($rawBytes, 0, $rawBytes.Length)
    $fs.Flush()
    $fs.Close()
    Write-Host "Job dispatched via direct FileStream!" -ForegroundColor Green
} catch {
    Write-Host "FileStream method error: $_" -ForegroundColor Yellow
}

