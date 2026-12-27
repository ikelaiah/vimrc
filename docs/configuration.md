## Recommended Profiles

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
