$bytes = [System.Collections.Generic.List[byte]]::new()
$text = "`r`n`r`n================================`r`nBISMA TAILORS - TEST SLIP`r`nDate: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')`r`nPrinter: POS-80C Check`r`n================================`r`n`r`n`r`n`r`n"
$bytes.AddRange([System.Text.Encoding]::ASCII.GetBytes($text))
$bytes.AddRange([byte[]](0x1d, 0x56, 0x00))

[System.IO.File]::WriteAllBytes("test_receipt.bin", $bytes.ToArray())

Write-Host "Dispatching raw print job via SMB..."
cmd.exe /c 'copy /b test_receipt.bin "\\192.168.100.34\Cloth-Printer 80C"'
