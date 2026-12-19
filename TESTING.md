# Release Test Checklist

Run on the installed app from the disk image, not the build folder. Mark each line before a release.

| Area | Check |
|---|---|
| Install | Disk image opens with the arrow picture. Drag to Applications works. First open shows no warning (notarized builds) |
| About | Uphora > About Uphora shows the right version. woz.lol, Source Code and Report an Issue links open |
| Help | Help > Uphora Help, Report an Issue and woz.lol open the right pages |
| New and open | Cmd-N, Cmd-O, Open Recent, double-click a .md and a .txt in Finder, drag a file onto the Dock icon |
| Tabs on | Second file opens as a tab. Cmd-T and the + button add a tab. Ctrl-Tab and Ctrl-Shift-Tab switch. Cmd-W closes one tab. Drag a tab out and back. Move Tab to New Window, Merge All Windows, Show All Tabs |
| Drag to merge | Drag a tab out to its own window, then drag that window by its title bar onto the other window's tab bar. It becomes a tab again |
| Reopen | Quit with 3 files in 2 windows. The question appears. Reopen Next Time brings back the same windows and tabs. Don't Reopen starts empty. Cancel keeps Uphora open. Force quit from the Apple menu, open Uphora, files come back |
| Close last window | Red button on the last window with 3 tabs asks to reopen, then quits. Cmd-W on one of 3 tabs closes only that tab. With File > Quit When Last Window Closes off, Uphora stays open |
| Drop on tab bar | Drag 2 .md files from Finder onto the tab bar. Both open as tabs. A picture dropped there does nothing |
| Text to Markdown | In a .txt, select a word and click Bold. The question appears. Cancel changes nothing. Save as Markdown makes the .md next to it, opens it in the same tab with the word bold, closes the .txt. Cmd-S saves the .md. With the .md name taken it makes "name 2.md" |
| Text files | View > Markdown Styling in Text Files on: .txt buttons work in place and styling shows. Off again: plain |
| Tabs off | Window > Open Files in Tabs off. Files open in their own windows. Cmd-T still makes a tab. Setting stays after quitting |
| Save | Edit, wait, check the file on disk is unchanged. Cmd-S saves. Window dot clears |
| Save As and Duplicate | Edit a file, Duplicate, close the original with Don't Save, reopen it unchanged. Same with Save As |
| Close and quit | Closing an edited tab asks first. Quitting with edited files asks first. Cancel keeps everything |
| Autosave | File > Autosave on. Edit a named file, wait 2 seconds, file on disk updated. Untitled file is not saved. Setting stays after quitting |
| Revert | Revert to Saved after edits brings back the file on disk |
| Undo | Type, bold, heading, list, table edits, then Cmd-Z back to the start and Shift-Cmd-Z forward to the end. Text matches each step |
| Print | Cmd-P shows the document in the print preview |
| Markdown | Lists, tables, images, checkboxes, links and GitHub View behave as the README says. A link followed by a period shows no gap |
| Text files | A .txt opens plain with no Markdown styling |
| Table Typing | Click a drawn cell and type a long line: the table stays drawn, text wraps in the cell, the row grows. Tab, Shift-Tab, Enter, arrows and Esc move as the README says. Shift-Return and Cmd-Return add a line in the cell. Enter Moves Down a Cell off: Enter adds a line in the cell. Cmd-Z undoes one run of typing in one step. Arrow down from the line above enters the table. The table button's tools and Bold act on the cell being typed in. The table button menu starts with Insert Table |
| Show Markdown | Shift-Cmd-M and the # button: raw text in one fixed-width font, no heading sizes, colors or drawn tables, checkboxes do not toggle on click. Off again: tables drawn. The toolbar button and menu check match |
| GitHub View | Eye button: GitHub colors, heading lines, quote bars, one rounded code box, typing still works. Appearance Auto, Light and Dark each work and stay after quitting. Normal look follows macOS |
| Code Colors | A ```swift block shows GitHub's code colors in both looks. View > Code Colors off: one color. A ```python line inside a ```no-highlight block stays code |
| Spelling | Misspelled words in a newly opened file show the standard red dotted underline. Right-click one: suggestions, Ignore Spelling and Learn Spelling work. Code, inline code and drawn tables show no marks. Edit > Spelling and Grammar switches work and stay after quitting |
| Tab menu | Right-click a tab that is not selected: Rename renames that file, Save saves it, Duplicate copies it. On an untitled tab, Rename and Save ask for a name and place |
| Light and dark | Switch macOS appearance with a window open |
