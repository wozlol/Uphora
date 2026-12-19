import AppKit
import UniformTypeIdentifiers

extension Notification.Name {
    static let prefsChanged = Notification.Name("UphoraPrefsChanged")
    static let spellingChanged = Notification.Name("UphoraSpellingChanged")
    static let themeChanged = Notification.Name("UphoraThemeChanged")
    static let autosaveChanged = Notification.Name("UphoraAutosaveChanged")
}

enum Prefs {
    /// View > Code Colors: code blocks with a language get GitHub's code colors, in both looks.
    static var codeColors: Bool {
        get { UserDefaults.standard.object(forKey: "codeColors") as? Bool ?? true }
        set {
            UserDefaults.standard.set(newValue, forKey: "codeColors")
            NotificationCenter.default.post(name: .prefsChanged, object: nil)
        }
    }

    /// Format > Table > Enter Moves Down a Cell. Off: Enter starts a new line inside the cell being typed in.
    static var enterMovesDown: Bool {
        get { UserDefaults.standard.object(forKey: "enterMovesDown") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "enterMovesDown") }
    }

    /// View > Show Markdown: every line shows its Markdown and tables show as text. Off: tables stay drawn while typing in them.
    static var showMarkdown: Bool {
        get { UserDefaults.standard.bool(forKey: "showMarkdown") }
        set {
            UserDefaults.standard.set(newValue, forKey: "showMarkdown")
            NotificationCenter.default.post(name: .prefsChanged, object: nil)
        }
    }

    static var wrap: Bool {
        get { UserDefaults.standard.object(forKey: "wrap") as? Bool ?? true }
        set {
            UserDefaults.standard.set(newValue, forKey: "wrap")
            NotificationCenter.default.post(name: .prefsChanged, object: nil)
        }
    }
    static var autosave: Bool {
        get { UserDefaults.standard.object(forKey: "autosave") as? Bool ?? false }
        set {
            UserDefaults.standard.set(newValue, forKey: "autosave")
            NotificationCenter.default.post(name: .autosaveChanged, object: nil)
        }
    }
    // Window > Open Files in Tabs. On: every new or opened file joins the front window as a tab.
    // Off: separate windows, following the macOS setting for tabs.
    // Edit > Spelling and Grammar. Check Spelling While Typing starts on. Correct Spelling Automatically follows
    // the macOS keyboard setting until it is changed here.
    static var spellWhileTyping: Bool {
        get { UserDefaults.standard.object(forKey: "spellWhileTyping") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "spellWhileTyping"); NotificationCenter.default.post(name: .spellingChanged, object: nil) }
    }
    static var grammar: Bool {
        get { UserDefaults.standard.bool(forKey: "grammar") }
        set { UserDefaults.standard.set(newValue, forKey: "grammar"); NotificationCenter.default.post(name: .spellingChanged, object: nil) }
    }
    static var autocorrect: Bool {
        get { UserDefaults.standard.object(forKey: "autocorrect") as? Bool ?? NSSpellChecker.isAutomaticSpellingCorrectionEnabled }
        set { UserDefaults.standard.set(newValue, forKey: "autocorrect"); NotificationCenter.default.post(name: .spellingChanged, object: nil) }
    }
    static var tabs: Bool {
        get { UserDefaults.standard.object(forKey: "tabs") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "tabs") }
    }
    // File > Quit When Last Window Closes. Closing the last window quits, which asks about reopening its files.
    static var quitOnLastClose: Bool {
        get { UserDefaults.standard.object(forKey: "quitOnLastClose") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "quitOnLastClose") }
    }
    // View > Markdown Styling in Text Files. Off: .txt and other text files show their plain characters.
    static var markdownInText: Bool {
        get { UserDefaults.standard.bool(forKey: "markdownInText") }
        set {
            UserDefaults.standard.set(newValue, forKey: "markdownInText")
            NotificationCenter.default.post(name: .prefsChanged, object: nil)
        }
    }
    // File > Reload Changed Files: what happens when another app changes an open file that has no unsaved typing.
    enum ReloadMode: String { case ask, always, never }
    static var reloadMode: ReloadMode {
        get { ReloadMode(rawValue: UserDefaults.standard.string(forKey: "reloadMode") ?? "") ?? .ask }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "reloadMode") }
    }
    static var clickOpensLinks: Bool {
        get { UserDefaults.standard.object(forKey: "clickOpensLinks") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "clickOpensLinks") }
    }
    static var size: CGFloat {
        get {
            let v = UserDefaults.standard.double(forKey: "size")
            return v == 0 ? 17 : CGFloat(v)
        }
        set {
            UserDefaults.standard.set(Double(min(max(newValue, 9), 96)), forKey: "size")
            NotificationCenter.default.post(name: .prefsChanged, object: nil)
        }
    }
}

@objc(MDDocument)
final class MDDocument: NSDocument {
    var text = ""
    var encoding: String.Encoding = .utf8
    weak var controller: EditorController?

    // Classic saving: the file changes only on Save, or after a pause when File > Autosave is on.
    override class var autosavesInPlace: Bool { false }

    private var autosaveTimer: Timer?

