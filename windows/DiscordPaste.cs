using System.Runtime.InteropServices;
using System.Text;

// A drop grants one paste attempt into the original top-level window.
internal sealed record DiscordPaste(IntPtr Window, uint Pid, string Title)
{
    [DllImport("user32.dll")] static extern IntPtr GetAncestor(IntPtr handle, uint flags);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr handle);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr handle, out uint pid);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr handle, StringBuilder text, int length);
    [DllImport("user32.dll")] internal static extern uint GetClipboardSequenceNumber();
    [DllImport("user32.dll")] static extern short GetAsyncKeyState(Keys key);
    [DllImport("user32.dll")] static extern uint SendInput(uint count, Input[] inputs, int size);

    // Win64 INPUT union containing KEYBDINPUT.
    [StructLayout(LayoutKind.Explicit, Size = 40)]
    struct Input
    {
        [FieldOffset(0)] public uint Type;
        [FieldOffset(8)] public ushort Key;
        [FieldOffset(12)] public uint Flags;
        public Input(Keys key, bool up = false) => (Type, Key, Flags) = (1u, (ushort)key, up ? 2u : 0u);
    }

    internal static DiscordPaste? Capture(IntPtr child)
    {
        var root = GetAncestor(child, 2);
        if (root == IntPtr.Zero || GetWindowThreadProcessId(root, out uint pid) == 0) return null;
        var title = new StringBuilder(1024);
        int length = GetWindowText(root, title, title.Capacity);
        return length is > 0 and < 1023 ? new(root, pid, title.ToString()) : null;
    }

    // Only request activation at drop time, never after a lengthy conversion.
    internal bool Activate() => Capture(Window) == this &&
        (GetForegroundWindow() == Window || SetForegroundWindow(Window));

    internal bool Matches(IntPtr active, uint expected, uint actual) =>
        expected != 0 && expected == actual && active == Window && Capture(active) == this;

    internal bool TryPaste(uint sequence)
    {
        foreach (var key in new[]{Keys.ControlKey, Keys.Menu, Keys.ShiftKey, Keys.LWin, Keys.RWin, Keys.V, Keys.LButton})
            if (GetAsyncKeyState(key) < 0) return false;
        Input[] keys = [new(Keys.ControlKey), new(Keys.V), new(Keys.V,true), new(Keys.ControlKey,true)];
        if (!Matches(GetForegroundWindow(), sequence, GetClipboardSequenceNumber())) return false;
        return SendInput((uint)keys.Length, keys, Marshal.SizeOf<Input>()) == keys.Length;
    }
}
