import AppKit
let app = NSApplication.shared
app.setActivationPolicy(.regular)
let window = NSWindow(contentRect: NSRect(x: 0,y:0,width:400,height:200),styleMask:[.titled], backing:.buffered,defer:false)
window.center()
window.title = "Prova Piccolo"
window.makeKeyAndOrderFront(nil)
app.activate(ignoringOtherApps: true)
let monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
    if event.keyCode == 9 && event.modifierFlags.contains(.command) {print("Received Cmd+V in test window"); exit(0)}
    return event
}
DispatchQueue.main.asyncAfter(deadline:.now()+0.6) {
    print("AX", AXIsProcessTrusted(), "active",app.isActive)
    let f = window.frame
    let frame = CGRect(x:f.minX,y:NSScreen.screens.first!.frame.maxY-f.maxY,width:f.width,height:f.height)
    guard AXIsProcessTrusted(), let paste = DiscordPaste.begin(pid:getpid(),frame:frame) else {print("no test window");exit(2)}
    let count = NSPasteboard.general.changeCount
    precondition(!paste.paste(change:count+1))
    window.title = "Altra chat"
    precondition(!paste.paste(change:count))
    window.title = "Prova Piccolo"
    print("event dispatched",paste.paste(change:count))
}
DispatchQueue.main.asyncAfter(deadline:.now()+3) {exit(3)}
app.run()
