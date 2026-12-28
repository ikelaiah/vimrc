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
