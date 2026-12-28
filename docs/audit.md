# v2.0.1 maintenance review

The review compared the standalone configuration with its source, checked
the keyboard guide and help pages, and exercised Git and session workflows
in disposable repositories. This internal review does not constitute an external
security assessment.

| Finding | Change and verification |
| --- | --- |
| Git display text could confuse an arrow in a name with a rename | Parse NUL-separated porcelain status and check a renamed Unicode file containing an arrow. |
| Failed restore could lose the damaged layout on exit | Check the session structure and recorded root, pause automatic saving on error and test explicit recovery across processes. |
| Project picker allowed parent paths | Reject absolute paths and parent components. This does not sandbox symlinks. |
| Search globs allowed backticks | Reject them before passing globs to Vim. |
| Prior shortcut tests covered only Space keys | Check every catalog entry against the standalone file, help topic and Markdown reference. |

## Performance snapshot

On Linux with Vim 9.1, run `python3 tests/startup.py [path-to-vimrc]`.
The script discards one setup run and measures ten empty Ex-mode launches
including process exit. Median wall time was 27.6 ms for v2.0.0 and 27.8 ms
for the patch. Median peak resident memory was 11.5 MiB for both on the
review machine. Use repeated measurements on the same host for comparisons.

## Scope

The general `:Git` command accepts user-supplied Git operations and can
modify a repository. Use the dedicated shortcuts for confirmations.
Session validation cannot undo actions taken before a script error.
GitHub attributed the post-merge v2.0.0 portability failure to hosted
macOS ARM capacity. The matrix now requests a macOS 15 Intel runner.

[Back to the overview](../README.md)
