# Uphora

![Uphora editing a table and code in GitHub View](screenshots/uphora-github-view.png)

A small, free WYSIWYG Markdown editor for Mac. Headings, tables, checkboxes and links show styled as you type, the way GitHub shows them. It is made for notes, docs and READMEs, not for code. Open source, no dependencies, Swift and AppKit only.

Uphora is in beta. Please [report bugs](https://github.com/wozlol/Uphora/issues) you find.

**[Download the latest version](https://github.com/wozlol/Uphora/releases/latest)** · [What's New](CHANGELOG.md) · [Report an Issue](https://github.com/wozlol/Uphora/issues) · [Uphora on woz.lol](https://woz.lol/uphora/)

<img src="screenshots/uphora-github-view-light.png" alt="A Markdown plan with a table in GitHub View, light" width="49%"> <img src="screenshots/uphora-tables-dark.png" alt="A Markdown guide with tables in the normal look, dark" width="49%">

| Feature | How |
|---|---|
| Live Markdown styling | Headings, bold, italic, strikethrough, inline code, code blocks, links, quotes, lists, rules. Marker characters hide until the caret is on that line and leave no gap |
| Toolbar and Format menu | Style popup (Normal, Heading 1-6), Bold, Italic, Strikethrough, Inline Code, Link, Bulleted, Numbered and Task lists, Quote, Code Block, Rule |
| Shortcuts | Bold Cmd-B, Italic Cmd-I, Strikethrough Shift-Cmd-X, Code Cmd-E, Link Cmd-K, Normal Opt-Cmd-0, Heading 1-6 Opt-Cmd-1 to 6, Bullets Shift-Cmd-8, Numbers Shift-Cmd-7, Tasks Shift-Cmd-9, Quote Opt-Cmd-Q, Code Block Opt-Cmd-C, Rule Opt-Cmd-- |
| Lists and quotes | Enter continues the item, numbers count up. Enter on an empty item ends the list or quote. Backspace on an empty item clears it. Tab and Shift-Tab indent and outdent list items |
| Tables | Table button in the toolbar > Insert Table, or Opt-Cmd-T. Columns stay aligned as you type. Tab and Shift-Tab move between cells, Tab in the last cell adds a row, Enter moves down, Enter on an empty last row leaves the table. The same table button or Format > Table: add or delete rows and columns, align a column left, center or right, delete the table. Opening a file tidies its tables so the grid lines up. Tables are drawn like a GitHub table, also while you type in them. Click a cell and type, long text wraps inside the cell. Arrow keys move between cells and out of the table. Shift-Return, Command-Return and Option-Return start a new line in a cell. Format > Table > Enter Moves Down a Cell is on by default, off makes Enter start a new line in the cell too. Esc leaves the table |
| Images | Format > Insert Image, or type `![alt](path)` on its own line. The picture shows under the line. Local paths (relative to the file) and web addresses work |
| Checkboxes and links | Click a `[ ]` to check it. Click a link to open it (View > Click Opens Links turns this off, Command-click always works). Web addresses open in the browser, `#heading` links jump to that heading, and links to other files open them. Web addresses are links by themselves. Paste a web address over selected text to make a link |
| Show Markdown | View > Show Markdown (Shift-Cmd-M) or the # button in the toolbar shows the raw text: one fixed-width font and size, every Markdown mark, nothing styled or drawn. Switch it off for the styled editor. The choice is remembered |
| GitHub View | Eye button in the toolbar, or View > GitHub View (Opt-Cmd-P) gives the editor GitHub's look while you keep typing: GitHub's colors, text and heading sizes, underlined links, the line under big headings, quote bars, code boxes and tables. Everything else works the same as in the normal look. Press it again for the normal look. View > GitHub View Appearance picks Auto (follows macOS), Light or Dark, and the choice is remembered. The normal look always follows macOS |
| Code Colors | Code blocks with a language, such as ```` ```swift ````, get GitHub's code colors in both looks. View > Code Colors turns them off. On by default |
| Word wrap | View > Word Wrap, Opt-Cmd-W |
| Text size | View > Bigger Text, Smaller Text, Actual Size (Cmd + - 0) |
| Files | .md and .markdown get styling and the toolbar. .txt and other text files stay plain and their formatting buttons look gray. Clicking one offers to save the text as a Markdown file next to it (notes.txt makes notes.md), opens that in the same tab and runs the button. The .txt file is saved where it was and closed. View > Markdown Styling in Text Files styles text files in place instead |
| Tabs | New files and opened files join the front window as tabs. File > New Tab (Cmd-T) or the + in the tab bar. Ctrl-Tab and Ctrl-Shift-Tab switch tabs, Window > Move Tab to New Window and Merge All Windows work as in other Mac apps. The tab bar always shows, so you can drag another window onto it to make it a tab. Right-click a tab for Rename, Save, Duplicate, Copy Path and Open Containing Folder. Window > Open Files in Tabs turns this off so each file gets its own window |
| Spelling | Misspelled words get the standard macOS underline as you type. Right-click one for suggestions, Ignore Spelling and Learn Spelling. Code and inline code are not checked. Edit > Spelling and Grammar has Check Document Now, Check Spelling While Typing, Check Grammar With Spelling and Correct Spelling Automatically. Correct Spelling Automatically follows the macOS keyboard setting until you change it here |
| Reopen | Quitting with two or more files open asks whether to reopen them next time, in the same windows and tabs. Window > Reopen Files sets Ask When Quitting, Always or Never. After a force quit, crash or restart they always come back |
| Saving | The file changes only when you Save (Cmd-S). Save As (Shift-Cmd-S) and Duplicate (Opt-Shift-Cmd-S) make a copy and leave the original as it was on disk. Closing or quitting with unsaved changes asks first. Closing the last window quits Uphora (File > Quit When Last Window Closes turns this off). File > Autosave (off by default) saves a named file one second after you stop typing. When another app changes an open file, Uphora asks whether to reload it (File > Reload Changed Files: Ask, Always or Never) |
| Undo | Every edit, format, list and table action is one Undo step. Undo and Redo restore the exact text |

## Install

1. Download `Uphora-<version>.dmg` from the [latest release](https://github.com/wozlol/Uphora/releases/latest) and double-click it.
2. Drag Uphora onto the Applications folder in the window that opens.
3. Open Uphora from your Applications folder.

Or install with [Homebrew](https://brew.sh):

```sh
brew tap wozlol/tap
brew trust wozlol/tap
brew install --cask wozlol/tap/uphora
```

The trust line is needed on Homebrew 7 and newer, once.

If macOS says it cannot verify the app, that build was not notarized by Apple. Click Done, open System Settings > Privacy & Security, click Open Anyway next to the Uphora message, then enter your password and click Open. After that it opens normally.

Needs an Apple silicon Mac (M1 or newer) and macOS 12 or newer.

## Privacy

Uphora collects nothing and has no accounts, ads or tracking. It only goes online to show a picture from a web address written in your document, or when you click a link.

## Feedback

Bug reports and ideas are welcome in [Issues](https://github.com/wozlol/Uphora/issues). See [CONTRIBUTING.md](CONTRIBUTING.md) to help with code.

## Build

| Task | Command |
|---|---|
| Build the app | `./build.sh`, output `build/Uphora.app`. Needs Xcode command line tools |
| Build the installer | `./release.sh`, output `build/Uphora-<version>.dmg`. Signs and notarizes when a Developer ID Application certificate and the `uphora-notary` notarytool profile are present |
| Update Homebrew | After each GitHub release, set `version` and `sha256` in `Casks/uphora.rb` in [wozlol/homebrew-tap](https://github.com/wozlol/homebrew-tap) |
| Version | `CFBundleShortVersionString` in `Info.plist` |
| Icon | `icon/make_icon.swift` |

Third-party files in `Resources`: highlight.js 11.9.0 (BSD-3-Clause). Code colors follow its GitHub light and dark themes.
