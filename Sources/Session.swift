import AppKit

/// Remembers which files are open in which windows and tabs.
/// The list is kept up to date while Uphora runs, so a force quit, crash or restart can bring it back.
/// A normal quit asks first (Window > Reopen Files picks Ask, Always or Never).
enum Session {
    enum Mode: String { case ask, always, never }

    static var mode: Mode {
        get { Mode(rawValue: UserDefaults.standard.string(forKey: "reopenMode") ?? "") ?? .ask }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "reopenMode") }
    }

    private static let listKey = "session"
    private static let runningKey = "sessionRunning"
    private static let reopenKey = "sessionReopen"

    /// True while the app is quitting, so tabs closing during the quit do not shrink the saved list.
    static var quitting = false
    /// True when macOS is logging out, restarting or shutting down.
    static var poweringOff = false
    private static var timer: Timer?
    private static var lastSaved: [[String: Any]] = []

    // MARK: snapshot

    /// One entry per window: its frame, its tabs' file paths in order, and the selected tab.
    static func snapshot() -> [[String: Any]] {
        var seen = Set<ObjectIdentifier>()
        var groups: [[String: Any]] = []
        for w in NSApp.orderedWindows where w.windowController is EditorController {
            let tabs = w.tabbedWindows ?? [w]
            let key = ObjectIdentifier(tabs.first!)
            if seen.contains(key) { continue }
            seen.insert(key)
            var paths: [String] = []
            var selected = 0
            for t in tabs {
                guard let url = (t.windowController?.document as? NSDocument)?.fileURL else { continue }
                if t == (w.tabGroup?.selectedWindow ?? w) { selected = paths.count }
                paths.append(url.path)
            }
            if paths.isEmpty { continue }
            groups.append(["frame": NSStringFromRect(w.frame), "tabs": paths, "selected": selected])
        }
        return groups
    }

    static func fileCount(_ groups: [[String: Any]]) -> Int {
        groups.reduce(0) { $0 + (($1["tabs"] as? [String])?.count ?? 0) }
    }

    static func save(_ groups: [[String: Any]]) {
        UserDefaults.standard.set(groups, forKey: listKey)
        lastSaved = groups
    }

    /// Called every 2 seconds and when a window closes. Writes only when something changed.
    static func update() {
        guard !quitting else { return }
        let now = snapshot()
        if (now as NSArray) != (lastSaved as NSArray) { save(now) }
    }

    // MARK: launch and quit

    /// Returns true when windows were brought back.
    static func start() -> Bool {
        let d = UserDefaults.standard
        let crashed = d.bool(forKey: runningKey)
        let reopen = d.bool(forKey: reopenKey)
        let groups = d.array(forKey: listKey) as? [[String: Any]] ?? []
        d.set(true, forKey: runningKey)
        d.set(false, forKey: reopenKey)
        var restored = false
        if crashed || reopen { restored = restore(groups) }
        lastSaved = restored ? snapshot() : []
        save(lastSaved)
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in update() }
        NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: nil, queue: .main) { _ in
            DispatchQueue.main.async { update() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.willPowerOffNotification,
                                                          object: nil, queue: .main) { _ in poweringOff = true }
        return restored
    }

    /// Asks about reopening. Returns false when the person clicks Cancel.
    static func askOnQuit(_ groups: [[String: Any]]) -> Bool {
        let d = UserDefaults.standard
        let count = fileCount(groups)
        var reopen: Bool
        if poweringOff {
            reopen = true
        } else if count < 2 {
            reopen = false
        } else {
            switch mode {
            case .always: reopen = true
            case .never: reopen = false
            case .ask:
                let a = NSAlert()
                a.messageText = "Reopen These \(count) Files Next Time?"
                a.informativeText = "Uphora will open them in the same windows and tabs when you start it again."
                a.addButton(withTitle: "Reopen Next Time")
                a.addButton(withTitle: "Don't Reopen")
                a.addButton(withTitle: "Cancel")
                a.showsSuppressionButton = true
                a.suppressionButton?.title = "Remember My Choice"
                let r = a.runModal()
                if r == .alertThirdButtonReturn { return false }
                reopen = r == .alertFirstButtonReturn
                if a.suppressionButton?.state == .on { mode = reopen ? .always : .never }
            }
        }
        save(reopen ? groups : [])
        d.set(reopen, forKey: reopenKey)
        return true
    }

    static func cancelledQuit() {
        quitting = false
        UserDefaults.standard.set(false, forKey: reopenKey)
        update()
    }

    static func cleanExit() {
        timer?.invalidate()
        UserDefaults.standard.set(false, forKey: runningKey)
        UserDefaults.standard.synchronize()
    }

    // MARK: restore

    private static func restore(_ groups: [[String: Any]]) -> Bool {
        let dc = NSDocumentController.shared
        var any = false
        var leaders: [(NSWindow, Int)] = []
        for g in groups {
            let paths = g["tabs"] as? [String] ?? []
            let selected = g["selected"] as? Int ?? 0
            var host: NSWindow?
            var chosen: NSWindow?
            for (i, p) in paths.enumerated() {
                let url = URL(fileURLWithPath: p)
                guard FileManager.default.fileExists(atPath: p) else { continue }
                var doc = dc.document(for: url)
                if doc == nil {
                    guard let type = try? dc.typeForContents(of: url),
                          let d = try? dc.makeDocument(withContentsOf: url, ofType: type) else { continue }
                    dc.addDocument(d)
                    d.makeWindowControllers()
                    doc = d
                }
                guard let w = doc?.windowControllers.first?.window else { continue }
                if let h = host {
                    w.tabbingMode = .automatic
                    h.addTabbedWindow(w, ordered: .above)
                } else {
                    w.tabbingMode = .disallowed
                    if let f = g["frame"] as? String { w.setFrame(NSRectFromString(f), display: false) }
                    w.orderFront(nil)
                    host = w
                }
                if i == selected { chosen = w }
                any = true
            }
            if let h = host {
                h.tabbingMode = Prefs.tabs ? .preferred : .automatic
                leaders.append((chosen ?? h, leaders.count))
            }
        }
        // The first saved window was the front one.
        for (w, _) in leaders.reversed() { w.makeKeyAndOrderFront(nil) }
        return any
    }
}

/// Sees every way of quitting (menu, Dock, logout) before any window closes.
@objc(UphoraApp)
final class UphoraApp: NSApplication {
    override func terminate(_ sender: Any?) {
        let groups = Session.snapshot()
        Session.quitting = true
        guard Session.askOnQuit(groups) else {
            Session.quitting = false
            return
        }
        super.terminate(sender)
        // Still running here means the quit was cancelled, for example at a Save prompt.
        Session.cancelledQuit()
    }
}
