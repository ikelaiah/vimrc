# Developer profiles and preferences

Start with `default` to keep the existing behaviour. The standalone file
includes all presets. No separate profile files are required. Vim does
not load configuration from the project directory.

## Try a preset

With the configuration installed, start a fresh Vim process from a shell.

```bash
vim --cmd "let g:corporate_safe_profile='terminal'" .
```

For a downloaded file, include `-u ./corporate-safe.vimrc` before the dot.
For a permanent choice, put this line at the very top of your installed
vimrc. Using `get()` lets a one-off command line choice take precedence.

```vim
let g:corporate_safe_profile = get(g:, 'corporate_safe_profile', 'large')
```

If you copied a plain assignment from the v2.5.0 browser, replace it with
the line above. A plain assignment overrides even a private startup request.

Restart Vim. Storage, clipboard and session settings apply during startup.
The profile browser previews setup instructions and never rewrites your
vimrc. Remove the line and restart to return to the default. Keep a copy
of your preferences when upgrading the installed file.

| Shortcut | Command | Purpose |
| --- | --- | --- |
| `Space Up` | `:CorporateSafeProfiles` | Browse presets. Press Enter to see setup and q to close. |
| `Space Us` | `:CorporateSafeSettings` | Check the active profile, overrides and current buffer |
| `Space Ui` | `:CorporateSafeIndent` | Change the current buffer's indentation width |
| `Space U?` | | Open preferences help |

## How the presets work

- **default** keeps existing settings. No changes are required on upgrade.
- **large** disables deep file lookup, caps project search at 500 matches
  and the file picker at 2,000 files, and scans up to 500 files for 2,000
  symbols. The default file picker discovers up to 200 more files per
  request. Press m to continue. Custom globs and symbol scans still expand
  the glob first. [Discovery settings](projects.md#file-discovery-settings)
- **terminal** sets a 1,200 ms mapping timeout and requests terminal colours
  without truecolor. GUI colours are unaffected.
- **private** disables the configured backup, swap, persistent undo, viminfo,
  session and favourite writes. It also disables the extra search and
  investigation histories and automatic clipboard sharing. Explicit
  clipboard commands remain available when supported.

**Private mode disables crash recovery.** Save work deliberately. The mode
does not erase existing files, clear all in-memory Vim history or control
other programs. This is not a sandbox. Check `:CorporateSafeHealth` before
opening sensitive files. An unknown profile warns and uses default settings.

Individual options set before startup override large and terminal defaults.
The private preset enforces its storage, history and clipboard restrictions
even if earlier options request otherwise. To choose a different search
limit, for example, place both lines at the top of your vimrc.

```vim
let g:corporate_safe_profile = get(g:, 'corporate_safe_profile', 'large')
let g:corporate_safe_search_limit = 250
```

## Filetype preferences

Put a dictionary at the top of the installed file. Use the name reported
by `:set filetype?`. These preferences apply after the built-in filetype
rules. Use numbers for all values.

```vim
let g:corporate_safe_filetypes = {
      \ 'python': {'indent': 4, 'expandtab': 1, 'column': 88},
      \ 'javascript': {'indent': 2, 'column': 100},
      \ 'markdown': {'wrap': 1, 'column': 0},
      \ 'go': {'indent': 4, 'expandtab': 0},
      \ }
```

- `indent` accepts 1 through 16. It sets tabstop and shiftwidth together.
  Soft tab width follows the width for spaces and becomes zero for tabs.
- `expandtab` accepts 1 for spaces or 0 for tabs. Keep tabs in Makefiles.
- `wrap` accepts 1 or 0. It changes display wrapping only.
- `column` accepts 1 through 999. Zero hides the guide.

Unknown keys and invalid values are ignored with a warning. Use
`Space Us` to review warnings. Large-file protection can disable wrapping.
For a one-off change, `Space Ui` accepts widths from 1 to 16 and keeps the
current tab policy. It leaves the existing text and other buffers alone.

[All settings](configuration.md) · [Back to overview](../README.md)

## Draft, compare and export

Open a file in the language you want to customise. Press `Space Uc` or
run :CorporateSafeConfigure. Select a row and press Enter. Type a value
and press Enter again. Empty input cancels. Press x to remove an override.
The draft stays in memory when you close the window with q. Restarting
discards it. The editor never changes your active startup profile.

- d or :CorporateSafeDefaults compares the draft with factory settings.
  Inherit means the normal filetype rules apply.
- e or :CorporateSafeExport previews a Vim script. Press s there to save
  a **new** file, or q to close. Saving is an explicit disk write, even
  when private mode is active.
- Outside the editor, use `Space Ud` for comparison and `Space Ue` for export.

The export contains the chosen profile, supported explicit options and
validated filetype preferences for all languages. It omits unrelated Vim
settings, paths, session contents and search history. Keep any hand-written
settings outside the editor's scope. Search and picker limits accept 0
through 99999999. Timeout accepts 1 through 60000 ms. The private profile
locks storage, automatic sessions and clipboard sharing.

Review the snippet and merge the assignments into your personal startup
file before the loader. Replace matching assignments, preserving unrelated
settings. Restart and check :CorporateSafeSettings. With the single-file
installation, put your preferences above the distributed code instead.
