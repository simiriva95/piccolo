import AppKit

final class DiscordDrop {
    private let panel: NSPanel
    private let target: DropView
    private var timer: Timer?
    private var previousChange = NSPasteboard(name: .drag).changeCount
    private var draggingFiles = false
    private var wasPressed = false
    private var destination: (pid_t, CGRect)?
    var busy = false

    init(receive: @escaping ([URL], DiscordPaste?) -> Void) {
        let rect = NSRect(x: 0, y: 0, width: 290, height: 100)
        panel = NSPanel(contentRect: rect, styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        target = DropView(frame: rect)
        panel.contentView = target
        target.wantsLayer = true
        target.layer?.backgroundColor = NSColor(calibratedRed: 0.22, green: 0.24, blue: 0.67, alpha: 0.97).cgColor
        target.layer?.cornerRadius = 18
        target.registerForDraggedTypes([.fileURL])
        target.receive = { [weak self] files in
            self?.panel.orderOut(nil)
            let paste = self?.destination.flatMap { DiscordPaste.begin(pid: $0.0, frame: $0.1) }
            self?.destination = nil
            receive(files, paste)
        }
        let label = NSTextField(labelWithString: "Rilascia per comprimere")
        let subtitle = NSTextField(labelWithString: "Piccolo  ·  ⌥ per saltare")
        for (index, field) in [label, subtitle].enumerated() {
            field.frame = NSRect(x: 0, y: index == 0 ? 50 : 23, width: 290, height: 24)
            field.alignment = .center
            field.textColor = .white
            field.font = .systemFont(ofSize: index == 0 ? 18 : 13, weight: index == 0 ? .semibold : .regular)
            target.addSubview(field)
        }
        timer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in self?.update() }
    }

    static func discordWindow(at point: CGPoint, windows: [[String: Any]], owners: Set<pid_t>) -> (pid_t, CGRect)? {
        for window in windows {
            guard window[kCGWindowLayer as String] as? Int == 0,
                  let bounds = window[kCGWindowBounds as String] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation: bounds), frame.contains(point),
                  let pid = window[kCGWindowOwnerPID as String] as? pid_t else { continue }
            return owners.contains(pid) ? (pid, frame) : nil
        }
        return nil
    }

    private func update() {
        let pressed = NSEvent.pressedMouseButtons & 1 != 0
        guard pressed || wasPressed else { return }
        wasPressed = pressed
        let board = NSPasteboard(name: .drag)
        guard pressed else {
            draggingFiles = false
            previousChange = board.changeCount
            // Allow AppKit to finish delivering the drop before hiding the panel.
            if panel.isVisible {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
                    if NSEvent.pressedMouseButtons & 1 == 0 { self?.panel.orderOut(nil) }
                }
            }
            return
        }
        if board.changeCount != previousChange {
            draggingFiles = board.types?.contains(.fileURL) == true
        }
        guard !busy, draggingFiles, !NSEvent.modifierFlags.contains(.option) else {
            if panel.isVisible { panel.orderOut(nil) }
            return
        }
        let mouse = NSEvent.mouseLocation
        if panel.isVisible && panel.frame.contains(mouse) { return }
        let ids = ["com.hnc.discord", "com.hnc.discordptb", "com.hnc.discordcanary"]
        let owners = Set(NSWorkspace.shared.runningApplications.compactMap { app in
            ids.contains(app.bundleIdentifier?.lowercased() ?? "") ? app.processIdentifier : nil
        })
        guard !owners.isEmpty, let top = NSScreen.screens.first?.frame.maxY,
              let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], 0) as? [[String: Any]],
              let match = Self.discordWindow(at: CGPoint(x: mouse.x, y: top - mouse.y), windows: windows, owners: owners) else {
            if panel.isVisible { panel.orderOut(nil) }
            return
        }
        destination = match
        panel.setFrameOrigin(NSPoint(x: mouse.x - panel.frame.width/2, y: mouse.y - panel.frame.height/2))
        panel.orderFrontRegardless()
    }
}
