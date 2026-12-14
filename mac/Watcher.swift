import AppKit

@main
struct Watcher {
    static func main() {
        guard CommandLine.arguments.count == 2 else { return }
        let piccolo = URL(fileURLWithPath: CommandLine.arguments[1])
        let workspace = NSWorkspace.shared
        #if TEST_WATCHER
        let ids = ["local.piccolo.test-discord"]
        #else
        let ids = ["com.hnc.discord", "com.hnc.discordptb", "com.hnc.discordcanary"]
        #endif
        var launching = false
        func check(_ app: NSRunningApplication) {
            guard ids.contains(app.bundleIdentifier?.lowercased() ?? ""), !launching,
                  NSRunningApplication.runningApplications(withBundleIdentifier: "local.piccolo.discord").isEmpty,
                  FileManager.default.fileExists(atPath: piccolo.path) else { return }
            launching = true
            let config = NSWorkspace.OpenConfiguration()
            config.activates = false
            config.arguments = ["--from-discord"]
            workspace.openApplication(at: piccolo, configuration: config) { _,_ in
                DispatchQueue.main.async { launching = false }
            }
        }
        let center = workspace.notificationCenter
        let observers = [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didActivateApplicationNotification].map { name in
            center.addObserver(forName: name, object: nil, queue: .main) { event in
                if let app = event.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication {
                    DispatchQueue.main.async { check(app) }
                }
            }
        }
        workspace.runningApplications.forEach(check)
        withExtendedLifetime(observers) { RunLoop.main.run() }
    }
}
