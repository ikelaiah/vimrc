# Configuration

See [startup profiles and filetype preferences](profiles.md) for named
presets. The individual settings below also work without a named profile.

## Recommended settings

Use the default profile first. Add one of these snippets near the top of your installed `.vimrc` only when your environment needs it.

### Default / Modern-Editor Feel

No changes needed.

- auto session restore/save is enabled
- deep `:find` support is enabled
- backup, swap, undo, and session files are centralized under Vim's runtime directory
- clipboard is explicit through `Space y` and `Space p`

### Large Repository

Use this when `Space ff`, `:find`, or broad searches feel too slow in a large tree:

```vim
let g:corporate_safe_deep_find = 0
let g:corporate_safe_search_glob = 'src/**/*'
let g:corporate_safe_legacy_glob = 'src/**/*'
```

Keep the globs narrow at first, then broaden them when the result set is manageable.

### Sensitive Folder / Minimal Local State

Use this when project content should not be copied into Vim-managed backup, swap, undo, session, or viminfo/shada files:

```vim
let g:corporate_safe_no_local_state = 1
```

This also disables auto sessions for that Vim configuration.

### Explicit Clipboard Sharing

The default mappings keep system clipboard access intentional:

```text
Space y
Space p
```

If you want normal yanks and puts to use the system clipboard automatically, opt in:

```vim
let g:corporate_safe_auto_clipboard = 1
```

### Keyboard timing

Set `let g:corporate_safe_timeoutlen = 600` near the top to wait 600 ms for
a second key. The default is 900 ms. Shorter waits speed up `Space q` and
`Space c`, but leave less time to finish `Space qq` or `Space co`.

## Theme Behavior

The configuration prefers **Gruvbox** if available.

```vim
colorscheme gruvbox
```

If Gruvbox is unavailable, Vim falls back to:

```vim
colorscheme desert
```
The default file glob is configurable:

```vim
let g:corporate_safe_search_glob = 'src/**/*'
```

Deep `:find` support is enabled by default through `set path+=**`. Disable it for very large repositories:

```vim
let g:corporate_safe_deep_find = 0
```
Large-file mode disables syntax, folds, wrap, and whitespace markers for files larger than 2 MiB. To change or disable that threshold:

```vim
let g:corporate_safe_large_file_bytes = 5242880
" Alternatively, disable the threshold
" let g:corporate_safe_large_file_bytes = 0
```

[Back to the overview](../README.md)

## Code investigation

See [investigation settings](investigation.md#settings-and-privacy) for
the analysis glob, cache, call depth and history controls.

## Large project search and profiling

Keep deep find enabled and replace the unrestricted recursive path with
a comma-separated Vim path. Limit interactive searches independently.

```vim
let g:corporate_safe_find_path = 'src/**,tests/**'
let g:corporate_safe_search_limit = 500
```

The path is appended to Vim's normal lookup locations. Turning deep find
off skips this addition. The limit applies to `Space g` and `Space fw`.
Vim requests one extra match to detect truncation and labels partial results.
Zero (the default) is unlimited. Narrow globs still matter for rare matches.
Legacy scans use their own glob and remain complete.

From the checkout root, run `bash tests/profile.sh` to record Vim's startup
log in a fresh temporary home and time a 100-file definition lookup. The
script verifies the result count. Compare repeated runs on the same machine
and Vim build. Inspect the `sourcing .vimrc` line in the log for startup cost.

## Option naming and defaults

Use `g:corporate_safe_` followed by a descriptive lowercase name with
underscores. Set options before the configuration starts. Boolean options
take 1 for enabled and 0 for disabled. Names from v1.9 remain valid.

| Option suffix | Default | Meaning |
| --- | --- | --- |
| profile | default | Startup preset |
| filetypes | {} | Per-filetype editing preferences |
| auto_sessions | 1 | Restore and save folder sessions |
| no_local_state | 0 | Suppress configured recovery and history files |
| auto_clipboard | 0 | Share ordinary yanks and puts when supported |
| truecolor | Detected | Override RGB selection |
| timeoutlen | 900 | Mapping timeout in milliseconds |
| large_file_bytes | 2097152 | Large-file threshold, 0 disables it |
| deep_find | 1 | Extend Vim's lookup path |
| find_path | `**` | Recursive path added by deep find |
| search_glob | `**/*` | Project search scope |
| legacy_glob | search_glob | Code investigation scope |
| picker_batch_size | 0 (large profile 200) | Files per request in the default picker, 0 for a full scan |
| picker_limit | 0 (large profile 2000) | Total file picker cap, 0 for unlimited |
| picker_exclude | [] | Exact directory names to skip |
| picker_glob | `**/*` | File picker and project summary scope |
| search_history_limit | 20 | Successful searches kept in memory |
| search_context_lines | 3 | Lines on each side of a match |
| search_case_sensitive | 0 | Exact case for literal search when enabled |
| replace_max_total_bytes | 16777216 | Maximum combined input snapshots per preview |
| replace_max_files | 100 | Maximum matching files |
| replace_max_matches | 1000 | Maximum replacements in a plan |
| replace_max_bytes | 2097152 | Maximum bytes per input or output file |
| search_limit | 0 | Interactive match limit, 0 means unlimited |

The version and Git command ownership globals are internal metadata.
