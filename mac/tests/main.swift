import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let window = NSWindow(contentRect: NSRect(x:0,y:0,width:350,height:205),styleMask:[.titled],backing:.buffered,defer:false)
let view = NSView(frame:NSRect(x:16,y:57,width:318,height:136))
window.contentView?.addSubview(view)
let transfer = FileTransfer()
let pid = pid_t(CommandLine.arguments[1])!
let files = CommandLine.arguments.dropFirst(2).map { URL(fileURLWithPath:$0) }
let before = NSPasteboard.general.changeCount
DispatchQueue.main.asyncAfter(deadline:.now()+0.3) {
    guard let target = DiscordDestination.atPointer(owners:[pid]) else { print("Target missing");exit(2) }
    precondition(DiscordDestination.atPointer(owners:[getpid()]) == nil)
    transfer.send(files,from:view,to:target) { ok in
        precondition(before == NSPasteboard.general.changeCount)
        print("Delivered",ok)
        exit(ok ? 0 : 1)
    }
}
DispatchQueue.main.asyncAfter(deadline:.now()+4){exit(3)}
app.run()
