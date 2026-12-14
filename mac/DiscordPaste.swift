import AppKit
import Carbon.HIToolbox

struct DiscordPaste {
    let pid: pid_t
    let window: AXUIElement
    let title: String

    private static func attribute(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, key as CFString, &value) == .success else { return nil }
        return value
    }

    private static func focusedWindow(_ pid: pid_t, allowMain: Bool = false) -> AXUIElement? {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.4)
        guard let value = attribute(app, kAXFocusedWindowAttribute) ?? (allowMain ? attribute(app, kAXMainWindowAttribute) : nil),
              CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    // AX and Core Graphics both use global coordinates from the top left.
    private static func matchesFrame(_ window: AXUIElement, _ frame: CGRect) -> Bool {
        guard let p = attribute(window, kAXPositionAttribute),
              let s = attribute(window, kAXSizeAttribute),
              CFGetTypeID(p) == AXValueGetTypeID(), CFGetTypeID(s) == AXValueGetTypeID() else { return false }
        var origin = CGPoint.zero
        var size = CGSize.zero
        guard AXValueGetValue(p as! AXValue, .cgPoint, &origin),
              AXValueGetValue(s as! AXValue, .cgSize, &size) else { return false }
        return abs(origin.x-frame.minX) <= 2 && abs(origin.y-frame.minY) <= 2
            && abs(size.width-frame.width) <= 2 && abs(size.height-frame.height) <= 2
    }

    static func begin(pid: pid_t, frame: CGRect) -> DiscordPaste? {
        guard let app = NSRunningApplication(processIdentifier: pid) else { return nil }
        guard AXIsProcessTrusted() else {
            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
            _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
            return nil
        }
        guard let window = focusedWindow(pid, allowMain: true), matchesFrame(window, frame),
              let title = attribute(window, kAXTitleAttribute) as? String, !title.isEmpty else { return nil }
        if !app.isActive {
            AXUIElementPerformAction(window, kAXRaiseAction as CFString)
            if #available(macOS 14, *) { NSApp.yieldActivation(to: app) }
            _ = app.activate(options: [])
        }
        return DiscordPaste(pid: pid, window: window, title: title)
    }

    func paste(change: Int) -> Bool {
        guard NSWorkspace.shared.frontmostApplication?.processIdentifier == pid,
              let current = Self.focusedWindow(pid), CFEqual(current, window),
              Self.attribute(current, kAXTitleAttribute) as? String == title,
              NSEvent.modifierFlags.intersection([.command,.option,.control,.shift]).isEmpty,
              NSEvent.pressedMouseButtons == 0,
              let down = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: true),
              let up = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: false),
              NSPasteboard.general.changeCount == change,
              NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else { return false }
        down.flags = .maskCommand
        up.flags = .maskCommand
        down.postToPid(pid)
        up.postToPid(pid)
        return true
    }
}
