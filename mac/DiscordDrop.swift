import AppKit

final class DiscordDrop {
    private let panel: NSPanel
    private let target: DropView
    private var timer: Timer?
    private var previousChange = NSPasteboard(name: .drag).changeCount
    private var draggingFiles = false
    private var passthroughChange: Int?
    private var wasPressed = false
    private var destination: DiscordDestination?
    var busy = false
    var isExporting: () -> Bool = { false }

    init(receive: @escaping ([URL], DiscordDestination?) -> Void) {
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
            let destination = self?.destination
            self?.destination = nil
            receive(files, destination)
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
        let poll = Timer(timeInterval: 0.08, repeats: true) { [weak self] _ in self?.update() }
        RunLoop.main.add(poll, forMode: .common)
        timer = poll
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
        guard !busy, !isExporting(), passthroughChange != board.changeCount, draggingFiles, !NSEvent.modifierFlags.contains(.option) else {
            if panel.isVisible { panel.orderOut(nil) }
            return
        }
        let mouse = NSEvent.mouseLocation
        if panel.isVisible && panel.frame.contains(mouse) { return }
        let ids = ["com.hnc.discord", "com.hnc.discordptb", "com.hnc.discordcanary"]
        let owners = Set(NSWorkspace.shared.runningApplications.compactMap { app in
            ids.contains(app.bundleIdentifier?.lowercased() ?? "") ? app.processIdentifier : nil
        })
        guard let match = DiscordDestination.atPointer(owners: owners) else {
            if panel.isVisible { panel.orderOut(nil) }
            return
        }
        // Under-limit files can be delivered by Finder directly.
        if let urls = board.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL],
           !urls.isEmpty, urls.allSatisfy({ url in
               guard let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize else { return false }
               return size > 0 && size <= 20_000_000
           }) {
            passthroughChange = board.changeCount
            panel.orderOut(nil)
            return
        }
        destination = match
        panel.setFrameOrigin(NSPoint(x: mouse.x - panel.frame.width/2, y: mouse.y - panel.frame.height/2))
        panel.orderFrontRegardless()
    }
}
