# Project navigation

Start Vim in a project with `vim .`. Press Esc before using the shortcuts.
Use uppercase P for projects. Lowercase `Space p` still pastes where supported.

| Shortcut | Command | Action |
| --- | --- | --- |
| `Space P?` | | Show help |
| `Space Pf` | `:CorporateSafeFiles` | Browse files under the startup root |
| `Space Pd` | `:CorporateSafeDashboard` | Open the dashboard |
| `Space Po` | `:CorporateSafeOverview` | Find docs, build files, tests, configuration and possible entry points |
| `Space Pe` | `:CorporateSafeEntryPoints` | Filter for likely starting files by name |
| `Space Pt` | `:CorporateSafeProjectTree` | Browse sorted paths by directory |
| `Space Pa` | `:CorporateSafeFavourite` | Toggle a favourite |
| `Space Pm` | `:CorporateSafeFavourites` | Browse favourites |
| `Space Pl` | `:CorporateSafeRecentFiles` | Browse recent files |
| `Space Pu` | `:CorporateSafeRefresh` | Rescan the startup project |
| `Space Ps` | `:CorporateSafeProjectSummary` | Count readable files by extension |
| `Space Pr` | `:CorporateSafeRecentProjects` | Browse previously saved project roots |
| `Space fm` | `:CorporateSafeBookmarks` | Show project marks |
| `Space fl` | `:CorporateSafeLocations` | Show this window's jump list for the project |

Press `Space Pd` to see the project root and choose a project action.
Press Tab to switch to [common investigation tasks](tasks.md).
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
let g:corporate_safe_picker_batch_size = 0
let g:corporate_safe_preview_bytes = 262144
```

### Incremental discovery

Use the large profile or set `let g:corporate_safe_picker_batch_size = 200`
before opening `Space Pf`. The editor also offers **Picker batch size**.
Values from 1 to 100000 enable batches for the default `**/*` glob. A
positive picker limit caps the total across batches. The large profile
defaults to 200 per request and 2000 total.

- **Partial** means there is more work. Press m to continue. Use f to
  filter the files found so far. Press r to clear that filter. A filter
  with no matches can gain results as you scan more directories.
- **Complete** means the scan exhausted its queue. **Limit reached** means
  it stopped at the total cap. Increase the limit or use :edit directly.
- Close with q to discard a partial scan. Completed and capped lists can
  be reused until expiry, a file write or a change to the root or settings.
  Use `Space Pu` to rescan the startup project after external edits.
  Set the cache lifetime to zero to disable reuse.

The scanner reads directories breadth first. It skips dot names, control
characters, symbolic links and nonregular files. Exclusions such as
`['generated', 'archive']` prune matching directory names before descent.
Standard wildignore directory patterns also prune subtrees. Other patterns
filter filenames and paths. Ordering can differ from Vim's wildcard expansion.

A request reads up to 32 directories and checks up to twice the batch size
in entries (minimum 128). It can return fewer files, including zero.
Vim reads each directory synchronously, so a wide folder or network drive
can still cause a pause. Nothing runs in the background.

Zero batch size, a custom glob or missing readdir/glob2regpat support uses
Vim's full wildcard expansion before filtering and limiting. Interrupt with
Ctrl-C if needed. Summaries still count all readable glob matches.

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

## Learn the layout

![Project overview](../assets/overview.png)

From the dashboard press o, or press `Space Po` in a file. This on-demand
view groups paths by filename and shows the five most frequent extensions.
Entry points are guesses. Press p to preview, Enter to open, f to filter,
m to discover more and q to close. A partial scan can have no matches yet.
This view uses the startup root, picker exclusions and a separate scan
independent of custom file globs. It reads 200 files per request by default
(up to 500 with a configured batch size) and stops at the picker limit
or 5000 files when that limit is zero. No project scripts are executed.

## Follow the evidence

Press `Space Pg` for a guided checklist, or g in the dashboard.
Choose a step with Enter. Use the call and test steps from a source file.
Press `Space Px` or x on the dashboard to inspect imports across
the saved-file index. Press p to preview the source statement or Enter
to open it. Use f to filter by folder or status.

Local means an indexed relative path or matching Python module. Possible
includes basename matches. Ambiguous means several candidates, unresolved
means none. These are textual clues. The scanner recognises one reference
per line in supported languages and cannot model runtime imports. Index
limits, unsupported syntax, skipped files and unsaved changes affect results.

## Exploration workspace

From a source window press `Space Pw` or run :CorporateSafeWorkspace.
Use j and k to select an investigation, then Enter to run it against the
source window. The panel stays open beside the editor at 100 columns or
more. Smaller terminals get a horizontal split. Return with Ctrl-W w or
press `Space Pw` from a file to retarget the panel. Press q inside to close.

Trace an example by opening demo/legacy-app/main.py. Press `Space Pk`
on the call to show_customer. Follow it through the symbols picker and
pin the definition. Select either location in the trail to return.
Press d to remove a pin or run :CorporateSafeClearTrail to clear all pins.
Pins show the [saved file status](notebook.md#check-a-location). Vim checks
the file again before jumping. If it has changed, locate the line manually
and pin it again. Use `Space Pn` to attach a finding, then `Space PN` to
browse your [investigation notebook](notebook.md).

The trail lives only in the current Vim process, shared between tabs.
It uses the investigation history limit (20 by default). Private mode
and a zero history limit disable it. Existing shortcuts and both installation
layouts continue working. The panel opens only when requested.
