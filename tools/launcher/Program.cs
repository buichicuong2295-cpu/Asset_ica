// Asset Library launcher: 1 file exe. Nhung san app/index.html, chay server cuc bo (chi localhost) va mo trinh duyet.
// Bien dich bang tools\build-exe.ps1 (dung csc.exe co san cua Windows, khong can cai them gi).
using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Net;
using System.Reflection;
using System.Threading;
using System.Windows.Forms;

static class Program
{
    static int port = 8765;   // giu nguyen cong cu de trinh duyet nho thu muc thu vien da chon
    static HttpListener listener;
    static byte[] page;
    static NotifyIcon tray;

    [STAThread]
    static void Main(string[] args)
    {
        for (int i = 0; i < args.Length - 1; i++) if (args[i] == "--port") int.TryParse(args[i + 1], out port);
        bool noOpen = Array.IndexOf(args, "--no-open") >= 0;

        bool created;
        Mutex mutex = new Mutex(true, "AssetLibrary_ICA_" + port, out created);
        string url = "http://localhost:" + port + "/";
        if (!created) { if (!noOpen) OpenBrowser(url); return; }   // dang chay roi: chi mo cua so moi

        using (Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream("index.html"))
        using (MemoryStream ms = new MemoryStream()) { s.CopyTo(ms); page = ms.ToArray(); }

        listener = new HttpListener();
        listener.Prefixes.Add(url);
        try { listener.Start(); }
        catch (Exception)
        {
            // cong da co chuong trinh khac (vd. Mo-Tool.bat cu) phuc vu: cu mo trinh duyet vao do
            if (!noOpen) OpenBrowser(url);
            return;
        }
        Thread t = new Thread(Serve); t.IsBackground = true; t.Start();

        Application.EnableVisualStyles();
        Icon ico = MakeIcon();
        tray = new NotifyIcon();
        tray.Icon = ico; tray.Text = "Asset Library"; tray.Visible = true;
        ContextMenuStrip menu = new ContextMenuStrip();
        menu.Items.Add("Mo Asset Library", null, delegate { OpenBrowser(url); });
        menu.Items.Add("Thoat", null, delegate { tray.Visible = false; Application.Exit(); });
        tray.ContextMenuStrip = menu;
        tray.DoubleClick += delegate { OpenBrowser(url); };
        if (!noOpen) OpenBrowser(url);
        tray.ShowBalloonTip(3000, "Asset Library", "Dang chay o khay he thong. Chuot phai de thoat.", ToolTipIcon.Info);
        Application.Run();
        try { listener.Stop(); } catch (Exception) { }
        GC.KeepAlive(mutex);
    }

    static void Serve()
    {
        while (listener.IsListening)
        {
            HttpListenerContext c = null;
            try
            {
                c = listener.GetContext();
                string p = c.Request.Url.LocalPath;
                if (p == "/" || p == "/index.html")
                {
                    c.Response.ContentType = "text/html; charset=utf-8";
                    c.Response.Headers.Add("Cache-Control", "no-cache");
                    c.Response.OutputStream.Write(page, 0, page.Length);
                }
                else c.Response.StatusCode = 404;
            }
            catch (Exception) { }
            finally { if (c != null) { try { c.Response.Close(); } catch (Exception) { } } }
        }
    }

    static void OpenBrowser(string url)
    {
        // cua so rieng khong thanh tab (--app) cho cam giac nhu mot ung dung; that bai thi mo tab thuong
        string[] exes = { "msedge", "chrome" };
        foreach (string e in exes)
        {
            try { Process.Start(new ProcessStartInfo(e, "--app=" + url) { UseShellExecute = true }); return; } catch (Exception) { }
        }
        try { Process.Start(new ProcessStartInfo(url) { UseShellExecute = true }); } catch (Exception) { }
    }

    static Icon MakeIcon()
    {
        using (Bitmap b = new Bitmap(32, 32))
        using (Graphics g = Graphics.FromImage(b))
        {
            g.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
            g.Clear(Color.Transparent);
            g.FillEllipse(new SolidBrush(Color.FromArgb(18, 56, 74)), 1, 1, 30, 30);
            g.DrawEllipse(new Pen(Color.FromArgb(95, 208, 255), 2f), 2, 2, 28, 28);
            using (Pen w = new Pen(Color.FromArgb(143, 230, 255), 2.4f))
            {
                w.StartCap = System.Drawing.Drawing2D.LineCap.Round; w.EndCap = System.Drawing.Drawing2D.LineCap.Round;
                g.DrawCurve(w, new PointF[] { new PointF(6, 18), new PointF(11, 14), new PointF(16, 18), new PointF(21, 14), new PointF(26, 18) });
            }
            g.FillEllipse(new SolidBrush(Color.FromArgb(143, 230, 255)), 19, 7, 4, 4);
            return Icon.FromHandle(b.GetHicon());
        }
    }
}
