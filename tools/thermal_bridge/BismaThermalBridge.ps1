<#
.SYNOPSIS
    Bisma Tailors - Network Thermal Printer Bridge (ESC/POS over TCP 9100)
.DESCRIPTION
    Listens on TCP Port 9100 and forwards raw ESC/POS byte streams to any local USB thermal printer.
    Enables Android / Flutter mobile devices to print directly over Wi-Fi.
#>

param(
    [int]$Port = 9100,
    [string]$PrinterName = ""
)

Write-Host "==========================================================" -ForegroundColor Green
Write-Host "       BISMA TAILORS - THERMAL RECEIPT PRINT BRIDGE       " -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Green

# 1. P/Invoke Definition for Windows Raw Printing (winspool.drv)
$code = @"
using System;
using System.IO;
using System.Runtime.InteropServices;

public class RawPrinterHelper {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Ansi)]
    public class DOCINFOA {
        [MarshalAs(UnmanagedType.LPStr)] public string pDocName;
        [MarshalAs(UnmanagedType.LPStr)] public string pOutputFile;
        [MarshalAs(UnmanagedType.LPStr)] public string pDataType;
    }

    [DllImport("winspool.Drv", EntryPoint = "OpenPrinterA", SetLastError = true, CharSet = CharSet.Ansi, ExactSpelling = true, CallingConvention = CallingConvention.StdCall)]
    public static extern bool OpenPrinter([MarshalAs(UnmanagedType.LPStr)] string szPrinter, out IntPtr hPrinter, IntPtr pd);

    [DllImport("winspool.Drv", EntryPoint = "ClosePrinter", SetLastError = true, ExactSpelling = true, CallingConvention = CallingConvention.StdCall)]
    public static extern bool ClosePrinter(IntPtr hPrinter);

    [DllImport("winspool.Drv", EntryPoint = "StartDocPrinterA", SetLastError = true, CharSet = CharSet.Ansi, ExactSpelling = true, CallingConvention = CallingConvention.StdCall)]
    public static extern bool StartDocPrinter(IntPtr hPrinter, int level, [In, MarshalAs(UnmanagedType.LPStruct)] DOCINFOA di);

    [DllImport("winspool.Drv", EntryPoint = "EndDocPrinter", SetLastError = true, ExactSpelling = true, CallingConvention = CallingConvention.StdCall)]
    public static extern bool EndDocPrinter(IntPtr hPrinter);

    [DllImport("winspool.Drv", EntryPoint = "StartPagePrinter", SetLastError = true, ExactSpelling = true, CallingConvention = CallingConvention.StdCall)]
    public static extern bool StartPagePrinter(IntPtr hPrinter);

    [DllImport("winspool.Drv", EntryPoint = "EndPagePrinter", SetLastError = true, ExactSpelling = true, CallingConvention = CallingConvention.StdCall)]
    public static extern bool EndPagePrinter(IntPtr hPrinter);

    [DllImport("winspool.Drv", EntryPoint = "WritePrinter", SetLastError = true, ExactSpelling = true, CallingConvention = CallingConvention.StdCall)]
    public static extern bool WritePrinter(IntPtr hPrinter, IntPtr pBytes, int dwCount, out int dwWritten);

    public static bool SendBytesToPrinter(string szPrinterName, byte[] bytes) {
        if (bytes == null || bytes.Length == 0) return true;
        IntPtr pUnmanagedBytes = Marshal.AllocCoTaskMem(bytes.Length);
        Marshal.Copy(bytes, 0, pUnmanagedBytes, bytes.Length);
        IntPtr hPrinter = IntPtr.Zero;
        DOCINFOA di = new DOCINFOA();
        di.pDocName = "Bisma Thermal Receipt";
        di.pDataType = "RAW";
        bool success = false;
        if (OpenPrinter(szPrinterName, out hPrinter, IntPtr.Zero)) {
            if (StartDocPrinter(hPrinter, 1, di)) {
                if (StartPagePrinter(hPrinter)) {
                    int dwWritten = 0;
                    success = WritePrinter(hPrinter, pUnmanagedBytes, bytes.Length, out dwWritten);
                    EndPagePrinter(hPrinter);
                }
                EndDocPrinter(hPrinter);
            }
            ClosePrinter(hPrinter);
        }
        Marshal.FreeCoTaskMem(pUnmanagedBytes);
        return success;
    }
}
"@

