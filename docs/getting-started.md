# Your first five minutes

1. Open a small project with `vim .`. Press Esc before Normal-mode shortcuts.
2. Press Space then ? to read the index. Try `Space f?` and press `q` to return to your file.
3. Press `Space ff`, type a filename, use Tab for completion and press Enter.
   In this repository try `example.py`. Alternatively use `Space e` and Enter.
4. Press `Space g`. Clear the suggested word with Ctrl-U, enter `total`,
   press Enter, then replace the glob with `demo/*.py` and press Enter again.
   Use Vim regular expressions. An empty answer cancels.
5. Step through matches with `]q` and `[q`. Toggle results with `Space qq`.
6. Try `Space fo` for an outline and `Space cp` to return to the search.
7. Press `i` to insert text, Esc to finish and `Space w` to write the file.
   Use `:qa` to close all windows once saved.

## Exiting Vim

The recommended ways to exit, from most to least cautious:

| Situation                     | Command    | What it does                         |
| ----------------------------- | ---------- | ------------------------------------ |
| Save and quit current window  | `Space x`  | Writes only if changed, then quits   |
| Save and quit current window  | `:x`       | Same as above (built-in command)     |
| Save and quit                 | `:wq`      | Always writes, then quits            |
| Quit with prompt if unsaved   | `Space q`  | Prompts Save/Discard/Cancel          |
| Quit (no unsaved changes)     | `:q`       | Quits if buffer is clean             |
| Force quit                    | `:q!`      | Discards unsaved changes, then quits |
| Quit all windows              | `:qa`      | Quits all windows (fails if unsaved) |
| Quit all, discard all changes | `:qa!`     | Force-quits everything               |
| Save all and quit all         | `:wqa`     | Saves all buffers, quits all windows |

> **Tip:** If you are stuck in insert mode, press `Esc` first, then use any of the above.

[Back to the overview](../README.md)
