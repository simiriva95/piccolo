import AppKit

final class DropView: NSView {
    var receive: (([URL]) -> Void)?
    var busy = false
    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        if busy { return [] }
        layer?.borderColor = NSColor.systemIndigo.cgColor
        return .copy
    }
    override func draggingExited(_ sender: NSDraggingInfo?) { layer?.borderColor = NSColor.separatorColor.cgColor }
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        draggingExited(sender)
        guard !busy, let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self],
            options: [.urlReadingFileURLsOnly: true]) as? [URL], !urls.isEmpty else { return false }
        receive?(urls)
        return true
    }
}

final class Piccolo: NSObject, NSApplicationDelegate {
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 350, height: 205),
                          styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
    let drop = DropView(frame: NSRect(x: 16, y: 57, width: 318, height: 136))
    let heading = NSTextField(labelWithString: "Trascina qui WAV e foto")
    let detail = NSTextField(wrappingLabelWithString: "Fino a 20 MB per file\nPoi incolla in Discord con ⌘V")
    let reveal = NSButton(title: "Mostra nel Finder", target: nil, action: #selector(showFiles))
    let copyButton = NSButton(title: "Copia", target: nil, action: #selector(copyFiles))
    var discordDrop: DiscordDrop?
    var ready: [URL] = []
    let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("local.piccolo.discord")

    func applicationDidFinishLaunching(_ notification: Notification) {
        window.title = "Piccolo"
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.isReleasedWhenClosed = false
        window.center()
        window.setFrameAutosaveName("PiccoloPosition")
        drop.wantsLayer = true
        drop.layer?.cornerRadius = 14
        drop.layer?.borderWidth = 2
        drop.layer?.borderColor = NSColor.separatorColor.cgColor
        drop.registerForDraggedTypes([.fileURL])
        drop.receive = { [weak self] in self?.prepare($0) }
        window.contentView?.addSubview(drop)
        heading.frame = NSRect(x: 8, y: 85, width: 302, height: 26)
        heading.font = .systemFont(ofSize: 18, weight: .semibold)
        heading.alignment = .center
        detail.frame = NSRect(x: 10, y: 8, width: 298, height: 66)
        detail.alignment = .center
        detail.textColor = .secondaryLabelColor
        drop.addSubview(heading)
        drop.addSubview(detail)
        let choose = NSButton(title: "Scegli…", target: self, action: #selector(selectFiles))
        for (index, button) in [choose, reveal, copyButton].enumerated() {
            button.target = self
            button.frame = NSRect(x: [12, 100, 255][index], y: 13, width: [86, 150, 83][index], height: 32)
            window.contentView?.addSubview(button)
        }
        reveal.isEnabled = false
        copyButton.isEnabled = false
        discordDrop = DiscordDrop { [weak self] files, paste in
            self?.window.orderFrontRegardless()
            self?.prepare(files, paste: paste)
        }
        if !CommandLine.arguments.contains("--from-discord") {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
        let fm = FileManager.default
        for url in (try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.creationDateKey])) ?? [] {
            if UUID(uuidString: url.lastPathComponent) != nil,
               let date = try? url.resourceValues(forKeys: [.creationDateKey]).creationDate,
               date.timeIntervalSinceNow < -604800 { try? fm.removeItem(at: url) }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        window.makeKeyAndOrderFront(nil)
        return true
    }
    @objc func toggleStartup(_ sender: NSMenuItem) {
        do { try Startup.set(!Startup.enabled) }
        catch { NSAlert(error: error).runModal() }
        sender.state = Startup.enabled ? .on : .off
    }

    @objc func selectFiles() {
        guard !drop.busy else { return }
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.beginSheetModal(for: window) { response in
            if response == .OK { self.prepare(panel.urls) }
        }
    }
    @objc func showFiles() { NSWorkspace.shared.activateFileViewerSelecting(ready) }
    @objc func copyFiles() { _ = copyReady() }
    func copyReady() -> Int? {
        let board = NSPasteboard.general
        board.clearContents()
        guard board.writeObjects(ready as [NSURL]) else {
            heading.stringValue = "Usa Mostra nel Finder"
            return nil
        }
        heading.stringValue = "Copiato · ⌘V in Discord"
        return board.changeCount
    }
    func prepare(_ files: [URL], paste: DiscordPaste? = nil) {
        guard !drop.busy, !files.isEmpty else { return }
        drop.busy = true
        discordDrop?.busy = true
        copyButton.isEnabled = false
        reveal.isEnabled = false
        heading.stringValue = "Preparazione in corso…"
        detail.stringValue = "Gli originali restano intatti."
        let engine = Compression(folder: folder)
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let results = try files.map { try engine.prepare($0) }
                let sizes = try results.map { try engine.bytes($0) }
                let label = results.count == 1 ? results[0].lastPathComponent : "\(results.count) file · il più grande"
                let size = String(format: "%.2f MB", Double(sizes.max() ?? 0) / 1e6)
                DispatchQueue.main.async {
                    self.ready = results
                    self.copyButton.isEnabled = true
                    self.reveal.isEnabled = true
                    self.detail.stringValue = "\(size)\n\(label)"
                    let change = self.copyReady()
                    DispatchQueue.main.asyncAfter(deadline: .now() + (paste == nil ? 0 : 0.2)) {
                        defer { self.drop.busy = false; self.discordDrop?.busy = false }
                        guard let paste, let change, paste.paste(change: change) else { return }
                        self.heading.stringValue = "Controlla la bozza in Discord"
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    self.drop.busy = false
                    self.discordDrop?.busy = false
                    self.heading.stringValue = "Nessun file copiato"
                    self.detail.stringValue = error.localizedDescription
                }
            }
        }
    }
}

if CommandLine.arguments.dropFirst() == ["--enable-discord-start"] {
    do { try Startup.set(true); exit(0) }
    catch { print(error.localizedDescription); exit(1) }
}
let app = NSApplication.shared
let delegate = Piccolo()
app.setActivationPolicy(.regular)
app.delegate = delegate
let menu = NSMenu()
let item = menu.addItem(withTitle: "Piccolo", action: nil, keyEquivalent: "")
item.submenu = NSMenu()
let startup = NSMenuItem(title: "Avvia con Discord", action: #selector(Piccolo.toggleStartup(_:)), keyEquivalent: "")
startup.target = delegate
startup.state = Startup.enabled ? .on : .off
item.submenu?.addItem(startup)
item.submenu?.addItem(.separator())
item.submenu?.addItem(withTitle: "Esci da Piccolo", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
app.mainMenu = menu
app.run()
