# Search and replace

Press Esc before using a Normal-mode shortcut. Uppercase keys matter.

## Find text

| Shortcut | Action |
| --- | --- |
| `Space g` | Search with a Vim regular expression |
| `Space fw` | Find the whole word under the cursor |
| `Space rg` | Find literal text, or a selection on one line in Visual mode |
| `Space rs` | Browse the current project search |
| `Space ri` | Count matches by extension and list the ten files with the most hits |
| `Space rh` | Browse recent successful searches |
| `Space rl` | Repeat the latest search |
| `Space r?` | Show search and replacement shortcuts |

For example, press `Space rg`, type `user.name`, press Enter and enter
`src/**/*.js` at the file prompt. Ctrl-U clears the suggested glob.
The dot matches a literal dot. Use `:CorporateSafeLiteral!` to require exact
case. Regular expressions and whole-word searches follow Vim's case settings.

Search uses Vim's current working directory. Check `:pwd` first. Try
`Space rs` after a search, then press `f` to filter, `r` to reset and
`p` for a preview of saved text. Move with j and k. The highlighted
position comes from the search, so rerun it after edits. For files above
the preview limit, open the result directly. Enter opens the match in
the picker window. Use `v`, `s` or `t` for a split or tab. Press q to close.

The picker and statistics read the current quickfix list. If an outline
or Git command replaced it, use `Space cp` or `Space cn` to return to a
project search. A truncated list reports only the matches it contains.
Filtering a picker leaves quickfix and statistics unchanged.

In `Space rh`, press Enter to repeat or `e` to edit the query and glob.
Return to the original working directory before repeating a search.
Use `:CorporateSafeClearSearchHistory` to clear this in-memory list.
Vim's own search register, quickfix history and viminfo are separate.
Avoid searching for secrets if these histories are visible to others.

## Review a replacement

**Replacement uses the startup project root shown in `:CorporateSafeHealth`.**
It scans the relative glob you enter independently of search results, picker
filters and quickfix limits. Use a narrow glob. The scan runs synchronously.

1. Press `Space rr`, enter `customer_id` and press Enter. Alternatively,
   put the cursor on a word and use `Space rw` for whole-word matching.
2. Enter `client_id` and press Enter. An empty replacement means deletion.
   Both commands match exact case and use literal single-line text.
   Characters such as `&`, `\1` and `\=` have no special meaning.
3. Enter a project-relative glob such as `queries/**/*.sql`.
4. Read the minus and plus lines. Each file starts selected. Press Space
   on any line of a file to toggle it, `n` to select none, or `a` for all.
   Press q or Esc to cancel before applying.
5. Press uppercase `A`, review the count and type `APPLY` followed by Enter.
   Any other answer leaves the preview open without applying changes.
6. Review the report. Close it with q, then use `Space bb` to visit the
   changed buffers. Use `:write` in each buffer you want to save or press
   `u` in that buffer to undo its replacement before further edits.

**Applying changes does not save files.** Normal Vim swap and recovery
settings still apply. Sessions do not preserve unsaved edits. A partial
operation leaves earlier changes available for review. After an interruption,
check the file marked interrupted as well as completed files.

The preview skips protected, unsaved, binary, oversized and unreadable files,
symlinks and paths resolving outside the project. A file that differs from
its preview or has new unsaved edits is skipped at apply time. Files with
encoding or line-ending differences may be skipped. If the matching file
or match limit is exceeded, narrow the glob and preview again.

## Settings

These defaults can be overridden in your vimrc. Set the history limit
to zero to disable the additional in-memory list.

```vim
let g:corporate_safe_search_history_limit = 20
let g:corporate_safe_search_context_lines = 3
let g:corporate_safe_search_case_sensitive = 0
let g:corporate_safe_replace_max_total_bytes = 16777216
let g:corporate_safe_replace_max_files = 100
let g:corporate_safe_replace_max_matches = 1000
let g:corporate_safe_replace_max_bytes = 2097152
```

The total budget caps retained input bytes at 16 MiB by default. The diff,
replacement strings and Vim data structures require additional memory.
Exceeding the budget cancels the entire plan. Narrow the glob and retry.

The per-file byte limit applies to each input and proposed output. See
[configuration](configuration.md) for glob and result limits.

## Troubleshooting

- **Location changed** means the line on disk no longer matches the search
  result. Use `Space rl` in the original directory to search again.
- **Skipped file** means the preview or final check found a conflict. Save
  existing work separately, verify the target and encoding, then rerun the
  preview. Mixed line endings and unsupported encodings are skipped.
- **Interrupted** means earlier buffers can contain changes. Read the report,
  inspect the interrupted file and use `Space bb` to review modified buffers.
  Undo each unwanted change with `u` before further edits. Unattempted files
  need a new preview. Never save all buffers blindly.

[Keyboard reference](keyboard.md) · [Back to the overview](../README.md)
