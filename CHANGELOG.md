# Changelog

## 1.5

- Code blocks show as one rounded box in the normal look too, like in GitHub View.
- The File menu shows one Open Recent, the macOS one.

## 1.4

- GitHub View is now the editor itself with GitHub's look, so you keep typing in it. View > GitHub View Appearance: Auto, Light or Dark. Text size, link underlines and colors match github.com. The read-only page and custom CSS themes are gone.
- Code colors like GitHub in code blocks with a language, in both looks. View > Code Colors turns them off.
- A code block ends only at a matching bare fence, like on GitHub. A fence line with a language inside a block no longer flips the rest of the file.
- The toolbar's table button holds Insert Table at the top and the table tools below it, in one menu.
- Hidden marks such as link addresses and ** no longer leave a gap in the text.
- New app icon: faint lines of text on the white beam.
- Tables stay drawn while you type in them. Click a cell and type: long text wraps inside the cell and the row grows. Tab, Shift-Tab, Enter and the arrow keys move between cells and out of the table. Shift-Return, Command-Return and Option-Return start a new line in a cell. Format > Table > Enter Moves Down a Cell, on by default, makes Enter start a new line in the cell when turned off. Esc leaves the table.
- View > Show Markdown (Shift-Cmd-M), also the # toolbar button: the raw text in one fixed-width font, every mark shown, nothing styled. The choice is remembered.
- Spell check while typing, with the standard macOS underline. Right-click a word for suggestions, Ignore Spelling and Learn Spelling. Code and inline code are skipped.
- Edit > Spelling and Grammar: Show Spelling and Grammar, Check Document Now, Check Spelling While Typing, Check Grammar With Spelling and Correct Spelling Automatically. The switches are remembered.
- Right-click a tab for Rename, Save and Duplicate, for the file in that tab, also when the window has only one tab.

## 1.2

- Right-click a tab for Copy Path and Open Containing Folder, for the file in that tab.
- Table cells no longer drop their last line of text at some text sizes.

## 1.1

- Saving works like other Mac editors. The file changes only when you Save, and closing with unsaved changes asks first.
- Save As and Duplicate make a copy and leave the original file as it was on disk.
- File > Autosave saves a named file one second after you stop typing. It is off by default.
- When another app changes an open file, Uphora asks whether to reload it. File > Reload Changed Files sets Ask, Always or Never, and Remember My Choice in the question sets it too. A window with unsaved typing keeps it.
- Tabs. New and opened files join the front window as tabs, with New Tab (Cmd-T), the + button, Ctrl-Tab, Move Tab to New Window and Merge All Windows. The tab bar always shows, so a window can be dragged onto it to become a tab. Window > Open Files in Tabs turns this off.
- Reopen your files. Quitting with two or more files open asks whether to reopen them next time. Window > Reopen Files sets Ask When Quitting, Always or Never. After a force quit, crash or restart they come back in the same windows and tabs.
- Closing the last window quits Uphora and asks about reopening its files. File > Quit When Last Window Closes turns this off.
- Formatting in a plain text file offers to save it as a Markdown file next to it, opens that in the same tab and applies the formatting. View > Markdown Styling in Text Files styles text files in place instead.
- Drop text files on the tab bar to open them as new tabs.
- Undo and Redo restore the exact text after table, list and format actions. Fixed a table mix-up and a crash when undoing table changes.
- Typing right after a Save now marks the window as edited.
- Open Recent, Page Setup, Print and Bring All to Front.
- Help menu and an About window with links to the source code, issues and woz.lol.
- Files that open as Mac Roman text are saved back as Mac Roman.
- Installer disk image with drag to Applications.

## 1.0

- First release. Live Markdown styling, toolbar and Format menu, lists, tables, images, checkboxes, links, GitHub View with themes, word wrap and text size.