    // File > Autosave: a file that already has a name is saved 1 second after the last change.
    // A new untitled document is never saved by itself.
    func scheduleAutosave() {
        autosaveTimer?.invalidate()
        guard Prefs.autosave, fileURL != nil else { return }
        autosaveTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: false) { [weak self] _ in
            self?.autosaveNow()
        }
    }

    @objc func autosaveNow() {
        guard Prefs.autosave, fileURL != nil, isDocumentEdited else { return }
        save(nil)
    }

    // Same as TextEdit: close the open typing step at each save, so typing after a save marks the window Edited
    // and Undo steps back across the save point correctly.
    override func save(to url: URL, ofType typeName: String, for saveOperation: NSDocument.SaveOperationType,
                       completionHandler: @escaping (Error?) -> Void) {
        controller?.textView.breakUndoCoalescing()
        controller?.endCellRun()
        super.save(to: url, ofType: typeName, for: saveOperation, completionHandler: completionHandler)
    }

    override func close() {
        autosaveTimer?.invalidate()
        super.close()
    }

    // Another app changed the file. File > Reload Changed Files says whether to ask, always reload or never.
    // A window with unsaved typing keeps it, and Save warns that the file changed.
    private var askingReload = false

    override func presentedItemDidChange() {
        super.presentedItemDidChange()
        DispatchQueue.main.async { [weak self] in self?.fileChangedOnDisk() }
    }

    func fileChangedOnDisk() {
        guard !askingReload, let url = fileURL, !isDocumentEdited,
              let disk = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate,
              let mine = fileModificationDate, disk > mine,
              let window = controller?.window else { return }
        switch Prefs.reloadMode {
        case .always: reloadFromDisk()
        case .never: fileModificationDate = disk
        case .ask:
            askingReload = true
            let a = NSAlert()
            a.messageText = "\(displayName ?? "This File") Changed on Disk"
            a.informativeText = "Another app changed this file. Reload it to see the new version?"
            a.addButton(withTitle: "Reload")
            a.addButton(withTitle: "Keep This Version")
            a.showsSuppressionButton = true
            a.suppressionButton?.title = "Remember My Choice"
            a.beginSheetModal(for: window) { [weak self, weak a] r in
                guard let self else { return }
                self.askingReload = false
                let reload = r == .alertFirstButtonReturn
                if a?.suppressionButton?.state == .on { Prefs.reloadMode = reload ? .always : .never }
                if reload { self.reloadFromDisk() } else { self.fileModificationDate = disk }
            }
        }
    }

    private func reloadFromDisk() {
        guard let url = fileURL, let type = fileType, let c = controller else { return }
        let selection = c.textView.selectedRange()
        let origin = c.scroll.contentView.bounds.origin
        do { try revert(toContentsOf: url, ofType: type) } catch { return }
        let length = (c.textView.string as NSString).length
        c.textView.setSelectedRange(NSRange(location: min(selection.location, length), length: 0))
        c.scroll.contentView.scroll(to: origin)
        c.scroll.reflectScrolledClipView(c.scroll.contentView)
        c.themeChanged() // GitHub View colors follow the chosen theme
    }

    /// The file is a Markdown file by its name. New untitled documents count as Markdown.
    var isMarkdownFile: Bool {
        guard let ext = fileURL?.pathExtension.lowercased() else { return true }
        return ["md", "markdown", "mdown", "mkd"].contains(ext)
    }

    /// Gets Markdown styling and the formatting toolbar. Other text files only with View > Markdown Styling in Text Files.
    var isMarkdown: Bool { isMarkdownFile || Prefs.markdownInText }

    override func makeWindowControllers() {
        let c = EditorController(document: self)
        controller = c
        NotificationCenter.default.addObserver(self, selector: #selector(autosaveNow),
                                               name: .autosaveChanged, object: nil)
        addWindowController(c)
        c.refresh()
    }

    override func data(ofType typeName: String) throws -> Data {
        let s = controller?.textView.string ?? text
        guard let d = s.data(using: encoding) else {
            throw CocoaError(.fileWriteInapplicableStringEncoding)
        }
        return d
    }

    override func printOperation(withSettings printSettings: [NSPrintInfo.AttributeKey: Any]) throws -> NSPrintOperation {
        guard let tv = controller?.textView else { throw CocoaError(.featureUnsupported) }
        let info = printInfo
        info.horizontalPagination = .fit
        info.isVerticallyCentered = false
        let op = NSPrintOperation(view: tv, printInfo: info)
        op.jobTitle = displayName
        return op
    }

    override func read(from data: Data, ofType typeName: String) throws {
        if let s = String(data: data, encoding: .utf8) {
            text = s
            encoding = .utf8
        } else if let s = String(data: data, encoding: .macOSRoman) {
            text = s
            encoding = .macOSRoman
        } else {
            throw CocoaError(.fileReadInapplicableStringEncoding)
        }
        controller?.load(text)
    }
}

final class EditorController: NSWindowController, NSTextViewDelegate, NSWindowDelegate {
    let textView: NSTextView
    let scroll: NSScrollView
    var lastActive = NSRange(location: 0, length: 0)
    var stylePopup: NSPopUpButton?
    var toolbarLook: Bool?
    var formatting = false
    var previewing = false
    /// The text box over a table cell while typing in it, and which cell.
    var cellEditor: CellTextView?
    let collapse = CollapseHidden()
    var editingCell: CellAddress?
    /// Set while Uphora itself moves the caret or writes a cell, so those changes do not move the text box.
    var cellSyncing = false
    /// The table's text before the current run of typing in a cell, for one Undo step per run.
    var cellRunStart: String?

    var mdDocument: MDDocument? { document as? MDDocument }

