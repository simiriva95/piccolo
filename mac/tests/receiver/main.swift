import AppKit
let app = NSApplication.shared
class View: NSView {
    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation { print("entered");return .copy }
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
      let urls = sender.draggingPasteboard.readObjects(forClasses:[NSURL.self]) as? [URL]
      guard let urls, !urls.isEmpty, urls.map({$0.lastPathComponent}) == Array(CommandLine.arguments.dropFirst()) else { exit(4) }
      print("DROPPED",urls.map{$0.lastPathComponent})
      DispatchQueue.main.asyncAfter(deadline:.now()+0.1){exit(0)}
      return true
    }
}
let w = NSWindow(contentRect: NSRect(x:0,y:0,width:530,height:300), styleMask:[.titled,.closable],backing:.buffered,defer:false)
w.setFrameOrigin(NSPoint(x:NSEvent.mouseLocation.x-265,y:NSEvent.mouseLocation.y-150))
w.title = "Prova Piccolo • Chat"
w.contentView = View()
w.contentView!.registerForDraggedTypes([.fileURL])
w.makeKeyAndOrderFront(nil)
app.setActivationPolicy(.regular)
app.activate(ignoringOtherApps:true)
DispatchQueue.main.asyncAfter(deadline:.now()+6) {print("no drop");exit(1)}
app.run()
