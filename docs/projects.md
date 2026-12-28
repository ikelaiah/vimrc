# Project navigation

Start Vim in a project with `vim .`. Press Esc before using the shortcuts.
Use uppercase P for projects. Lowercase `Space p` still pastes where supported.

| Shortcut | Command | Action |
| --- | --- | --- |
| `Space P?` | | Show help |
| `Space Pf` | `:CorporateSafeFiles` | Browse files under the startup root |
| `Space Pd` | `:CorporateSafeDashboard` | Open the dashboard |
| `Space Pa` | `:CorporateSafeFavourite` | Toggle a favourite |
| `Space Pm` | `:CorporateSafeFavourites` | Browse favourites |
| `Space Pl` | `:CorporateSafeRecentFiles` | Browse recent files |
| `Space Pu` | `:CorporateSafeRefresh` | Rescan the startup project |
| `Space Ps` | `:CorporateSafeProjectSummary` | Count readable files by extension |
| `Space Pr` | `:CorporateSafeRecentProjects` | Browse previously saved project roots |
| `Space fm` | `:CorporateSafeBookmarks` | Show project marks |
| `Space fl` | `:CorporateSafeLocations` | Show this window's jump list for the project |

Press `Space Pd` to see the project root and choose a project action.
Use `f` to narrow any project list. For example, type `expy` and press
Enter to match `example.py`. Press `r` to show all entries again.

Dashboard shortcuts appear beside each action. Use `F` for files, `R`
for recent files, `m` for favourites, `b` for buffers, `s` for search,
`h` for health or `?` for shortcuts. Lowercase `f` and `r` keep their
usual filter and reset functions. Use `c` for a file count on demand.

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

### Preview and open

Press `p` to toggle a read-only preview. Move the cursor to update it.
It shows the first eight lines on disk, up to 500 bytes per line. The
preview skips symlinks, nonregular files, files over 256 KiB and content
with binary control bytes. Unsaved changes appear only in the editor.
Use `v` or `s` to open a vertical or horizontal split from the original
window. Use `t` for a new tab. Esc or `q` dismisses the list and preview.

## Favourites and recent files

Open a saved file under the startup root and press `Space Pa`. In
`Space Pm`, press `d` to remove a favourite. A moved or deleted file
appears as `[missing]`. Remove the old entry and add the new path.

Favourites use a separate per-project `.favourites.json` file in the session
directory. The file contains absolute paths. Set
`let g:corporate_safe_persist_favourites = 0` before startup for memory-only
favourites. This leaves existing files untouched. Minimal local-state mode
and unavailable storage also use memory only. `Space Pl` uses listed files
and Vim's oldfiles history, restricted to this project. Minimal local-state
mode skips oldfiles.

### File discovery settings

These are the defaults. Set overrides before opening the picker.

```vim
let g:corporate_safe_picker_cache_seconds = 30
let g:corporate_safe_picker_exclude = []
let g:corporate_safe_picker_limit = 0
let g:corporate_safe_preview_bytes = 262144
```

One in-memory list is reused until expiry, a file write, or a change to the
root or discovery settings. Set the lifetime to zero to disable reuse.
Use `Space Pu` for an immediate rescan. The first scan uses synchronous
Vim wildcard expansion. Narrow the glob in large trees or interrupt with
Ctrl-C. Exclusions such as `['generated', 'archive']` match directory
names. A positive limit caps displayed files. Both apply after wildcard
expansion, so they do not bound the initial scan. Summaries still count all
readable glob matches. Use `:edit` to access omitted files directly.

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