    init(document: MDDocument) {
        let storage = NSTextStorage()
        let layout = EditorLayoutManager()
        layout.delegate = collapse
        let container = NSTextContainer(size: NSSize(width: 800, height: 1e7))
        container.lineFragmentPadding = 0
        storage.addLayoutManager(layout)
        layout.addTextContainer(container)

        let tv = EditorTextView(frame: NSRect(x: 0, y: 0, width: 900, height: 700), textContainer: container)
        tv.isRichText = false
        tv.importsGraphics = false
        tv.allowsUndo = true
        tv.usesFindBar = true
        tv.isIncrementalSearchingEnabled = true
        tv.isAutomaticQuoteSubstitutionEnabled = false
        tv.isAutomaticDashSubstitutionEnabled = false
        tv.isAutomaticTextReplacementEnabled = false
        tv.isAutomaticSpellingCorrectionEnabled = Prefs.autocorrect
        tv.isContinuousSpellCheckingEnabled = Prefs.spellWhileTyping
        tv.isGrammarCheckingEnabled = Prefs.grammar
        tv.isAutomaticLinkDetectionEnabled = false
        tv.isVerticallyResizable = true
        tv.minSize = NSSize(width: 0, height: 0)
        tv.maxSize = NSSize(width: 1e7, height: 1e7)
        tv.autoresizingMask = [.width]
        tv.drawsBackground = true
        tv.backgroundColor = .textBackgroundColor
        textView = tv

        let sv = NSScrollView()
        sv.documentView = tv
        sv.hasVerticalScroller = true
        sv.drawsBackground = true
        sv.backgroundColor = .textBackgroundColor
        scroll = sv

        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 900, height: 720),
                         styleMask: [.titled, .closable, .miniaturizable, .resizable],
                         backing: .buffered, defer: false)
        let holder = NSView(frame: NSRect(x: 0, y: 0, width: 900, height: 720))
        sv.frame = holder.bounds
        sv.autoresizingMask = [.width, .height]
        holder.addSubview(sv)
        w.contentView = holder
        w.minSize = NSSize(width: 360, height: 240)
        super.init(window: w)
        w.toolbar = makeToolbar()
        w.toolbarStyle = .unified
        shouldCascadeWindows = true
        w.tabbingIdentifier = "UphoraDocument"
        w.isRestorable = false // Uphora brings windows back itself, see Session.swift
        // Tabs off: the window opens on its own, then allows tabs so it can still be dragged onto another window.
        w.tabbingMode = Prefs.tabs ? .preferred : .disallowed
        tv.delegate = self
        w.delegate = self
        w.registerForDraggedTypes([.fileURL])
        tv.openLink = { [weak self] in self?.openLink($0) }
        tv.openCell = { [weak self] cell, pt in self?.openCell(cell, at: pt) }

        sv.contentView.postsFrameChangedNotifications = true
        NotificationCenter.default.addObserver(self, selector: #selector(refresh),
                                               name: NSView.frameDidChangeNotification, object: sv.contentView)
        NotificationCenter.default.addObserver(self, selector: #selector(refresh),
                                               name: .prefsChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(restyleNow),
                                               name: .imageLoaded, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(applySpelling),
                                               name: .spellingChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(themeChanged),
                                               name: .themeChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(showTabBar),
                                               name: NSWindow.didBecomeKeyNotification, object: w)
        load(document.text)
    }

    required init?(coder: NSCoder) { fatalError() }

    /// With Open Files in Tabs on, every window shows its tab bar, even with one tab, so another window
    /// can be dragged onto it to become a tab. Done once per window group, so View > Hide Tab Bar is respected.
    static var shownTabBars = NSHashTable<NSWindowTabGroup>.weakObjects()

    // MARK: files dropped on the tab bar, title bar or toolbar open as new tabs in this window

    private func droppedTextFiles(_ info: NSDraggingInfo) -> [URL] {
        guard let w = window, info.draggingLocation.y > w.contentLayoutRect.maxY else { return [] }
        let urls = info.draggingPasteboard.readObjects(forClasses: [NSURL.self],
                                                       options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
        return urls.filter { u in
            guard let t = UTType(filenameExtension: u.pathExtension) else { return false }
            return t.conforms(to: .plainText) || ["md", "markdown", "mdown", "mkd"].contains(u.pathExtension.lowercased())
        }
    }

    @objc func draggingEntered(_ info: NSDraggingInfo) -> NSDragOperation {
        droppedTextFiles(info).isEmpty ? [] : .copy
    }

    @objc func draggingUpdated(_ info: NSDraggingInfo) -> NSDragOperation {
        droppedTextFiles(info).isEmpty ? [] : .copy
    }

    @objc func performDragOperation(_ info: NSDraggingInfo) -> Bool {
        let urls = droppedTextFiles(info)
        guard let host = window, !urls.isEmpty else { return false }
        let dc = NSDocumentController.shared
        var last: NSWindow?
        for u in urls {
            if let open = dc.document(for: u) {
                // Already open: bring its tab forward instead of opening it twice.
                last = open.windowControllers.first?.window
                continue
            }
            guard let type = try? dc.typeForContents(of: u),
                  let doc = try? dc.makeDocument(withContentsOf: u, ofType: type) else { NSSound.beep(); continue }
            dc.addDocument(doc)
            dc.noteNewRecentDocument(doc)
            doc.makeWindowControllers()
            guard let w = doc.windowControllers.first?.window else { continue }
            w.tabbingMode = .automatic
            (last?.tabGroup?.windows.contains(host) == true ? last! : host).addTabbedWindow(w, ordered: .above)
            last = w
        }
        last?.makeKeyAndOrderFront(nil)
        return true
    }

    // MARK: closing the last window

    /// The red button closes the whole window. Cmd-W or a tab's own close button closes one tab.
    /// When that leaves no Uphora window open, quit instead, so the reopen question covers every tab.
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard Prefs.quitOnLastClose, !Session.quitting else { return true }
        let group = sender.tabGroup?.windows ?? [sender]
        var wholeWindow = group.count == 1
        if let e = NSApp.currentEvent, e.type == .leftMouseUp || e.type == .leftMouseDown,
           let b = sender.standardWindowButton(.closeButton), e.window == sender {
            wholeWindow = wholeWindow || b.bounds.contains(b.convert(e.locationInWindow, from: nil))
        }
        let others = NSDocumentController.shared.documents.flatMap { $0.windowControllers.compactMap { $0.window } }
            .filter { !group.contains($0) }
        guard wholeWindow, others.isEmpty else { return true }
        NSApp.perform(#selector(NSApplication.terminate(_:)), with: nil, afterDelay: 0)
        return false
    }

    override func showWindow(_ sender: Any?) {
        super.showWindow(sender)
        if !Prefs.tabs { window?.tabbingMode = .automatic }
        showTabBar()
    }

    @objc func showTabBar() {
        // Wait until the window has joined its tabs. Reading tabGroup while a window is still opening
        // keeps it from joining the front window as a tab.
        Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak self] _ in
            guard let w = self?.window, w.isVisible, let g = w.tabGroup else { return }
            if !Prefs.tabs {
                // Tabs off: a window on its own hides the tab bar, as before.
                if g.windows.count == 1, g.isTabBarVisible { w.toggleTabBar(nil) }
                return
            }
            guard !EditorController.shownTabBars.contains(g) else { return }
            EditorController.shownTabBars.add(g)
            if !g.isTabBarVisible { w.toggleTabBar(nil) }
        }
    }

    // The + button in the tab bar and File > New Tab. Always adds a tab, whatever Open Files in Tabs is set to.
    override func newWindowForTab(_ sender: Any?) {
        guard let host = window,
              let doc = try? NSDocumentController.shared.openUntitledDocumentAndDisplay(false) else { return }
        doc.makeWindowControllers()
        guard let w = doc.windowControllers.first?.window else { return }
        w.tabbingMode = .automatic
        host.addTabbedWindow(w, ordered: .above)
        w.makeKeyAndOrderFront(nil)
    }

    func load(_ s: String) {
        closeCell()
        textView.string = (mdDocument?.isMarkdownFile ?? true) ? Table.tidy(s, maxChars: tableMaxChars) : s
        textView.undoManager?.removeAllActions()
        refresh()
        // Text set in code is not spell checked by itself. Switching the checker off and on checks what is on screen.
        if Prefs.spellWhileTyping {
            textView.isContinuousSpellCheckingEnabled = false
            textView.isContinuousSpellCheckingEnabled = true
        }
    }

    @objc func restyleNow() { restyle() }

    @objc func themeChanged() {
        applyLook()
        restyle()
    }

    /// GitHub View: the editor takes GitHub's look and stays editable. GitHub Light and GitHub Dark fix the colors,
    /// other themes follow macOS.
    /// GitHub View body text is 16 at the default size 17, like github.com. Bigger and Smaller still scale it.
    var textSize: CGFloat { previewing ? (Prefs.size * 16 / 17).rounded() : Prefs.size }

    func applyLook() {
        let bg = previewing ? GitHubLook.background : NSColor.textBackgroundColor
        textView.backgroundColor = bg
        scroll.backgroundColor = bg
        switch (previewing, Themes.current) {
        case (true, "GitHub Light"): scroll.appearance = NSAppearance(named: .aqua)
        case (true, "GitHub Dark"): scroll.appearance = NSAppearance(named: .darkAqua)
        default: scroll.appearance = nil
        }
        (textView.layoutManager as? EditorLayoutManager)?.github = previewing
    }

    @objc func togglePreview(_ sender: Any?) {
        guard previewing || markdownReady(#selector(togglePreview(_:)), sender) else { return }
        previewing.toggle()
        applyLook()
        restyle()
        textView.setNeedsDisplay(textView.visibleRect)
    }

    @objc func refresh() {
        layoutText()
        restyle()
        if editingCell == nil { followCaretIntoTable() }
        updateMarkdownButton()
    }

    private func layoutText() {
        let size = textSize
        let w = scroll.contentSize.width
        let container = textView.textContainer!
        if Prefs.wrap {
            scroll.hasHorizontalScroller = false
            textView.isHorizontallyResizable = false
            let column = size * 46
            let inset = max(32, (w - column) / 2)
            textView.textContainerInset = NSSize(width: inset, height: 28)
            container.widthTracksTextView = true
            textView.setFrameSize(NSSize(width: w, height: textView.frame.height))
            container.containerSize = NSSize(width: max(50, w - 2 * inset), height: 1e7)
        } else {
            scroll.hasHorizontalScroller = true
            textView.isHorizontallyResizable = true
            textView.textContainerInset = NSSize(width: 32, height: 28)
            container.widthTracksTextView = false
            container.containerSize = NSSize(width: 1e7, height: 1e7)
        }
    }

    func restyle() {
        guard !textView.hasMarkedText(), let storage = textView.textStorage else { return }
        let size = textSize
        let sel = textView.selectedRange()
        if Prefs.showMarkdown, mdDocument?.isMarkdown ?? true {
            // View > Show Markdown: the raw text, one fixed-width font and size, every mark shown, nothing drawn.
            storage.setAttributes([
                .font: NSFont.monospacedSystemFont(ofSize: size * 0.9, weight: .regular),
                .foregroundColor: previewing ? GitHubLook.text : NSColor.labelColor,
                .paragraphStyle: MarkdownStyler.paragraph(size: size),
            ], range: NSRange(location: 0, length: storage.length))
        } else if mdDocument?.isMarkdown ?? true {
            let cw = textView.textContainer?.containerSize.width ?? 600
            let maxW = cw > 5000 ? 600 : cw
            MarkdownStyler(storage: storage, size: size, selection: sel,
                           baseURL: mdDocument?.fileURL?.deletingLastPathComponent(), maxImageWidth: maxW,
                           maxTableChars: tableMaxChars, showMarkdown: Prefs.showMarkdown, editingCell: editingCell,
                           github: previewing).run()
        } else {
            storage.setAttributes([
                .font: NSFont.systemFont(ofSize: size),
                .foregroundColor: NSColor.labelColor,
                .paragraphStyle: MarkdownStyler.paragraph(size: size),
            ], range: NSRange(location: 0, length: storage.length))
        }
        textView.typingAttributes = [
            .font: Prefs.showMarkdown && (mdDocument?.isMarkdown ?? true)
                ? NSFont.monospacedSystemFont(ofSize: size * 0.9, weight: .regular) : NSFont.systemFont(ofSize: size),
            .foregroundColor: previewing ? GitHubLook.text : NSColor.labelColor,
            .paragraphStyle: MarkdownStyler.paragraph(size: size),
        ]
        lastActive = (storage.string as NSString).lineRange(for: sel)
        // A table drawn as a grid hides its Markdown, so spelling marks on that text would show as stray dots.
        if let lm = textView.layoutManager {
            storage.enumerateAttribute(.uphoraHidden, in: NSRange(location: 0, length: storage.length), options: []) { v, r, _ in
                if v != nil { lm.removeTemporaryAttribute(.spellingState, forCharacterRange: r) }
            }
        }
        (textView as? EditorTextView)?.markdownMode = (mdDocument?.isMarkdown ?? true) && !Prefs.showMarkdown
        (textView.layoutManager as? EditorLayoutManager)?.editingCell = editingCell
        positionCellEditor()
        updateToolbarKind()
        window?.invalidateCursorRects(for: textView)
        updateStyleUI()
    }

    func textDidChange(_ notification: Notification) {
        if notification.object as AnyObject? === cellEditor {
            cellTextChanged()
            return
        }
        if !cellSyncing { endCellRun() }
        // Undo and Redo put back exact text. Auto-formatting must not edit on top of them.
        let um = textView.undoManager
        if !(um?.isUndoing ?? false), !(um?.isRedoing ?? false) { realignTable() }
        restyle()
        mdDocument?.scheduleAutosave()
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        if notification.object as AnyObject? === cellEditor {
            syncCaretToCell()
            return
        }
        guard mdDocument?.isMarkdown ?? true else { return }
        let sel = textView.selectedRange()
        let active = (textView.string as NSString).lineRange(for: sel)
        if active != lastActive { restyle() }
        followCaretIntoTable()
    }

    func undoManager(for view: NSTextView) -> UndoManager? { document?.undoManager }

    @objc func applySpelling() {
        for tv in [textView, cellEditor].compactMap({ $0 }) {
            tv.isContinuousSpellCheckingEnabled = Prefs.spellWhileTyping
            tv.isGrammarCheckingEnabled = Prefs.grammar
            tv.isAutomaticSpellingCorrectionEnabled = Prefs.autocorrect
        }
    }

    // Code blocks, inline code and tables drawn as a grid are not spell checked.
    func textView(_ view: NSTextView, shouldSetSpellingState value: Int, range: NSRange) -> Int {
        guard value != 0, let s = view.textStorage else { return value }
        let r = NSIntersectionRange(range, NSRange(location: 0, length: s.length))
        var code = false
        for key in [NSAttributedString.Key.uphoraCode, .uphoraHidden] {
            s.enumerateAttribute(key, in: r, options: []) { v, _, stop in
                if v != nil { code = true; stop.pointee = true }
            }
        }
        return code ? 0 : value
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation, NSMenuDelegate {

    /// Right-click on a tab: adds Rename, Save, Duplicate, Copy Path and Open Containing Folder under the macOS tab items, for the clicked tab.
    private func addTabMenuItems(_ menu: NSMenu?) {
        guard let menu = menu,
              let tabItem = menu.items.first(where: { $0.action == #selector(NSWindow.moveTabToNewWindow(_:)) }),
              let w = tabItem.target as? NSWindow,
              !menu.items.contains(where: { $0.action == #selector(copyTabPath(_:)) }) else { return }
        menu.addItem(.separator())
        addTabFileItems(to: menu, window: w)
    }

    private func addTabFileItems(to menu: NSMenu, window w: NSWindow) {
        let url = (w.windowController?.document as? NSDocument)?.fileURL
        for (title, action) in [("Rename…", #selector(renameTab(_:))), ("Save", #selector(saveTab(_:))), ("Duplicate", #selector(duplicateTab(_:)))] {
            let i = NSMenuItem(title: title, action: action, keyEquivalent: "")
            i.target = self
            i.representedObject = w
            menu.addItem(i)
        }
        menu.addItem(.separator())
        for (title, action) in [("Copy Path", #selector(copyTabPath(_:))), ("Open Containing Folder", #selector(openTabFolder(_:)))] {
            let i = NSMenuItem(title: title, action: url == nil ? nil : action, keyEquivalent: "")
            i.target = self
            i.representedObject = url
            menu.addItem(i)
        }
    }

    /// With a single tab macOS shows no menu on the tab bar, so Uphora shows the same file items itself.
    private func singleTabMenu(_ event: NSEvent) -> NSEvent? {
        guard let w = event.window, w.windowController is EditorController, (w.tabbedWindows?.count ?? 1) <= 1,
              let frame = w.contentView?.superview else { return event }
        var v = frame.hitTest(frame.convert(event.locationInWindow, from: nil))
        while let view = v, !NSStringFromClass(type(of: view)).contains("TabBar") { v = view.superview }
        guard let bar = v else { return event }
        let menu = NSMenu()
        addTabFileItems(to: menu, window: w)
        NSMenu.popUpContextMenu(menu, with: event, for: bar)
        return nil
    }

    /// Tab menu file actions bring the clicked tab to the front first, so the name box or sheet opens on it.
    private func frontDocument(_ sender: NSMenuItem) -> NSDocument? {
        guard let w = sender.representedObject as? NSWindow else { return nil }
        w.makeKeyAndOrderFront(nil)
        return w.windowController?.document as? NSDocument
    }
    @objc func renameTab(_ sender: NSMenuItem) { frontDocument(sender)?.rename(sender) }
    @objc func saveTab(_ sender: NSMenuItem) { frontDocument(sender)?.save(sender) }
    @objc func duplicateTab(_ sender: NSMenuItem) { frontDocument(sender)?.duplicate(sender) }

    @objc func copyTabPath(_ sender: NSMenuItem) {
        guard let url = sender.representedObject as? URL else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(url.path, forType: .string)
    }

    @objc func openTabFolder(_ sender: NSMenuItem) {
        guard let url = sender.representedObject as? URL else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    /// View > GitHub View Appearance: Auto follows macOS, Light and Dark stay fixed. The tag picks the stored name.
    @objc func chooseAppearance(_ sender: NSMenuItem) {
        Themes.current = Themes.builtIn[sender.tag]
        NotificationCenter.default.post(name: .themeChanged, object: nil)
    }

    private var restored = false

    func applicationWillFinishLaunching(_ notification: Notification) {
        buildMenu()
        NotificationCenter.default.addObserver(forName: NSMenu.didBeginTrackingNotification, object: nil, queue: .main) { [weak self] n in
            self?.addTabMenuItems(n.object as? NSMenu)
        }
        NSEvent.addLocalMonitorForEvents(matching: .rightMouseDown) { [weak self] e in self?.singleTabMenu(e) ?? e }
        restored = Session.start()
    }

    func applicationShouldOpenUntitledFile(_ sender: NSApplication) -> Bool { !restored }
    func applicationWillTerminate(_ notification: Notification) { Session.cleanExit() }
    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }

    @objc func setReloadMode(_ sender: NSMenuItem) {
        Prefs.reloadMode = [Prefs.ReloadMode.ask, .always, .never][sender.tag]
    }
    @objc func setReopenMode(_ sender: NSMenuItem) {
        Session.mode = [Session.Mode.ask, .always, .never][sender.tag]
    }

    @objc func toggleWrap(_ sender: Any?) { Prefs.wrap.toggle() }
    @objc func toggleCodeColors(_ sender: Any?) { Prefs.codeColors.toggle() }
    @objc func toggleClickLinks(_ sender: Any?) { Prefs.clickOpensLinks.toggle() }
    @objc func toggleAutosave(_ sender: Any?) { Prefs.autosave.toggle() }
    @objc func toggleQuitOnLastClose(_ sender: Any?) { Prefs.quitOnLastClose.toggle() }
    @objc func toggleMarkdownInText(_ sender: Any?) { Prefs.markdownInText.toggle() }
    @objc func toggleTabs(_ sender: Any?) {
        Prefs.tabs.toggle()
        for d in NSDocumentController.shared.documents {
            for wc in d.windowControllers {
                guard let w = wc.window else { continue }
                w.tabbingMode = Prefs.tabs ? .preferred : .automatic
                (wc as? EditorController)?.showTabBar()
            }
        }
    }

    @objc func showAbout(_ sender: Any?) {
        let credits = NSMutableAttributedString()
        let center = NSMutableParagraphStyle()
        center.alignment = .center
        let base: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.labelColor,
                                                   .paragraphStyle: center]
        func text(_ s: String) { credits.append(NSAttributedString(string: s, attributes: base)) }
        func link(_ s: String, _ url: String) {
            var a = base
            a[.link] = URL(string: url)
            credits.append(NSAttributedString(string: s, attributes: a))
        }
        text("A free Markdown and text editor for Mac.\nMade by ")
        link("woz.lol", Links.site)
        text("\n\n")
        link("Source Code", Links.repo)
        text("  ·  ")
        link("Report an Issue", Links.issues)
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func openSite(_ sender: Any?) { NSWorkspace.shared.open(URL(string: Links.site)!) }
    @objc func openHelp(_ sender: Any?) { NSWorkspace.shared.open(URL(string: Links.help)!) }
    @objc func openIssues(_ sender: Any?) { NSWorkspace.shared.open(URL(string: Links.issues)!) }
    @objc func bigger(_ sender: Any?) { Prefs.size += 1 }
    @objc func smaller(_ sender: Any?) { Prefs.size -= 1 }
    @objc func actualSize(_ sender: Any?) { Prefs.size = 17 }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        if item.action == #selector(toggleWrap(_:)) { item.state = Prefs.wrap ? .on : .off }
        if item.action == #selector(toggleCodeColors(_:)) { item.state = Prefs.codeColors ? .on : .off }
        if item.action == #selector(chooseAppearance(_:)) {
            let i = Themes.builtIn.firstIndex(of: Themes.current) ?? 0
            item.state = item.tag == i ? .on : .off
        }
        if item.action == #selector(setReloadMode(_:)) {
            item.state = [Prefs.ReloadMode.ask, .always, .never][item.tag] == Prefs.reloadMode ? .on : .off
        }
        if item.action == #selector(setReopenMode(_:)) {
            item.state = [Session.Mode.ask, .always, .never][item.tag] == Session.mode ? .on : .off
        }
        if item.action == #selector(toggleTabs(_:)) { item.state = Prefs.tabs ? .on : .off }
        if item.action == #selector(toggleMarkdownInText(_:)) { item.state = Prefs.markdownInText ? .on : .off }
        if item.action == #selector(toggleQuitOnLastClose(_:)) { item.state = Prefs.quitOnLastClose ? .on : .off }
        if item.action == #selector(toggleAutosave(_:)) { item.state = Prefs.autosave ? .on : .off }
        if item.action == #selector(toggleClickLinks(_:)) { item.state = Prefs.clickOpensLinks ? .on : .off }
        return true
    }

    private func add(_ menu: NSMenu, _ title: String, _ action: Selector?, _ key: String = "",
                     _ mods: NSEvent.ModifierFlags = .command, target: AnyObject? = nil, tag: Int = 0) {
        let i = NSMenuItem(title: title, action: action, keyEquivalent: key)
        i.keyEquivalentModifierMask = mods
        i.target = target
        i.tag = tag
        menu.addItem(i)
    }

    private var ownRecent: NSMenuItem?

    private func dropOwnRecent(_ file: NSMenu) {
        guard let own = ownRecent, file.items.contains(where: { $0 !== own && $0.title == own.title }) else { return }
        ownRecent = nil
        file.removeItem(own)
    }

    private func submenu(_ main: NSMenu, _ title: String) -> NSMenu {
        let m = NSMenu(title: title)
        let i = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        i.submenu = m
        main.addItem(i)
        return m
    }

    private func buildMenu() {
        let main = NSMenu()

        let app = submenu(main, "Uphora")
        add(app, "About Uphora", #selector(showAbout(_:)), target: self)
        app.addItem(.separator())
        add(app, "Hide Uphora", #selector(NSApplication.hide(_:)), "h")
        add(app, "Hide Others", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option])
        add(app, "Show All", #selector(NSApplication.unhideAllApplications(_:)))
        app.addItem(.separator())
        add(app, "Quit Uphora", #selector(NSApplication.terminate(_:)), "q")

        let file = submenu(main, "File")
        add(file, "New", #selector(NSDocumentController.newDocument(_:)), "n")
        add(file, "New Tab", #selector(NSResponder.newWindowForTab(_:)), "t")
        add(file, "Open…", #selector(NSDocumentController.openDocument(_:)), "o")
        let recent = submenu(file, "Open Recent")
        add(recent, "Clear Menu", #selector(NSDocumentController.clearRecentDocuments(_:)))
        ownRecent = file.items.last
        // Newer macOS adds its own Open Recent, with an icon. Then ours goes, so the menu shows one.
        NotificationCenter.default.addObserver(forName: NSMenu.didAddItemNotification, object: file, queue: .main) { [weak self] _ in
            self?.dropOwnRecent(file)
        }
        DispatchQueue.main.async { [weak self] in self?.dropOwnRecent(file) }
        file.addItem(.separator())
        add(file, "Close", #selector(NSWindow.performClose(_:)), "w")
        add(file, "Save", #selector(NSDocument.save(_:)), "s")
        add(file, "Save As…", #selector(NSDocument.saveAs(_:)), "S", [.command, .shift])
        add(file, "Duplicate", #selector(NSDocument.duplicate(_:)), "S", [.command, .shift, .option])
        add(file, "Revert to Saved", #selector(NSDocument.revertToSaved(_:)))
        add(file, "Autosave", #selector(toggleAutosave(_:)), "", target: self)
        let reload = submenu(file, "Reload Changed Files")
        add(reload, "Ask", #selector(setReloadMode(_:)), "", target: self, tag: 0)
        add(reload, "Always", #selector(setReloadMode(_:)), "", target: self, tag: 1)
        add(reload, "Never", #selector(setReloadMode(_:)), "", target: self, tag: 2)
        add(file, "Quit When Last Window Closes", #selector(toggleQuitOnLastClose(_:)), "", target: self)
        file.addItem(.separator())
        add(file, "Page Setup…", #selector(NSDocument.runPageLayout(_:)), "P", [.command, .shift])
        add(file, "Print…", #selector(NSDocument.printDocument(_:)), "p")

        let edit = submenu(main, "Edit")
        add(edit, "Undo", Selector(("undo:")), "z")
        add(edit, "Redo", Selector(("redo:")), "Z", [.command, .shift])
        edit.addItem(.separator())
        add(edit, "Cut", #selector(NSText.cut(_:)), "x")
        add(edit, "Copy", #selector(NSText.copy(_:)), "c")
        add(edit, "Paste", #selector(NSText.paste(_:)), "v")
        add(edit, "Select All", #selector(NSText.selectAll(_:)), "a")
        edit.addItem(.separator())
        let find = Selector(("performTextFinderAction:"))
        add(edit, "Find…", find, "f", tag: 1)
        add(edit, "Find and Replace…", find, "f", [.command, .option], tag: 12)
        add(edit, "Find Next", find, "g", tag: 2)
        add(edit, "Find Previous", find, "G", [.command, .shift], tag: 3)
        edit.addItem(.separator())
        let spell = submenu(edit, "Spelling and Grammar")
        add(spell, "Show Spelling and Grammar", #selector(NSText.showGuessPanel(_:)), ":")
        add(spell, "Check Document Now", #selector(NSText.checkSpelling(_:)), ";")
        spell.addItem(.separator())
        add(spell, "Check Spelling While Typing", #selector(NSTextView.toggleContinuousSpellChecking(_:)))
        add(spell, "Check Grammar With Spelling", #selector(NSTextView.toggleGrammarChecking(_:)))
        add(spell, "Correct Spelling Automatically", #selector(NSTextView.toggleAutomaticSpellingCorrection(_:)))

        let view = submenu(main, "View")
        add(view, "Show Tab Bar", #selector(NSWindow.toggleTabBar(_:)))
        add(view, "Show All Tabs", #selector(NSWindow.toggleTabOverview(_:)), "\\", [.command, .shift])
        view.addItem(.separator())
        add(view, "Show Markdown", #selector(EditorController.toggleShowMarkdown(_:)), "M", [.command, .shift])
        add(view, "Word Wrap", #selector(toggleWrap(_:)), "w", [.command, .option], target: self)
        add(view, "Code Colors", #selector(toggleCodeColors(_:)), "", target: self)
        add(view, "Markdown Styling in Text Files", #selector(toggleMarkdownInText(_:)), "", target: self)
        add(view, "Click Opens Links", #selector(toggleClickLinks(_:)), "", target: self)
        add(view, "GitHub View", #selector(EditorController.togglePreview(_:)), "p", [.command, .option])
        let looks = submenu(view, "GitHub View Appearance")
        add(looks, "Auto", #selector(chooseAppearance(_:)), "", target: self, tag: 0)
        add(looks, "Light", #selector(chooseAppearance(_:)), "", target: self, tag: 1)
        add(looks, "Dark", #selector(chooseAppearance(_:)), "", target: self, tag: 2)
        view.addItem(.separator())
        add(view, "Bigger Text", #selector(bigger(_:)), "+", target: self)
        add(view, "Smaller Text", #selector(smaller(_:)), "-", target: self)
        add(view, "Actual Size", #selector(actualSize(_:)), "0", target: self)

        let fmt = submenu(main, "Format")
        add(fmt, "Bold", #selector(EditorController.fmtBold(_:)), "b")
        add(fmt, "Italic", #selector(EditorController.fmtItalic(_:)), "i")
        add(fmt, "Strikethrough", #selector(EditorController.fmtStrike(_:)), "x", [.command, .shift])
        add(fmt, "Inline Code", #selector(EditorController.fmtCode(_:)), "e")
        add(fmt, "Link", #selector(EditorController.fmtLink(_:)), "k")
        fmt.addItem(.separator())
        add(fmt, "Normal Text", #selector(EditorController.fmtHeading(_:)), "0", [.command, .option], tag: 0)
        for n in 1...6 {
            add(fmt, "Heading \(n)", #selector(EditorController.fmtHeading(_:)), "\(n)", [.command, .option], tag: n)
        }
        fmt.addItem(.separator())
        add(fmt, "Bulleted List", #selector(EditorController.fmtBullet(_:)), "8", [.command, .shift])
        add(fmt, "Numbered List", #selector(EditorController.fmtNumber(_:)), "7", [.command, .shift])
        add(fmt, "Task List", #selector(EditorController.fmtTask(_:)), "9", [.command, .shift])
        add(fmt, "Quote", #selector(EditorController.fmtQuote(_:)), "q", [.command, .option])
        add(fmt, "Code Block", #selector(EditorController.fmtCodeBlock(_:)), "c", [.command, .option])
        add(fmt, "Horizontal Rule", #selector(EditorController.fmtRule(_:)), "-", [.command, .option])

        fmt.addItem(.separator())
        add(fmt, "Insert Table", #selector(EditorController.fmtTable(_:)), "t", [.command, .option])
        add(fmt, "Insert Image…", #selector(EditorController.fmtImage(_:)), "i", [.command, .option])
        let tbl = submenu(fmt, "Table")
        add(tbl, "Add Row Above", #selector(EditorController.tblRowAbove(_:)))
        add(tbl, "Add Row Below", #selector(EditorController.tblRowBelow(_:)))
        add(tbl, "Delete Row", #selector(EditorController.tblDeleteRow(_:)))
        tbl.addItem(.separator())
        add(tbl, "Add Column Left", #selector(EditorController.tblColLeft(_:)))
        add(tbl, "Add Column Right", #selector(EditorController.tblColRight(_:)))
        add(tbl, "Delete Column", #selector(EditorController.tblDeleteCol(_:)))
        tbl.addItem(.separator())
        add(tbl, "Align Column Left", #selector(EditorController.tblAlignLeft(_:)))
        add(tbl, "Align Column Center", #selector(EditorController.tblAlignCenter(_:)))
        add(tbl, "Align Column Right", #selector(EditorController.tblAlignRight(_:)))
        add(tbl, "Clear Column Alignment", #selector(EditorController.tblAlignNone(_:)))
        tbl.addItem(.separator())
        add(tbl, "Delete Table", #selector(EditorController.tblDelete(_:)))
        tbl.addItem(.separator())
        add(tbl, "Enter Moves Down a Cell", #selector(EditorController.toggleEnterMovesDown(_:)))

        let window = submenu(main, "Window")
        add(window, "Minimize", #selector(NSWindow.performMiniaturize(_:)), "m")
        add(window, "Zoom", #selector(NSWindow.performZoom(_:)))
        window.addItem(.separator())
        window.addItem(.separator())
        add(window, "Show Previous Tab", #selector(NSWindow.selectPreviousTab(_:)), "\t", [.control, .shift])
        add(window, "Show Next Tab", #selector(NSWindow.selectNextTab(_:)), "\t", .control)
        add(window, "Move Tab to New Window", #selector(NSWindow.moveTabToNewWindow(_:)))
        add(window, "Merge All Windows", #selector(NSWindow.mergeAllWindows(_:)))
        window.addItem(.separator())
        add(window, "Open Files in Tabs", #selector(toggleTabs(_:)), "", target: self)
        let reopen = submenu(window, "Reopen Files")
        add(reopen, "Ask When Quitting", #selector(setReopenMode(_:)), "", target: self, tag: 0)
        add(reopen, "Always", #selector(setReopenMode(_:)), "", target: self, tag: 1)
        add(reopen, "Never", #selector(setReopenMode(_:)), "", target: self, tag: 2)
        window.addItem(.separator())
        add(window, "Bring All to Front", #selector(NSApplication.arrangeInFront(_:)))
        NSApp.windowsMenu = window

        let help = submenu(main, "Help")
        add(help, "Uphora Help", #selector(openHelp(_:)), "?", target: self)
        add(help, "Report an Issue", #selector(openIssues(_:)), target: self)
        help.addItem(.separator())
        add(help, "woz.lol", #selector(openSite(_:)), target: self)
        NSApp.helpMenu = help

        NSApp.mainMenu = main
    }
}
