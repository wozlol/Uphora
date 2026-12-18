import AppKit

/// Formatting in a plain text file: the buttons look gray but still answer a click.
/// A click offers to save the text as a Markdown file next to it, opens that file in the same place,
/// closes the text file quietly, then runs the button on the Markdown file.
extension EditorController {
    /// True when the action can run here. Otherwise asks, and after a yes runs the action on the new .md file.
    func markdownReady(_ action: Selector, _ sender: Any?) -> Bool {
        guard let doc = mdDocument, !doc.isMarkdown else { return true }
        guard let win = window, let url = doc.fileURL else { return true }
        let mdURL = Self.freeMarkdownURL(for: url)
        let a = NSAlert()
        a.messageText = "Save as a Markdown File?"
        a.informativeText = "Formatting works in Markdown files. Uphora will save \u{201C}\(url.lastPathComponent)\u{201D} where it is, make \u{201C}\(mdURL.lastPathComponent)\u{201D} next to it with the same text, and open it here."
        a.addButton(withTitle: "Save as Markdown")
        a.addButton(withTitle: "Cancel")
        a.beginSheetModal(for: win) { [weak self] r in
            guard let self else { return }
            guard r == .alertFirstButtonReturn else {
                self.updateStyleUI()
                return
            }
            self.convertToMarkdown(doc, from: url, to: mdURL) { new in
                new?.perform(action, with: sender)
            }
        }
        return false
    }

    /// notes.md, or notes 2.md, notes 3.md when that name is taken.
    static func freeMarkdownURL(for url: URL) -> URL {
        let dir = url.deletingLastPathComponent()
        let base = url.deletingPathExtension().lastPathComponent
        var candidate = dir.appendingPathComponent(base + ".md")
        var n = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = dir.appendingPathComponent("\(base) \(n).md")
            n += 1
        }
        return candidate
    }

    private func convertToMarkdown(_ doc: MDDocument, from url: URL, to mdURL: URL,
                                   then: @escaping (EditorController?) -> Void) {
        let finish = { [weak self] in
            guard let self, let host = self.window else { return then(nil) }
            let text = self.textView.string
            let sel = self.textView.selectedRange()
            let dc = NSDocumentController.shared
            do {
                try Data(text.utf8).write(to: mdURL, options: .withoutOverwriting)
                let type = try dc.typeForContents(of: mdURL)
                let new = try dc.makeDocument(withContentsOf: mdURL, ofType: type)
                dc.addDocument(new)
                dc.noteNewRecentDocument(new)
                new.makeWindowControllers()
                guard let nc = new.windowControllers.first as? EditorController, let nw = nc.window else { return then(nil) }
                nw.tabbingMode = .automatic
                nw.setFrame(host.frame, display: false)
                host.addTabbedWindow(nw, ordered: .above)
                nw.makeKeyAndOrderFront(nil)
                let len = (nc.textView.string as NSString).length
                nc.textView.setSelectedRange(NSRange(location: min(sel.location, len),
                                                     length: min(sel.length, len - min(sel.location, len))))
                nc.textView.scrollRangeToVisible(nc.textView.selectedRange())
                nw.makeFirstResponder(nc.textView)
                doc.close()
                then(nc)
            } catch {
                host.presentError(error)
                then(nil)
            }
        }
        if doc.isDocumentEdited {
            // Keep the text file's latest text where it was.
            doc.save(to: url, ofType: doc.fileType ?? "public.plain-text", for: .saveOperation) { err in
                if let err {
                    self.window?.presentError(err)
                    then(nil)
                } else {
                    finish()
                }
            }
        } else {
            finish()
        }
    }
}
