# Keyboard reference

## Sidebar File Explorer

Toggle the sidebar file explorer:

```text
Space e
```

This uses Vim's built-in **netrw** in sidebar mode (`Lexplore`). Press `Space e` again from any buffer to close the existing sidebar.

Features:

- left sidebar
- tree view
- quick file navigation
- opens at the original project directory from `vim .`
- no plugins required

---

## Navigation

Leader key: `Space`

Open the in-editor shortcut cheatsheet:

```text
Space ?
```

---

### Quickfix Workflow

Quickfix is the shared result list for this configuration. Learn it once and it applies to project search, word search, legacy outlines, symbol flow, TODO markers, hotspot scans, and Git changed files.

| Action | Shortcut |
| ------ | -------- |
| Next result | `]q` |
| Previous result | `[q` |
| Toggle results | `Space qq` |
| Open results | `Space co` |
| Close results | `Space cc` |
| Open results only when non-empty | `Space cw` |
| Newer result list | `Space cn` |
| Older result list | `Space cp` |

Quickfix titles identify the current workflow, such as `Project search: ...`, `Git changed files`, `Legacy outline`, or `TODO markers`.

---

### Files

| Action           | Shortcut      |
| ---------------- | ------------- |
| Open file        | `Space ff`    |
| Open recent file | `Space fr`    |
| Sidebar explorer | `Space e`     |
| Switch last file | `Space Space` |
| Local cwd to current file directory | `Space cd` |

---

### Project Search

| Action                   | Shortcut   |
| ------------------------ | ---------- |
| Search project           | `Space g`  |
| Search word under cursor | `Space fw` |
| Next result              | `]q`       |
| Previous result          | `[q`       |
| Toggle results           | `Space qq` |
| Open results             | `Space co` |
| Close results            | `Space cc` |
| Open results if non-empty | `Space cw` |
| Newer quickfix list      | `Space cn` |
| Older quickfix list      | `Space cp` |

Example:

```vim
:vimgrep /TODO/ **/*.py
```

`Space g` prompts for a search term and file glob, runs `vimgrep`, and opens the quickfix list automatically. Use `**/*` for everything, `**/*.py` for Python, or a narrower glob such as `app/**/*.js`.

`Space fw` searches the word under the cursor and also prompts for the file glob.
For literal searches, match previews, history and replacement, see the
[search and replace guide](search.md).

### Buffers

| Action          | Shortcut   |
| --------------- | ---------- |
| List and jump to buffer | `Space bb` |
| Next buffer     | `Space bn` |
| Previous buffer | `Space bp` |
| Close buffer    | `Space bd` |

`Space bb` opens the buffer picker. The current buffer has a percent sign
and modified buffers have a plus sign. Select with Enter. For the previous
manual workflow, run `:ls` followed by `:b` and a number or name.

## Interactive lists

Use `Space a` for the command palette and `Space Pd` for project actions.
Press `f` and type a few letters in order, then Enter to filter. Use `r`
to reset, `/` for a Vim pattern, Enter to select or `q` to close.
Vim builds without matchfuzzy use case-insensitive subsequence matching.

In `Space ?` help, press `s` to search across topics. Selecting a result
opens the relevant help page. It never invokes the shortcut.

`Space :` shows distinct entries from the last 100 Vim commands. History
may contain sensitive text. Enter puts a command on the command line for
review. Edit it, press Esc to cancel or Enter again to run it.

`Space Z` hides line numbers, list characters, cursor line, signs, fold
columns and color columns in this window. Toggle again to restore the
previous settings. Changing buffers ends focus mode. A new split starts
with the original guides. Lowercase `Space z` still toggles wrapping.

---

### Windows

| Action                  | Shortcut       |
| ----------------------- | -------------- |
| Move left               | `Ctrl h`       |
| Move down               | `Ctrl j`       |
| Move up                 | `Ctrl k`       |
| Move right              | `Ctrl l`       |
| Cycle to next window    | `Ctrl w w`     |
| Split horizontally      | `Space -`      |
| Split vertically        | `Space \`      |
| Equalise all windows    | `Space =`      |
| Close current split     | `Space c`      |
| Keep only current split | `Space o`      |

Resize windows:

```text
Space ← → ↑ ↓
```

---

### Save / Quit

| Action                        | Shortcut  |
| ----------------------------- | --------- |
| Save                          | `Space w` |
| Quit (prompts if unsaved)     | `Space q` |
| Save & quit                   | `Space x` |

---

## Sessions

Sessions save and restore your open buffers, window layout, tabs, and folds on a per-project basis. Each working directory gets its own session file, so `vim .` inside different folders restores different layouts.

| Action          | Shortcut   |
| --------------- | ---------- |
| Save session    | `Space ss` |
| Restore session | `Space sr` |
| Delete session  | `Space sd` |

**Space sd** pauses auto-save for this launch until you save with `Space ss`. Sessions do not preserve unsaved text.

**Auto-save / auto-restore:** When Vim is opened with no file arguments, or with a single directory argument such as `vim .`, Vim restores the session for that directory on startup and saves back to that same directory-specific session on exit.

Auto sessions are enabled by default to keep folder opens feeling like VS Code. To opt out, set this near the top of `.vimrc`:

```vim
let g:corporate_safe_auto_sessions = 0
```

Auto sessions are also disabled when `g:corporate_safe_no_local_state = 1`.

**Terminal safety:** Auto-save wipes terminal buffers before the session file is written, so a broken `:terminal` can never poison the saved project session. Manual `Space ss` refuses to save while terminal buffers are open; quit Vim normally instead and the auto-save path will strip them safely.

**Safe restore:** The following buffer types are automatically discarded on restore:

- Terminal buffers (`term://`) — stuck terminals can never block startup
- netrw explorer buffers — avoids broken internal tree state errors
- Quickfix / location list windows
- Scratch buffers (help, man pages, previews)
- Files that no longer exist on disk
## Editing Quality of Life

Open shortcut help:

```text
Space ?
```

Clear search highlight:

```text
Space /
```

Toggle wrap:

```text
Space z
```

Trim trailing whitespace in the current buffer:

```text
Space tw
```

Toggle relative line numbers:

```text
Space rn
```

Whitespace markers are off by default. Toggle them when you need to inspect tabs, trailing spaces, or non-breaking spaces:

```text
Space l
```

Trailing whitespace markers are visible when whitespace markers are enabled, but whitespace is not automatically removed on save.

Yanked text is briefly highlighted when the running Vim supports `TextYankPost`, `matchaddpos()`, and timers.

When Vim has clipboard support, `Space y` yanks to the system clipboard and `Space p` pastes from it. Normal yanks stay in Vim registers by default. To restore automatic system clipboard integration, opt in explicitly:

```vim
let g:corporate_safe_auto_clipboard = 1
```

Opening a new line with `o` does not automatically continue comment leaders.

Project-controlled modelines and local `.vimrc` / `.exrc` loading are disabled by default.

[Back to the overview](../README.md)

## Configuration and editing

- `Space ev` opens your active vimrc and `Space sv` sources it again.
  Restart Vim for startup-only changes.
- `Y` copies through the end of the line. Visual `<` and `>` retain the selection.
- Press Space followed by an arrow to resize a split.
- [Git shortcuts](git-workflow.md) and [code navigation](legacy-navigation.md)
  have separate guides.
