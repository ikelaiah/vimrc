# Upgrade to v2.0.0

The repository now builds a single vimrc from source modules. You can keep
using the same installation path, shortcuts, `g:corporate_safe_*` options,
marks, sessions and recovery directories. No settings need renaming.

1. In your existing Vim, run `:echo $MYVIMRC`. Back up that file and save
   any edited buffers before closing Vim. Review local additions with
   `vim -d` against your original release if needed.
2. [Download and verify the new file](installation.md#verify-a-release).
   Copy your personal settings above the first `set nocompatible` in a
   **working copy** of the downloaded file. Keep any custom mappings that
   override defaults at the end. Preserve the verified original for comparison.
3. In a disposable folder, test the working copy with
   `vim -u ./corporate-safe.vimrc .`. Use `Space ?` and
   `:CorporateSafeHealth` to check the version, project path and options.
   To avoid writing trial history or sessions, launch with
   `--cmd 'let g:corporate_safe_no_local_state=1'` in Bash.
4. Install the working copy using the [backup instructions](installation.md).
   Restart Vim in your normal project. Confirm that the expected layout
   returns. Older sessions get a recent-project entry on the next save.

To roll back, close Vim and restore your saved vimrc. Leave the recovery
directories intact. Existing files do not require conversion.

## If you maintain a fork

Move edits made directly to the repository's old .vimrc into the corresponding
module or mapping entry. Rebuilding overwrites the checkout's .vimrc.
Follow the [development guide](development.md) to regenerate and test it.

[Back to the overview](../README.md)
