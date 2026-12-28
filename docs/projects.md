# Project navigation

Start Vim in a project with `vim .`. Press Esc before using the shortcuts.
Use uppercase P for projects. Lowercase `Space p` still pastes where supported.

| Shortcut | Command | Action |
| --- | --- | --- |
| `Space P?` | | Show help |
| `Space Pf` | `:CorporateSafeFiles` | Browse files under the startup root |
| `Space Ps` | `:CorporateSafeProjectSummary` | Count readable files by extension |
| `Space Pr` | `:CorporateSafeRecentProjects` | Browse previously saved project roots |
| `Space fm` | `:CorporateSafeBookmarks` | Show project marks |
| `Space fl` | `:CorporateSafeLocations` | Show this window's jump list for the project |

Press `Space Pd` to see the project root and choose a project action.
Use `f` to narrow any project list. For example, type `expy` and press
Enter to match `example.py`. Press `r` to show all entries again.

## Pick a file

Press `Space Pf`, type `/example` and press Enter to search the list.
Use n and N to move between matches, then Enter to open the selected file
in the list's split. Press q to dismiss the list without opening anything.
The picker leaves quickfix history intact.

File lists and summaries run on demand. They use Vim's wildcard expansion
and ignore rules. The default `**/*` skips hidden entries on Unix.
For large projects set a narrower pattern near the top of your vimrc.

```vim
let g:corporate_safe_picker_glob = 'src/**/*.py'
```

## Return to another project

Press `Space Pr` and select a saved project to browse its files. Opening a
file leaves your working directory and active project session unchanged.
To restore another layout, start Vim in that project's directory.

The list uses the last save time and root path recorded in session files
saved with v1.9.0 or later. Older sessions appear after you save them again.
Deleting a session removes its entry. Minimal local-state mode disables the
list. Listing projects never sources a session file.

## Mark a location

Press m then uppercase A to bookmark a line. Use B through Z for more
marks. Reusing a letter replaces its old location across projects.
Remove one with `:delmarks A`. The list filters Vim's global marks by project.
Viminfo controls persistence. Jump history uses Vim's built-in window jump
list, so ordinary line movements do not create entries.

[Back to the overview](../README.md)
