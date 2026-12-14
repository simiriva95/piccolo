import Foundation

enum Startup {
    private static let label = "local.piccolo.discord.start"
    private static let domain = "gui/\(getuid())"
    private static var plist: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(label).plist")
    }
    static var enabled: Bool { FileManager.default.fileExists(atPath: plist.path) }

    private static func launchctl(_ arguments: [String]) throws -> Int32 {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        task.arguments = arguments
        task.standardOutput = FileHandle.nullDevice
        task.standardError = FileHandle.nullDevice
        try task.run()
        task.waitUntilExit()
        return task.terminationStatus
    }

    static func set(_ enable: Bool) throws {
        if enabled {
            let service = domain + "/" + label
            if try launchctl(["print", service]) == 0 && launchctl(["bootout", service]) != 0 {
                throw NSError(domain: label, code: 1, userInfo: [NSLocalizedDescriptionKey: "Impossibile fermare l’avvio con Discord."])
            }
            try FileManager.default.removeItem(at: plist)
        }
        guard enable else { return }
        let app = Bundle.main.bundleURL
        let helper = app.appendingPathComponent("Contents/Helpers/PiccoloStart")
        guard FileManager.default.isExecutableFile(atPath: helper.path),
              !app.path.contains("/AppTranslocation/") else {
            throw NSError(domain: label, code: 2, userInfo: [NSLocalizedDescriptionKey: "Sposta Piccolo in Applicazioni e riaprilo."])
        }
        let config: [String: Any] = ["Label":label, "ProgramArguments":[helper.path, app.path],
                                     "RunAtLoad":true, "KeepAlive":["SuccessfulExit":false],
                                     "ProcessType":"Background", "LimitLoadToSessionType":"Aqua"]
        let data = try PropertyListSerialization.data(fromPropertyList: config, format: .xml, options: 0)
        try FileManager.default.createDirectory(at: plist.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: plist, options: .withoutOverwriting)
        guard try launchctl(["bootstrap", domain, plist.path]) == 0 else {
            try? FileManager.default.removeItem(at: plist)
            throw NSError(domain: label, code: 3, userInfo: [NSLocalizedDescriptionKey: "Avvio non riuscito. Controlla Elementi login in Impostazioni di Sistema."])
        }
    }
}
