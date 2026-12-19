import AppKit

/// Finds bundled files, both inside the app and when running from the source folder.
enum Res {
    static func url(_ name: String) -> URL? {
        if let u = Bundle.main.url(forResource: (name as NSString).deletingPathExtension, withExtension: (name as NSString).pathExtension) { return u }
        let dev = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Resources/\(name)")
        return FileManager.default.fileExists(atPath: dev.path) ? dev : nil
    }

    static func text(_ name: String) -> String {
        guard let u = url(name), let s = try? String(contentsOf: u, encoding: .utf8) else { return "" }
        return s
    }
}

/// View > GitHub View Appearance. The stored names are Auto, Light and Dark in that order.
enum Themes {
    static let builtIn = ["GitHub (follows macOS)", "GitHub Light", "GitHub Dark"]

    static var current: String {
        get { UserDefaults.standard.string(forKey: "previewTheme") ?? builtIn[0] }
        set { UserDefaults.standard.set(newValue, forKey: "previewTheme") }
    }
}
