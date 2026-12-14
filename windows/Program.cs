using System.Collections.Specialized;
using System.Diagnostics;
using System.Runtime.InteropServices;

static class Program
{
    static bool endingSession;
    [STAThread]
    static int Main(string[] args)
    {
        ApplicationConfiguration.Initialize();
        if (args is ["--self-test"]) return SmokeTest.Run();
        bool afterExit = args is ["--after-exit"];
        bool automatic = afterExit || args is [DiscordStart.Wait];
        if (automatic && !DiscordStart.WaitForDiscord(afterExit)) return 0;
        using (var mutex = new Mutex(true, @"Local\PiccoloDiscord", out bool first))
        {
            if (!first)
            {
                if (!automatic) MessageBox.Show("Piccolo è già attivo vicino all’orologio.");
                return 0;
            }
            Microsoft.Win32.SystemEvents.SessionEnding += (_,_) => endingSession = true;
            using var app = new Piccolo(automatic);
            Application.Run(app);
        }
        if (DiscordStart.Enabled && !Environment.HasShutdownStarted && !endingSession)
            Process.Start(new ProcessStartInfo(Environment.ProcessPath!, "--after-exit") { UseShellExecute = false });
        return 0;
    }
}

sealed class DropPanel : Form
{
    protected override bool ShowWithoutActivation => true;
    public DropPanel()
    {
        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false;
        TopMost = true;
        AllowDrop = true;
        ClientSize = new Size(320, 104);
        BackColor = Color.FromArgb(65,55,190);
        ForeColor = Color.White;
        Font = new Font("Segoe UI", 13, FontStyle.Bold);
        StartPosition = FormStartPosition.Manual;
        Text = "Rilascia qui per Piccolo";
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        base.OnPaint(e);
        TextRenderer.DrawText(e.Graphics, Text, Font, ClientRectangle, ForeColor,
            TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.WordBreak);
    }
}

