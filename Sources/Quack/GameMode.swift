import Foundation

/// Forces macOS Game Mode on, which is the one thing that shortens the delay of Bluetooth
/// headphones: it doubles the Bluetooth sampling rate, and on AirPods a key press is heard
/// after roughly 60 ms instead of 190 ms (measured with a microphone; macOS reports 160 ms
/// for AirPods either way).
///
/// macOS only turns Game Mode on by itself for a full-screen game. The switch to force it is
/// `gamepolicyctl`, a tool that ships inside Xcode and holds an Apple-only entitlement, so
/// Quack runs that tool and can't offer the setting without Xcode installed.
enum GameMode {
    static let tool: URL? = {
        var folders = ["/Applications/Xcode.app/Contents/Developer"]
        // The developer folder chosen with xcode-select, when Xcode lives somewhere else.
        if let selected = try? FileManager.default.destinationOfSymbolicLink(atPath: "/var/db/xcode_select_link") {
            folders.insert(selected, at: 0)
        }
        return folders.map { $0 + "/usr/bin/gamepolicyctl" }
            .first(where: FileManager.default.isExecutableFile(atPath:))
            .map(URL.init(fileURLWithPath:))
    }()

    static var isAvailable: Bool { tool != nil }

    private static let queue = DispatchQueue(label: "quack.gamemode", qos: .utility)
    private static let forcedKey = "gameModeForced"
    /// Whether Quack is the one holding Game Mode on. Saved, so a Quack that was killed while
    /// holding it hands it back the next time it starts. Only touched on `queue`.
    private static var forced = UserDefaults.standard.bool(forKey: forcedKey)

    /// Holds Game Mode on, or hands it back to macOS. Does nothing when already in that state,
    /// and never touches Game Mode unless Quack forced it.
    static func set(forced wanted: Bool) {
        queue.async { apply(wanted) }
    }

    /// Hands Game Mode back and waits for it, for when Quack quits.
    static func releaseNow() {
        queue.sync { apply(false) }
    }

    private static func apply(_ wanted: Bool) {
        guard wanted != forced, let tool else { return }
        let task = Process()
        task.executableURL = tool
        task.arguments = ["game-mode", "set", wanted ? "on" : "auto"]
        task.standardOutput = FileHandle.nullDevice
        task.standardError = FileHandle.nullDevice
        do {
            try task.run()
            task.waitUntilExit()
        } catch {
            NSLog("Quack: could not run gamepolicyctl: \(error.localizedDescription)")
            return
        }
        guard task.terminationStatus == 0 else {
            NSLog("Quack: gamepolicyctl exited with status %d", task.terminationStatus)
            return
        }
        forced = wanted
        UserDefaults.standard.set(wanted, forKey: forcedKey)
        NSLog("Quack: Game Mode %@", wanted ? "forced on for Bluetooth output" : "handed back to macOS")
    }
}
