import AppKit

// The receiver must still be the same visible Discord window at the pointer.
// A file is offered only through an AppKit drag, never through chat keystrokes.
struct DiscordDestination {
    let pid: pid_t
    let number: CGWindowID
    let frame: CGRect
    let title: String?
    let captured = ProcessInfo.processInfo.systemUptime

    private static func focusedTitle(_ pid: pid_t) -> String? {
        guard AXIsProcessTrusted() else { return nil }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.2)
        var window: CFTypeRef?
        var title: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXFocusedWindowAttribute as CFString, &window) == .success,
              let window, CFGetTypeID(window) == AXUIElementGetTypeID(),
              AXUIElementCopyAttributeValue(window as! AXUIElement, kAXTitleAttribute as CFString, &title) == .success
        else { return nil }
        return title as? String
    }

    static func atPointer(owners: Set<pid_t>) -> DiscordDestination? {
        guard !owners.isEmpty, let top = NSScreen.screens.first?.frame.maxY,
              let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],0) as? [[String:Any]]
        else { return nil }
        let mouse = NSEvent.mouseLocation
        let point = CGPoint(x:mouse.x, y:top-mouse.y)
        for window in windows {
            guard let bounds = window[kCGWindowBounds as String] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation: bounds), frame.contains(point),
                  let layer = window[kCGWindowLayer as String] as? Int, layer >= 0, layer <= Int(CGWindowLevelForKey(.floatingWindow)),
                  let pid = window[kCGWindowOwnerPID as String] as? pid_t else { continue }
            guard layer == 0, owners.contains(pid), let number = window[kCGWindowNumber as String] as? CGWindowID else { return nil }
            return DiscordDestination(pid: pid, number: number, frame: frame, title: focusedTitle(pid))
        }
        return nil
    }

    func valid() -> Bool {
        guard NSEvent.pressedMouseButtons == 0,
              NSEvent.modifierFlags.intersection([.command,.option,.control,.shift]).isEmpty,
              let current = Self.atPointer(owners:[pid]), current.number == number,
              current.frame == frame, title == nil || current.title == title else { return false }
        let elapsed = ProcessInfo.processInfo.systemUptime - captured
        for kind in [CGEventType.leftMouseDown,.rightMouseDown,.otherMouseDown,.keyDown] {
            if CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: kind) < elapsed { return false }
        }
        return true
    }
}

final class FileTransfer: NSObject, NSDraggingSource {
    private var completion: ((Bool) -> Void)?
    private var destination: DiscordDestination?
    private var releasing = false

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        context == .outsideApplication ? .copy : []
    }

    func draggingSession(_ session: NSDraggingSession, endedAt point: NSPoint, operation: NSDragOperation) {
        let callback = completion
        completion = nil
        destination = nil
        callback?(operation.contains(.copy))
    }

    func send(_ files: [URL], from view: NSView, to target: DiscordDestination, completion: @escaping (Bool) -> Void) {
        guard self.completion == nil, !files.isEmpty, let window = view.window, target.valid() else {
            completion(false)
            return
        }
        let point = window.convertPoint(fromScreen: NSEvent.mouseLocation)
        guard let event = NSEvent.mouseEvent(with: .leftMouseDragged, location: point, modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
            context: nil, eventNumber: 1, clickCount: 1, pressure: 1) else { completion(false); return }
        let items = Self.items(files, at: view.convert(point, from: nil))
        self.completion = completion
        destination = target
        releasing = false
        let session = view.beginDraggingSession(with: items, event: event, source: self)
        session.animatesToStartingPositionsOnCancelOrFail = false
        DispatchQueue.main.asyncAfter(deadline: .now()+0.16) { [weak self] in
            self?.finish(in: window, point: point)
        }
    }

    private func finish(in window: NSWindow, point: CGPoint) {
        guard !releasing, let destination else { return }
        releasing = true
        // End only our own drag. No system-wide clicks, keyboard input or cursor movement.
        let now = ProcessInfo.processInfo.systemUptime
        let end: NSEvent?
        if destination.valid() {
            end = NSEvent.mouseEvent(with: .leftMouseUp, location: window.convertPoint(fromScreen: NSEvent.mouseLocation),
                modifierFlags: [], timestamp: now, windowNumber: window.windowNumber,
                context: nil, eventNumber: 2, clickCount: 1, pressure: 0)
        } else {
            end = NSEvent.keyEvent(with: .keyDown, location: point, modifierFlags: [], timestamp: now,
                windowNumber: window.windowNumber, context: nil, characters: "\u{1b}",
                charactersIgnoringModifiers: "\u{1b}", isARepeat: false, keyCode: 53)
        }
        if let end { NSApp.postEvent(end, atStart: true) }
    }

    static func items(_ urls: [URL], at point: CGPoint) -> [NSDraggingItem] {
        urls.enumerated().map { index, url in
            let item = NSDraggingItem(pasteboardWriter: URL(fileURLWithPath: url.path) as NSURL)
            let origin = CGPoint(x: point.x-22+CGFloat(index)*4, y: point.y-22)
            item.setDraggingFrame(CGRect(origin: origin, size: CGSize(width: 44, height: 44)),
                                  contents: NSWorkspace.shared.icon(forFile: url.path))
            return item
        }
    }
}
