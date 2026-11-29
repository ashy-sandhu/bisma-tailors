using System;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Threading;
using System.Drawing.Printing;

static class BismaPrintBridge
{
    private static Mutex singleInstanceMutex;
    private static readonly string LogPath = @"D:\BismaPrintBridge.log";

    public static void Log(string message)
    {
        try
        {
            string line = string.Format("[{0:yyyy-MM-dd HH:mm:ss}] {1}\r\n", DateTime.Now, message);
            File.AppendAllText(LogPath, line);
        }
        catch {}
    }

    [DllImport("winspool.drv", CharSet = CharSet.Auto, SetLastError = true)]
    public static extern bool OpenPrinter(string pPrinterName, out IntPtr phPrinter, IntPtr pDefault);

    [DllImport("winspool.drv", SetLastError = true)]
    public static extern bool ClosePrinter(IntPtr hPrinter);

    [DllImport("winspool.drv", SetLastError = true)]
    public static extern bool StartDocPrinter(IntPtr hPrinter, int Level, [In] DOCINFOA di);

    [DllImport("winspool.drv", SetLastError = true)]
    public static extern bool EndDocPrinter(IntPtr hPrinter);

    [DllImport("winspool.drv", SetLastError = true)]
    public static extern bool StartPagePrinter(IntPtr hPrinter);

    [DllImport("winspool.drv", SetLastError = true)]
    public static extern bool EndPagePrinter(IntPtr hPrinter);

    [DllImport("winspool.drv", SetLastError = true)]
    public static extern bool WritePrinter(IntPtr hPrinter, IntPtr pBytes, int dwCount, out int dwWritten);

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Ansi)]
    public class DOCINFOA
    {
        [MarshalAs(UnmanagedType.LPStr)] public string pDocName;
        [MarshalAs(UnmanagedType.LPStr)] public string pOutputFile;
        [MarshalAs(UnmanagedType.LPStr)] public string pDataType;
    }

    private static string FindTargetPrinter()
    {
        string[] preferred = new string[] { "POSPrinter POS-80C", "Cloth-Printer 80C", "POS-80C", "POS-80", "POSPrinter" };
        foreach (string name in preferred)
        {
            IntPtr h;
            if (OpenPrinter(name, out h, IntPtr.Zero))
            {
                ClosePrinter(h);
                return name;
            }
        }

        try
        {
            foreach (string p in PrinterSettings.InstalledPrinters)
            {
                string upper = p.ToUpperInvariant();
                if (upper.Contains("POS") || upper.Contains("80") || upper.Contains("THERMAL") || upper.Contains("CLOTH"))
                {
                    IntPtr h;
                    if (OpenPrinter(p, out h, IntPtr.Zero))
                    {
                        ClosePrinter(h);
                        return p;
                    }
                }
            }

            PrinterSettings s = new PrinterSettings();
            if (s.IsValid) return s.PrinterName;
        }
        catch (Exception ex)
        {
            Log("Error enumerating installed printers: " + ex.Message);
        }

        return "POSPrinter POS-80C";
    }

    public static bool SendBytesToPrinter(string szPrinterName, byte[] bytes)
    {
        IntPtr pUnmanagedBytes = Marshal.AllocCoTaskMem(bytes.Length);
        Marshal.Copy(bytes, 0, pUnmanagedBytes, bytes.Length);

        IntPtr hPrinter;
        if (!OpenPrinter(szPrinterName, out hPrinter, IntPtr.Zero))
        {
            string resolved = FindTargetPrinter();
            Log("Could not open '" + szPrinterName + "', attempting resolved printer '" + resolved + "'...");
            if (!OpenPrinter(resolved, out hPrinter, IntPtr.Zero))
            {
                int err = Marshal.GetLastWin32Error();
                Log("ERROR: OpenPrinter failed for '" + resolved + "'. Win32Error=" + err);
                Marshal.FreeCoTaskMem(pUnmanagedBytes);
                return false;
            }
            szPrinterName = resolved;
        }

        DOCINFOA di = new DOCINFOA { pDocName = "Bisma Tailors Mobile Receipt", pDataType = "RAW" };
        bool success = false;

        if (StartDocPrinter(hPrinter, 1, di))
        {
            if (StartPagePrinter(hPrinter))
            {
                int dwWritten = 0;
                success = WritePrinter(hPrinter, pUnmanagedBytes, bytes.Length, out dwWritten);
                Log("WritePrinter: " + dwWritten + " of " + bytes.Length + " bytes written. Success=" + success);
                EndPagePrinter(hPrinter);
            }
            else
            {
                Log("ERROR: StartPagePrinter failed. Win32Error=" + Marshal.GetLastWin32Error());
            }
            EndDocPrinter(hPrinter);
        }
        else
        {
            Log("ERROR: StartDocPrinter failed. Win32Error=" + Marshal.GetLastWin32Error());
        }

        ClosePrinter(hPrinter);
        Marshal.FreeCoTaskMem(pUnmanagedBytes);
        return success;
    }

    [STAThread]
    static void Main(string[] args)
    {
        Log("=== BismaPrintBridge Starting ===");

        bool createdNew;
        singleInstanceMutex = new Mutex(true, "BismaTailorsPosTcpBridgeMutex", out createdNew);
        if (!createdNew)
        {
            Log("Another instance of BismaPrintBridge is already running. Exiting redundant instance.");
            return;
        }

        int port = 9100;
        if (args.Length > 0) int.TryParse(args[0], out port);

        string targetPrinter = FindTargetPrinter();
        Log("Target printer resolved to: '" + targetPrinter + "'");

        TcpListener listener = new TcpListener(IPAddress.Any, port);
        try
        {
            listener.Start();
            Log("TCP Listener successfully started on 0.0.0.0:" + port);
        }
        catch (Exception ex)
        {
            Log("FATAL: Could not start TCP listener on port " + port + ": " + ex.Message);
            return;
        }

        while (true)
        {
            try
            {
                using (TcpClient client = listener.AcceptTcpClient())
                {
                    string remoteEndpoint = client.Client.RemoteEndPoint != null ? client.Client.RemoteEndPoint.ToString() : "unknown";
                    Log("Inbound connection received from mobile client: " + remoteEndpoint);

                    using (NetworkStream stream = client.GetStream())
                    using (MemoryStream ms = new MemoryStream())
                    {
                        client.ReceiveTimeout = 5000;
                        byte[] buffer = new byte[4096];
                        int read;

                        while ((read = stream.Read(buffer, 0, buffer.Length)) > 0)
                        {
                            ms.Write(buffer, 0, read);
                            if (!stream.DataAvailable) Thread.Sleep(60);
                            if (!stream.DataAvailable) break;
                        }

                        byte[] printData = ms.ToArray();
                        Log("Received " + printData.Length + " bytes of print data from " + remoteEndpoint);

                        if (printData.Length > 0)
                        {
                            string target = FindTargetPrinter();
                            bool printed = SendBytesToPrinter(target, printData);
                            Log("Print job dispatched to '" + target + "'. Result=" + (printed ? "SUCCESS" : "FAILED"));
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                Log("Exception processing incoming print client: " + ex.Message);
            }
        }
    }
}