if (-not ([System.Management.Automation.PSTypeName]'RawPrinterHelper').Type) {
    Add-Type -TypeDefinition $code
}

# 2. Find Printers
$installedPrinters = Get-Printer | Where-Object { $_.Type -ne 'Virtual' }
if (-not $installedPrinters) {
    $installedPrinters = Get-Printer
}

if ([string]::IsNullOrWhiteSpace($PrinterName)) {
    # Try auto-detecting thermal POS printer
    $thermalPrinter = $installedPrinters | Where-Object {
        $_.Name -match 'POS|Thermal|Receipt|80|58|XP|RP|Epson|Rongta|Zijiang'
    } | Select-Object -First 1

    if ($thermalPrinter) {
        $PrinterName = $thermalPrinter.Name
        Write-Host "Auto-detected Thermal Printer: '$PrinterName'" -ForegroundColor Cyan
    } else {
        Write-Host "`nAvailable Printers:" -ForegroundColor Yellow
        for ($i = 0; $i -lt $installedPrinters.Count; $i++) {
            Write-Host " [$($i + 1)] $($installedPrinters[$i].Name)"
        }
        $selection = Read-Host "Select printer number (default 1)"
        if ([string]::IsNullOrWhiteSpace($selection)) { $selection = "1" }
        $idx = [int]$selection - 1
        if ($idx -ge 0 -and $idx -lt $installedPrinters.Count) {
            $PrinterName = $installedPrinters[$idx].Name
        } else {
            $PrinterName = $installedPrinters[0].Name
        }
    }
}

Write-Host "Target USB Printer : $PrinterName" -ForegroundColor Green
Write-Host "Listening Port     : TCP $Port" -ForegroundColor Green
Write-Host "Bridge Status      : ACTIVE & READY FOR PRINT JOBS" -ForegroundColor Yellow
Write-Host "Press Ctrl+C to stop.`n" -ForegroundColor Gray

# 3. Start TCP Listener
$endpoint = [System.Net.IPEndPoint]::new([System.Net.IPAddress]::Any, $Port)
$listener = [System.Net.Sockets.TcpListener]::new($endpoint)

try {
    $listener.Start()
} catch {
    Write-Host "ERROR: Could not bind to port $Port. It might be in use or require admin rights." -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}

while ($true) {
    try {
        $client = $listener.AcceptTcpClient()
        $remoteEndpoint = $client.Client.RemoteEndPoint.ToString()
        $timeStr = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
        Write-Host "[$timeStr] Incoming connection from $remoteEndpoint" -ForegroundColor DarkCyan

        $stream = $client.GetStream()
        $stream.ReadTimeout = 4000
        $ms = [System.IO.MemoryStream]::new()
        $buffer = New-Object byte[] 4096

        $reading = $true
        while ($reading) {
            try {
                $bytesRead = $stream.Read($buffer, 0, $buffer.Length)
                if ($bytesRead -gt 0) {
                    $ms.Write($buffer, 0, $bytesRead)
                } else {
                    $reading = $false
                }
            } catch [System.IO.IOException] {
                # Timeout reached or socket closed by client
                $reading = $false
            }
        }

        $allBytes = $ms.ToArray()
        if ($allBytes.Length -gt 0) {
            Write-Host "[$timeStr] Received $($allBytes.Length) bytes of ESC/POS receipt data. Sending to '$PrinterName'..." -ForegroundColor Gray
            $ok = [RawPrinterHelper]::SendBytesToPrinter($PrinterName, $allBytes)
            if ($ok) {
                Write-Host "[$timeStr] [SUCCESS] Printed $($allBytes.Length) bytes to '$PrinterName'!" -ForegroundColor Green
            } else {
                Write-Host "[$timeStr] [ERROR] Windows Spooler failed to write to '$PrinterName'." -ForegroundColor Red
            }
        } else {
            Write-Host "[$timeStr] [NOTICE] Connection closed without data." -ForegroundColor DarkGray
        }

        $client.Close()
    } catch {
        Write-Host "[$((Get-Date).ToString('HH:mm:ss'))] Error handling client: $($_.Exception.Message)" -ForegroundColor Red
    }
}

