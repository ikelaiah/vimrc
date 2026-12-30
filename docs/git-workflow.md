### Optional Git Workflow

[Review staged or unstaged impact](change-review.md) and draft a checklist.

Git support is plugin-free and optional. Vim starts normally without `git`; the mappings below shell out to the installed `git` executable only when invoked.

| Action | Shortcut / command |
| ------ | ------------------ |
| Status | `Space Gs` or `:Git` |
| Changed files in quickfix | `Space Gq` |
| Diff current file | `Space Gd` |
| Staged diff current file | `Space GD` |
| Recent repository log | `Space Gl` |
| Blame current file | `Space Gb` |
| Stage current file | `Space Ga` |
| Stage all changes with confirmation | `Space GA` |
| Unstage current file | `Space Gu` |
| Unstage all changes with confirmation | `Space GU` |
| Commit staged changes with a message prompt | `Space Gc` |
| Push | `Space Gp` |
| Pull fast-forward only | `Space GP` |
| Restore current file from `HEAD` with confirmation | `Space Gr` |
| Run a git command from the repo root | `Space Gg` or `:Git {args}` |

Examples:

```vim
:Git status --short --branch
:Git diff -- README.md
:Git log --oneline --decorate -10
```

Git status, diff, staged diff, log, blame, stage, unstage, commit, and restore output opens in a read-only scratch buffer. Press `q` in that buffer to close it. `Space Gq` loads changed files into the quickfix list so `]q` and `[q` can jump through your current work.

For ad hoc `:Git {args}` commands, shell pipes, redirects, command substitution, and command separators are rejected; use a normal shell for those.

The `Space Gp` and `Space GP` mappings use Vim's normal shell command path so credential prompts and remote output behave like standard `:!git push` / `:!git pull --ff-only` commands.

[Back to the overview](../README.md)

## Working tree safeguards

Save edits before staging. Stage and unstage operate on the disk and index.
`Space Gr` refuses modified buffers and asks before replacing the working
copy with the version in HEAD. Staged changes remain in the index.
Check both diffs before restoring. Cancel is the default for restore,
stage-all and unstage-all. These safeguards apply to the shortcuts.
Ad hoc `:Git` arguments run as supplied and can discard work.
