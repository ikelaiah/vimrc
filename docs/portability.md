# Platform support

Use the Vim executable that will actually run your configuration. Check
`:version`, `:echo $MYVIMRC` and `:CorporateSafeHealth` in that executable.

| CI target | What the check exercises |
| --- | --- |
| Ubuntu 22.04 | Vim 8.2 |
| Ubuntu 24.04 | Vim 9.1 |
| macOS 15 (Intel, ARM on rerun) | Apple's bundled Vim |
| Windows Git Bash | MSYS Vim under /usr/bin |
| Native Windows | Windows console Vim on a substituted drive |

The portable test opens a Unicode file under a directory with spaces, builds
an outline, saves twice, restores and deletes a session, checks clipboard
mappings and opens the health report. Linux also runs the larger smoke suite.

## Remote terminals

The configuration enables RGB when COLORTERM advertises truecolor or 24bit,
TERM ends in -direct, or a local Windows Terminal session is detected.
Set `let g:corporate_safe_truecolor = 0` near the top of your vimrc to
disable RGB. Set it to 1 only if your terminal supports RGB end to end.
GUI Vim manages its own colors.

SSH sessions often lack a graphical display. The report distinguishes Vim's
compiled clipboard feature from likely access to the desktop. Detection
uses the platform, GUI and display environment. It never copies test data.
If the clipboard is unavailable, use Vim's own registers. A display variable
alone cannot guarantee a working connection.

## Windows and shared workspaces

Native Windows Vim uses ~/vimfiles for recovery files. Git Bash's MSYS Vim
uses ~/.vim. A Windows vim.exe launched from Bash still uses Windows paths.
For shared projects keep the same drive mapping or UNC spelling between
launches. Different paths to the same folder may get separate sessions.

CI checks UNC formatting offline, runs with a local drive alias and simulates
SSH environment variables. A drive alias does not reproduce SMB permissions
or connectivity. To check your actual share, open a disposable project on it,
inspect the session root in the health report, save with `Space ss`, reopen
the folder and confirm the same file appears. Use `Space sd` to clean up.
For an SSH check run the report in the remote terminal and verify colors
and clipboard capability there.

[Back to the overview](../README.md)

## Compatibility policy

The supported baseline is full Vim 8.2 or later with the features in
[requirements](../README.md#requirements). The release matrix samples
supported platforms. Tiny Vim builds are unsupported. Neovim and network
shares are outside the automated compatibility guarantee.

Within v2, keep documented global shortcuts, configuration names, install
paths and existing session files usable. Document deprecations before removal
and reserve incompatible changes for a major version with a migration guide.
Optional capabilities can depend on the Vim build and the terminal. Use
`:CorporateSafeHealth` to inspect the current environment.
