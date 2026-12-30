## What Corporate-Safe Means Here

In this repository, **corporate-safe** means a deliberately small approval footprint:

- no Vim plugins
- no plugin manager
- no package-managed dependencies
- no Python, Node, ripgrep, ctags, or other external helper tools required for startup, editing, search, or sessions
- stock Vim features only
- project-controlled modelines and local vimrc/exrc files disabled by default

The Git workflow commands are optional wrappers around an installed `git` executable. They do not run at startup and are unavailable gracefully when `git` is not on `PATH`.

It does **not** claim formal security certification, company policy approval, or a zero local data footprint. Vim can still create local recovery and history files; those files are documented below.
## Policy Footprint and Recovery

This configuration does not require plugins or external tools, but Vim still creates local recovery and history files. They are kept in central folders instead of being scattered through project directories.

| File type | Git Bash / Linux / macOS | Native Windows Vim | Purpose |
| --------- | ------------------------ | ------------------ | ------- |
| Backups   | `~/.vim/backup/` | `~/vimfiles/backup/` | Last saved file copies |
| Undo      | `~/.vim/undo/` | `~/vimfiles/undo/` | Persistent undo history |
| Swap      | `~/.vim/swap/` | `~/vimfiles/swap/` | Crash recovery for unsaved edits |
| Sessions  | `~/.vim/sessions/` | `~/vimfiles/sessions/` | Per-project window and buffer layout, including the project root for recent projects |
| Viminfo / oldfiles | Vim default under `$HOME` | Vim default under `%USERPROFILE%` | Command history, marks, registers, recent files |

These files can contain source text. Treat those directories as part of your normal development footprint and clear them according to your company's retention rules.

If Vim cannot create or write to one of these directories, startup continues and Vim falls back to its default behavior for the affected feature. Sessions are disabled until the session directory is available.

### Minimal Local-State Mode

For sensitive folders, enable this before the runtime directory section runs:

```vim
let g:corporate_safe_no_local_state = 1
```

This disables Vim-managed backup, write-backup, swap, persistent undo, sessions, and viminfo/shada writes from this configuration. It suppresses netrw directory history. Vim or its runtime may still create an empty directory. Existing files remain on disk.

This mode does not stop files you explicitly write with `:write`, and it cannot control operating-system, terminal, shell, or external editor logging.

A setting in your installed vimrc applies across projects. For one launch use
`vim --cmd 'let g:corporate_safe_no_local_state=1' .` in Bash. This also
disables crash recovery. Inspect the effective settings with `:CorporateSafeHealth`.

[Back to the overview](../README.md)

## Investigation notebook

Notes stay in the Vim process by default. The private profile disables
the notebook. Optional persistence stores plain text findings, absolute
paths, positions and saved file digests outside the project. Review
[storage and deletion](notebook.md#privacy-and-deletion) before enabling it.
Exported Markdown reports may contain sensitive paths or findings and
must be managed separately.
