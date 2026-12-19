import AppKit

/// The text box laid over a drawn table cell while typing in it. The table stays drawn, and each change is written back
/// to the cell's Markdown at once.
final class CellTextView: NSTextView {
    // Shift-Return and Command-Return always start a new line in the cell, whatever Enter Moves Down a Cell is set to.
    override func keyDown(with event: NSEvent) {
        if [36, 76].contains(event.keyCode), !event.modifierFlags.intersection([.shift, .command]).isEmpty {
            insertText("\n", replacementRange: selectedRange())
            return
        }
        super.keyDown(with: event)
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if window?.firstResponder === self, [36, 76].contains(event.keyCode), event.modifierFlags.contains(.command) {
            insertText("\n", replacementRange: selectedRange())
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}

extension EditorController {
    /// Tables are drawn and typed in through the cell text box. Off in View > Show Markdown and in plain text files.
    var tablesDrawn: Bool { !Prefs.showMarkdown && (mdDocument?.isMarkdown ?? true) }

    func tableBlock(at loc: Int) -> TableBlock? {
        Table.find(in: text).first { $0.lines[0].location == loc }
    }

    /// A drawn table and where it is, in the coordinates of the text view.
    func drawnTable(at loc: Int) -> (TableRef, NSRect)? {
        guard let storage = textView.textStorage, loc < storage.length,
              let lm = textView.layoutManager as? EditorLayoutManager else { return nil }
        let line = text.lineRange(for: NSRange(location: loc, length: 0))
        var r = NSRange()
        guard let ref = storage.attribute(.uphoraTableBlock, at: loc, longestEffectiveRange: &r, in: line) as? TableRef else { return nil }
        lm.ensureLayout(forCharacterRange: r)
        guard let rect = lm.tableRect(ref, range: r, origin: textView.textContainerOrigin) else { return nil }
        return (ref, rect)
    }

    // MARK: opening and closing

    /// A click on a drawn cell. The point is inside the cell's text area.
    func openCell(_ cell: CellAddress, at pt: NSPoint) {
        var index = 0
        if let (ref, _) = drawnTable(at: cell.table), cell.row < ref.cells.count, cell.col < ref.layout.colWidths.count {
            let st = NSTextStorage(attributedString: ref.cells[cell.row][cell.col])
            let lm = NSLayoutManager()
            let tc = NSTextContainer(size: NSSize(width: ref.layout.colWidths[cell.col] - 2 * TableLayout.hPad, height: 1e6))
            tc.lineFragmentPadding = 0
            lm.addTextContainer(tc)
            st.addLayoutManager(lm)
            if st.length > 0 {
                var f: CGFloat = 0
                let i = lm.characterIndex(for: NSPoint(x: max(0, pt.x), y: max(0, pt.y)), in: tc, fractionOfDistanceBetweenInsertionPoints: &f)
                index = min(st.length, f > 0.5 ? i + 1 : i)
            }
        }
        editCell(cell, select: NSRange(location: index, length: 0), focus: true)
    }

    /// Shows the text box over a cell with the given selection, in characters of the cell's text.
    func editCell(_ cell: CellAddress, select: NSRange, focus: Bool) {
        guard tablesDrawn, let b = tableBlock(at: cell.table) else { return }
        let m = Table.parse(b, text: text)
        guard cell.row < m.rows.count, cell.col < m.cols else { return }
        if editingCell != cell { endCellRun() }
        editingCell = cell
        let ed = cellEditor ?? makeCellEditor()
        if ed.superview !== textView { textView.addSubview(ed) }
        ed.string = Table.cellText(m.rows[cell.row][cell.col])
        let len = (ed.string as NSString).length
        let start = min(select.location, len)
        ed.setSelectedRange(NSRange(location: start, length: min(select.length, len - start)))
        styleCellEditor()
        restyle()
        textView.setNeedsDisplay(textView.visibleRect)
        if focus { window?.makeFirstResponder(ed) }
        syncCaretToCell()
        textView.scrollToVisible(ed.frame.insetBy(dx: -8, dy: -12))
    }

    func closeCell() {
        guard editingCell != nil || cellEditor?.superview != nil else { return }
        endCellRun()
        let hadFocus = window?.firstResponder === cellEditor
        cellEditor?.removeFromSuperview()
        editingCell = nil
        (textView.layoutManager as? EditorLayoutManager)?.editingCell = nil
        if hadFocus { window?.makeFirstResponder(textView) }
        restyle()
        textView.setNeedsDisplay(textView.visibleRect)
    }

    private func makeCellEditor() -> CellTextView {
        let ed = CellTextView(frame: NSRect(x: 0, y: 0, width: 100, height: 20))
        ed.textContainerInset = .zero
        ed.textContainer?.lineFragmentPadding = 0
        ed.textContainer?.widthTracksTextView = false
        ed.textContainer?.containerSize = NSSize(width: 100, height: 1e6)
        ed.isRichText = false
        ed.importsGraphics = false
        ed.allowsUndo = false
        ed.drawsBackground = false
        ed.isVerticallyResizable = false
        ed.isHorizontallyResizable = false
        ed.focusRingType = .none
        ed.usesFindBar = false
        ed.isAutomaticQuoteSubstitutionEnabled = false
        ed.isAutomaticDashSubstitutionEnabled = false
        ed.isAutomaticTextReplacementEnabled = false
        ed.isAutomaticLinkDetectionEnabled = false
        ed.isContinuousSpellCheckingEnabled = Prefs.spellWhileTyping
        ed.isGrammarCheckingEnabled = Prefs.grammar
        ed.isAutomaticSpellingCorrectionEnabled = Prefs.autocorrect
        ed.delegate = self
        cellEditor = ed
        return ed
    }

    /// Puts the text box exactly over its cell. Called after every restyle, since typing can make the row taller.
    func positionCellEditor() {
        guard let cell = editingCell, let ed = cellEditor else { return }
        guard tablesDrawn, let (ref, rect) = drawnTable(at: cell.table),
              cell.row < ref.layout.rowHeights.count, cell.col < ref.layout.colWidths.count else {
            closeCell()
            return
        }
        let L = ref.layout
        let x = rect.minX + L.colWidths.prefix(cell.col).reduce(0, +) + TableLayout.hPad
        let y = rect.minY + L.rowHeights.prefix(cell.row).reduce(0, +) + TableLayout.vPad
        let w = L.colWidths[cell.col] - 2 * TableLayout.hPad
        ed.frame = NSRect(x: x, y: y, width: w, height: L.rowHeights[cell.row] - TableLayout.vPad)
        ed.textContainer?.containerSize = NSSize(width: w, height: 1e6)
    }

    /// The cell's text gets the same look as the drawn cell, with its Markdown marks shown.
    func styleCellEditor() {
        guard let ed = cellEditor, let cell = editingCell, let st = ed.textStorage, !ed.hasMarkedText(),
              let b = tableBlock(at: cell.table) else { return }
        let aligns = Table.parse(b, text: text).aligns
        let styled = MarkdownStyler.cell(ed.string, size: textSize, header: cell.row == 0,
                                         align: cell.col < aligns.count ? aligns[cell.col] : .none, active: true, github: previewing)
        st.beginEditing()
        styled.enumerateAttributes(in: NSRange(location: 0, length: styled.length), options: []) { a, r, _ in st.setAttributes(a, range: r) }
        st.endEditing()
        let p = styled.length > 0 ? styled.attribute(.paragraphStyle, at: 0, effectiveRange: nil) : nil
        let size = textSize
        ed.typingAttributes = [
            .font: cell.row == 0 ? NSFont.boldSystemFont(ofSize: size) : NSFont.systemFont(ofSize: size),
            .foregroundColor: previewing ? GitHubLook.text : NSColor.labelColor,
            .paragraphStyle: p ?? MarkdownStyler.paragraph(size: size),
        ]
    }

    // MARK: keeping the cell and its Markdown in step

    /// Where a cell's text starts in the Markdown, and how many characters of Markdown a number of typed characters is.
    private func cellSource(_ cell: CellAddress, in b: TableBlock) -> (start: Int, raw: String)? {
        let li = cell.row == 0 ? 0 : cell.row + 1
        guard li < b.lines.count else { return nil }
        let lr = b.lines[li]
        let line = text.substring(with: lr) as NSString
        let cells = Table.splitCells(line)
        guard cell.col < cells.count else { return nil }
        let cr = cells[cell.col]
        var lead = 0
        while lead < cr.length, [32, 9].contains(line.character(at: cr.location + lead)) { lead += 1 }
        let raw = line.substring(with: NSRange(location: cr.location + lead, length: cr.length - lead))
        return (lr.location + cr.location + lead, raw)
    }

    /// Moves the caret in the Markdown to match the text box, so the table tools and the format buttons act on this cell.
    func syncCaretToCell() {
        guard let ed = cellEditor, let cell = editingCell, let b = tableBlock(at: cell.table),
              let (start, raw) = cellSource(cell, in: b) else { return }
        let typed = ed.string as NSString
        let sel = ed.selectedRange()
        func src(_ i: Int) -> Int {
            min((raw as NSString).length, (Table.cellMarkdown(typed.substring(to: min(i, typed.length))) as NSString).length)
        }
        let a = src(sel.location)
        let e = src(NSMaxRange(sel))
        cellSyncing = true
        textView.setSelectedRange(NSRange(location: start + a, length: e - a))
        cellSyncing = false
    }

    /// The caret moved in the Markdown, by Find, Undo, the table tools or the arrow keys. Inside a drawn table the text box follows it.
    func followCaretIntoTable() {
        guard !cellSyncing else { return }
        guard tablesDrawn else {
            if editingCell != nil { closeCell() }
            return
        }
        let sel = textView.selectedRange()
        let t = text
        guard let b = Table.find(in: t).first(where: { sel.location >= $0.range.location && NSMaxRange(sel) <= NSMaxRange($0.range) }),
              let (li, cc) = Table.caretCell(b, text: t, at: sel.location) else {
            if editingCell != nil { closeCell() }
            return
        }
        let row = cc?.row ?? (b.lines.count > 2 ? 1 : 0)
        let col = cc?.col ?? 0
        let cell = CellAddress(table: b.lines[0].location, row: row, col: col)
        var select = NSRange(location: 0, length: 0)
        if li != 1, let c = cc, let (_, raw) = cellSource(cell, in: b) {
            let r = raw as NSString
            func typed(_ o: Int) -> Int { (Table.cellText(r.substring(to: min(o, r.length))) as NSString).length }
            let a = typed(c.offset)
            var e = a
            if sel.length > 0, let (_, ce) = Table.caretCell(b, text: t, at: NSMaxRange(sel)), let end = ce, end.row == row, end.col == col {
                e = typed(end.offset)
            }
            select = NSRange(location: a, length: max(0, e - a))
        }
        let focus = window?.firstResponder === textView || window?.firstResponder === cellEditor
        editCell(cell, select: select, focus: focus)
    }

    /// Typing in the text box: the cell's Markdown is rewritten at once. One run of typing in one cell is one Undo step.
    func cellTextChanged() {
        guard let ed = cellEditor, let cell = editingCell, !ed.hasMarkedText(), let b = tableBlock(at: cell.table) else { return }
        styleCellEditor()
        var m = Table.parse(b, text: text)
        guard cell.row < m.rows.count, cell.col < m.cols else { return }
        m.rows[cell.row][cell.col] = Table.cellMarkdown(ed.string)
        let new = Table.render(m, maxChars: tableMaxChars).text
        let old = text.substring(with: b.range)
        guard new != old else { return }
        if cellRunStart == nil {
            cellRunStart = old
            let loc = cell.table
            textView.undoManager?.registerUndo(withTarget: self) { $0.restoreTable(at: loc, to: old) }
            textView.undoManager?.setActionName("Typing")
        }
        writeTable(b.range, new)
        syncCaretToCell()
    }

    /// Ends the current run of typing in a cell. The next change starts a new Undo step.
    func endCellRun() { cellRunStart = nil }

    private func writeTable(_ range: NSRange, _ new: String) {
        let um = textView.undoManager
        um?.disableUndoRegistration()
        cellSyncing = true
        formatting = true
        if textView.shouldChangeText(in: range, replacementString: new) {
            textView.textStorage?.replaceCharacters(in: range, with: new)
            textView.didChangeText()
        }
        formatting = false
        cellSyncing = false
        um?.enableUndoRegistration()
        // A table that gets shorter leaves its old rows painted below it unless the view is redrawn.
        textView.setNeedsDisplay(textView.visibleRect)
    }

    /// Undo and Redo of a run of typing in a cell.
    func restoreTable(at loc: Int, to s: String) {
        endCellRun()
        guard let b = tableBlock(at: loc) else { return }
        let cur = text.substring(with: b.range)
        textView.undoManager?.registerUndo(withTarget: self) { $0.restoreTable(at: loc, to: cur) }
        writeTable(b.range, s)
        if let cell = editingCell, cell.table == loc {
            let len = (Table.cellText(tableBlock(at: loc).map { Table.parse($0, text: text) }?.rows[safe: cell.row]?[safe: cell.col] ?? "") as NSString).length
            editCell(cell, select: NSRange(location: len, length: 0), focus: window?.firstResponder === cellEditor)
        }
    }

    // MARK: keys in the text box

    func cellCommand(_ sel: Selector) -> Bool {
        guard let ed = cellEditor, let cell = editingCell else { return false }
        let r = ed.selectedRange()
        let len = (ed.string as NSString).length
        switch sel {
        case #selector(NSResponder.insertNewline(_:)):
            guard Prefs.enterMovesDown else {
                ed.insertText("\n", replacementRange: r)
                return true
            }
            endCellRun()
            return tableEnter()
        case #selector(NSResponder.insertTab(_:)):
            endCellRun()
            return tableTab(1)
        case #selector(NSResponder.insertBacktab(_:)):
            endCellRun()
            return tableTab(-1)
        case #selector(NSResponder.insertNewlineIgnoringFieldEditor(_:)), #selector(NSResponder.insertLineBreak(_:)):
            ed.insertText("\n", replacementRange: r)
            return true
        case #selector(NSResponder.cancelOperation(_:)):
            leaveTable(after: true)
            return true
        case #selector(NSResponder.moveUp(_:)):
            guard caretLines(ed).first else { return false }
            moveCell(cell, rows: -1)
            return true
        case #selector(NSResponder.moveDown(_:)):
            guard caretLines(ed).last else { return false }
            moveCell(cell, rows: 1)
            return true
        case #selector(NSResponder.moveLeft(_:)):
            guard r.length == 0, r.location == 0 else { return false }
            moveCell(cell, cols: -1)
            return true
        case #selector(NSResponder.moveRight(_:)):
            guard r.length == 0, r.location == len else { return false }
            moveCell(cell, cols: 1)
            return true
        default:
            return false
        }
    }

    /// Whether the caret is on the first and on the last line of the text box.
    private func caretLines(_ ed: NSTextView) -> (first: Bool, last: Bool) {
        guard let lm = ed.layoutManager, let tc = ed.textContainer else { return (true, true) }
        let s = ed.string as NSString
        guard s.length > 0 else { return (true, true) }
        lm.ensureLayout(for: tc)
        let loc = ed.selectedRange().location
        let frag = loc == s.length && s.character(at: s.length - 1) == 10
            ? lm.extraLineFragmentRect
            : lm.lineFragmentRect(forGlyphAt: lm.glyphIndexForCharacter(at: min(loc, s.length - 1)), effectiveRange: nil)
        let used = lm.usedRect(for: tc).union(lm.extraLineFragmentRect)
        return (frag.minY <= used.minY + 1, frag.maxY >= used.maxY - 1)
    }

    private func moveCell(_ cell: CellAddress, rows d: Int) {
        guard let b = tableBlock(at: cell.table) else { return }
        let m = Table.parse(b, text: text)
        let row = cell.row + d
        guard row >= 0, row < m.rows.count else { return leaveTable(after: d > 0) }
        let len = (Table.cellText(m.rows[row][cell.col]) as NSString).length
        editCell(CellAddress(table: cell.table, row: row, col: cell.col), select: NSRange(location: d < 0 ? len : 0, length: 0), focus: true)
    }

    private func moveCell(_ cell: CellAddress, cols d: Int) {
        guard let b = tableBlock(at: cell.table) else { return }
        let m = Table.parse(b, text: text)
        var row = cell.row
        var col = cell.col + d
        if col < 0 { row -= 1; col = m.cols - 1 }
        if col >= m.cols { row += 1; col = 0 }
        guard row >= 0, row < m.rows.count else { return leaveTable(after: d > 0) }
        let len = (Table.cellText(m.rows[row][col]) as NSString).length
        editCell(CellAddress(table: cell.table, row: row, col: col), select: NSRange(location: d < 0 ? len : 0, length: 0), focus: true)
    }

    /// Leaves the table for the line before or after it. At the very start or end of the file the caret stays in the cell.
    func leaveTable(after: Bool) {
        guard let cell = editingCell, let b = tableBlock(at: cell.table) else { return }
        let end = NSMaxRange(b.range)
        let pos: Int
        if after {
            guard end < text.length else { return }
            pos = end + 1
        } else {
            guard b.range.location > 0 else { return }
            pos = b.range.location - 1
        }
        closeCell()
        window?.makeFirstResponder(textView)
        textView.setSelectedRange(NSRange(location: pos, length: 0))
        textView.scrollRangeToVisible(NSRange(location: pos, length: 0))
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { i >= 0 && i < count ? self[i] : nil }
}
