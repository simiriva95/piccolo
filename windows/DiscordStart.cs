using Microsoft.Win32;
using System.Diagnostics;
using System.Runtime.InteropServices;

internal static class DiscordStart
{
    const string Key = @"Software\Microsoft\Windows\CurrentVersion\Run";
    const string Name = "PiccoloWithDiscord";
    internal const string Wait = "--wait-discord";
    static string Command => $"\"{Environment.ProcessPath}\" {Wait}";

    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();

    internal static bool Enabled => Registry.CurrentUser.OpenSubKey(Key) is { } key && Read(key);

    static bool Read(RegistryKey key)
    {
        using (key) return string.Equals(key.GetValue(Name) as string, Command, StringComparison.OrdinalIgnoreCase);
    }

    internal static void Set(bool enabled)
    {
        using var key = Registry.CurrentUser.CreateSubKey(Key);
        if (enabled) key.SetValue(Name, Command);
        else if (Enabled) key.DeleteValue(Name, false);
    }

    static bool Running()
    {
        using var current = Process.GetCurrentProcess();
        foreach (var name in new[] { "Discord", "DiscordPTB", "DiscordCanary" })
        {
            var processes = Process.GetProcessesByName(name);
            try
            {
                foreach (var process in processes)
                {
                    try { if (process.SessionId == current.SessionId) return true; }
                    catch (InvalidOperationException) { }
                    catch (System.ComponentModel.Win32Exception) { }
                }
            }
            finally { foreach (var process in processes) process.Dispose(); }
        }
        return false;
    }

    internal static bool ShouldStart(bool wasRunning, bool wasFront, bool running, bool front) =>
        (running && !wasRunning) || (front && !wasFront);

    // Stay dormant after an explicit exit until Discord starts or comes back to the foreground.
    internal static bool WaitForDiscord(bool afterExit)
    {
        using var waiter = new Mutex(true, @"Local\PiccoloDiscordWait", out bool first);
        if (!first) return false;
        bool running = afterExit && Running();
        bool front = afterExit && Piccolo.IsDiscord(GetForegroundWindow());
        while (Enabled)
        {
            if (Mutex.TryOpenExisting(@"Local\PiccoloDiscord", out var active))
            {
                active.Dispose();
                return false;
            }
            bool nowRunning = Running();
            bool nowFront = Piccolo.IsDiscord(GetForegroundWindow());
            if (ShouldStart(running, front, nowRunning, nowFront)) return true;
            running = nowRunning;
            front = nowFront;
            Thread.Sleep(1500);
        }
        return false;
    }
}
