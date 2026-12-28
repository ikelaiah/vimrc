# Troubleshooting

| Symptom | Check |
| --- | --- |
| E319 on startup | Run `vim --version` in a shell. Replace Tiny with a full build. |
| Space shortcuts fail | Press Esc, then check `:scriptnames` and `:verbose nmap <Space>`. |
| Clipboard unavailable | `:echo has('clipboard')` should return 1. Check the desktop connection too. |
| Explorer unavailable | `:echo exists(':Lexplore')` should return 2. Check the bundled netrw installation. |
| Search is slow | Restrict the glob to a source directory and extension. |
| Session missing | Inspect the launch directory, session file and save status below. |
| Git unavailable | Check `:echo executable('git')` and open a tracked project. |

## Diagnostics

Open a stock-Vim health report:

```vim
:CorporateSafeHealth
```

The report shows the config version, Vim version, plugin/external-tool requirements, optional Git availability, feature support, file-trust settings, runtime directory status, local-state mode, project/session paths, netrw availability, auto-session state, session save/restore status, deep-find settings, default search glob, large-file threshold, and key mappings.

[Back to the overview](../README.md)

## Interrupted work

After an unexpected exit, use Vim's swap recovery prompt or `vim -r filename`
for unsaved edits. Review the recovered text before writing. Reopen the project
to load the last completed session, or use `Space sr` after closing terminals.
A crash can leave a .pending file in the session directory. Vim ignores it.
Session layouts and swap recovery both require writable storage.

## Terminal and display issues

Read the Recommendations section of `:CorporateSafeHealth` to check storage,
netrw, SSH, Git and clipboard availability. See [platform support](portability.md)
for RGB overrides, display detection and network drive checks.

## Incomplete or damaged sessions

If restore reports an incomplete session, mismatched project or script error,
automatic saving for that session pauses so quitting preserves the failed file.
Find the session path with `:CorporateSafeHealth`. Back it up before recovery.
Restart Vim without automatic restore, open the files you want, then use
`Space ss` to replace the layout. In Bash, use
`vim --cmd 'let g:corporate_safe_auto_sessions=0' .` for that launch.

Session files are executable Vim scripts. Structural checks detect accidental
damage only. Keep your session directory private and restore only trusted files.

## A one-off private profile is ignored

The v2.5.0 profile browser suggested an unconditional assignment. That line
overrides a shell choice even after an upgrade. Replace it with the
[permanent profile example](profiles.md#try-a-preset), keeping your preferred
default. Restart in an empty directory and check the active profile with
:CorporateSafeSettings before opening sensitive files. Private mode disables
crash recovery and leaves existing files intact.