sealed class Piccolo : ApplicationContext
{
    [DllImport("user32.dll")] static extern short GetAsyncKeyState(int key);
    [DllImport("user32.dll")] static extern IntPtr WindowFromPoint(Point point);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr handle, out uint pid);

    readonly NotifyIcon tray = new() { Icon = SystemIcons.Application, Text = "Piccolo · WAV e foto per Discord" };
    readonly DropPanel panel = new();
    readonly System.Windows.Forms.Timer timer = new() { Interval = 60 };
    readonly ToolStripMenuItem automatic = new("Riquadro su Discord") { CheckOnClick = true, Checked = true };
    DiscordPaste? destination;
    bool busy, pressed, startedOnDiscord;
    DateTime hideAt;
    string[] ready = [];
    static bool Down(Keys key) => GetAsyncKeyState((int)key) < 0;

    public Piccolo(bool silent)
    {
        var menu = tray.ContextMenuStrip = new ContextMenuStrip();
        menu.Items.Add("Scegli file…", null, (_,_) => Choose());
        menu.Items.Add(automatic);
        var startup = new ToolStripMenuItem("Avvia con Discord") { Checked = DiscordStart.Enabled };
        startup.Click += (_,_) => {
            try { DiscordStart.Set(!startup.Checked); startup.Checked = DiscordStart.Enabled; }
            catch (Exception error) { MessageBox.Show(error.Message, "Piccolo"); }
        };
        menu.Items.Add(startup);
        menu.Items.Add("Copia di nuovo", null, (_,_) => CopyAgain());
        menu.Items.Add("Mostra ultimo file", null, (_,_) => {
            if (ready.Length > 0) Process.Start("explorer.exe", $"/select,\"{ready[^1]}\"");
        });
        menu.Items.Add("Esci", null, (_,_) => ExitThread());
        tray.DoubleClick += (_,_) => Choose();
        tray.Visible = true;
        if (!silent) tray.ShowBalloonTip(3500, "Piccolo è attivo", "Trascina un file da Esplora file sopra Discord. Attendi il riquadro viola.", ToolTipIcon.Info);
        panel.DragEnter += (_,e) => e.Effect = !busy && e.Data?.GetDataPresent(DataFormats.FileDrop) == true
            ? DragDropEffects.Copy : DragDropEffects.None;
        panel.DragDrop += (_,e) => {
            if (e.Data?.GetData(DataFormats.FileDrop) is not string[] files || busy) return;
            var target = destination;
            destination = null;
            Prepare(files, target);
        };
        timer.Tick += (_,_) => Tick();
        timer.Start();
        try { ConvertFile.Clean(); } catch (Exception e) { Debug.WriteLine(e); }
    }

    internal static bool IsDiscord(IntPtr handle)
    {
        GetWindowThreadProcessId(handle, out uint pid);
        if (pid == 0) return false;
        try
        {
            using var process = Process.GetProcessById((int)pid);
            return process.ProcessName.ToLowerInvariant() is "discord" or "discordptb" or "discordcanary";
        }
        catch (Exception e) when (e is ArgumentException or InvalidOperationException or System.ComponentModel.Win32Exception) { return false; }
    }

    void Tick()
    {
        bool held = Down(Keys.LButton);
        bool beginning = held && !pressed;
        // Keep the drop target alive while Explorer delivers the OLE drop.
        if (pressed && !held && panel.Visible && !busy && hideAt <= DateTime.UtcNow)
            hideAt = DateTime.UtcNow.AddMilliseconds(150);
        pressed = held;
        if (busy) return;
        if (hideAt > DateTime.UtcNow && !held) return;
        if (!held || !automatic.Checked || Down(Keys.ShiftKey))
        {
            if (panel.Visible) panel.Hide();
            return;
        }
        var point = Cursor.Position;
        if (beginning)
        {
            panel.Hide();
            destination = null;
            startedOnDiscord = IsDiscord(WindowFromPoint(point));
        }
        if (startedOnDiscord || (panel.Visible && panel.Bounds.Contains(point))) return;
        var underMouse = WindowFromPoint(point);
        if (!IsDiscord(underMouse)) { panel.Hide(); return; }
        destination = DiscordPaste.Capture(underMouse);
        panel.Text = "Rilascia per comprimere\nMaiusc per saltare";
        panel.Location = new Point(point.X-panel.Width/2,point.Y-panel.Height/2);
        panel.Show();
        panel.Invalidate();
    }

    void Choose()
    {
        if (busy) return;
        using var dialog = new OpenFileDialog { Multiselect = true, Title = "Piccolo · Scegli WAV e foto" };
        if (dialog.ShowDialog() == DialogResult.OK) Prepare(dialog.FileNames);
    }

    internal static void Copy(string[] files)
    {
        var list = new StringCollection();
        list.AddRange(files);
        Clipboard.SetFileDropList(list);
    }

    void CopyAgain()
    {
        if (ready.Length == 0 || busy) return;
        try { Copy(ready); tray.ShowBalloonTip(2500, "Piccolo", "Incolla in Discord con Ctrl+V.", ToolTipIcon.Info); }
        catch (Exception e) { MessageBox.Show(e.Message, "Piccolo"); }
    }

    async void Prepare(string[] files, DiscordPaste? target = null)
    {
        if (busy || files.Length == 0) return;
        busy = true;
        ready = [];
        if (!panel.Visible) { var area = Screen.FromPoint(Cursor.Position).WorkingArea; panel.Location = new Point(area.Left+(area.Width-panel.Width)/2,area.Top+(area.Height-panel.Height)/2); }
        panel.Text = "Preparazione in corso…";
        panel.Show();
        panel.Invalidate();
        try
        {
            if (target?.Activate() != true) target = null;
            ready = await Task.Run(() => files.Select(ConvertFile.Prepare).ToArray());
            Copy(ready);
            uint sequence = DiscordPaste.GetClipboardSequenceNumber();
            if (target != null) await Task.Delay(180);
            panel.Text = target?.TryPaste(sequence) == true
                ? "Controlla l’allegato\nprima di inviare"
                : "Copiato!\nCtrl+V in Discord";
        }
        catch (Exception error)
        {
            panel.Hide();
            MessageBox.Show(error.Message + (ready.Length > 0 ? "\nUsa Copia di nuovo dal menu di Piccolo." : ""), "Piccolo");
        }
        finally
        {
            panel.Invalidate();
            hideAt = DateTime.UtcNow.AddSeconds(3);
            busy = false;
        }
    }

    protected override void ExitThreadCore()
    {
        timer.Dispose();
        panel.Dispose();
        tray.Visible = false;
        tray.Dispose();
        base.ExitThreadCore();
    }
}
