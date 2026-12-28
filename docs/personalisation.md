# Personalise Vim in five minutes

Start with the [separate installation](installation.md#separate-personal-preferences)
if you want to keep preferences during upgrades. Both layouts support the editor.

## Try one language

1. Open a Python file. Run `:set filetype?` and check for python.
2. Press `Space Uc`. Move to **python Guide column**, press Enter, type 88
   and press Enter again. Use x on a row to restore its inherited value.
3. Press d to compare with defaults. Press q to return to the editor.
   The active buffer still has its original settings.
4. Press e. Review the snippet, then press s and enter a new filename
   such as preferences-review.vim. Existing files are protected. Press q
   twice to return to your file. Close without saving to leave the disk
   unchanged by the editor. A draft remains available until Vim exits.
5. Back up your startup file. Copy the reviewed assignments above the
   loader, replacing any matching assignments. Leave the loader and other
   preferences in place. Restart, reopen the file and press `Space Us`.
   Look for a guide column of 88. Use :CorporateSafeHealth to check the
   installation, version and warnings.

The snippet is a set of assignments. It cannot load the distribution on
its own. When changing profiles, review the other rows for overrides.
On a private workstation session, an explicit export still writes to disk.

## Examples

For a remote terminal, allow extra time for shortcuts and use terminal colours.

```vim
let g:corporate_safe_profile = get(g:, 'corporate_safe_profile', 'terminal')
let g:corporate_safe_timeoutlen = 1500
```

For a large project, reduce the result count and keep tabs for Go.

```vim
let g:corporate_safe_profile = get(g:, 'corporate_safe_profile', 'large')
let g:corporate_safe_search_limit = 250
let g:corporate_safe_filetypes = {'go': {'indent': 4, 'expandtab': 0}}
```

For a single sensitive session, launch from an empty directory and check
the private profile and recovery settings before opening files.

```bash
vim --cmd "let g:corporate_safe_profile='private'"
```

Private mode disables crash recovery and leaves existing files on disk.
[Profile details and limitations](profiles.md) · [Rollback](installation.md)
