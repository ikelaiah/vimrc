# Installation and rollback

Run `vim --version` first. Use full Vim 8.2 or later with its matching runtime,
including +eval, +quickfix, +mksession, +find_in_path and +persistent_undo.
Tiny builds can fail before any diagnostic runs. Use an approved binary.

## Offline

Transfer the release's standalone `.vimrc` through your approved channel.
Save it as `corporate-safe.vimrc` in a new folder, inspect it and run
`vim -u ./corporate-safe.vimrc .` there. Use that folder for the copies below.
No internet connection is needed to edit files.

## Linux, macOS and Git Bash

From a new folder, download the pinned release if needed.

```bash
curl -fLSs https://raw.githubusercontent.com/ikelaiah/vimrc/v3.2.1/.vimrc -o corporate-safe.vimrc
vim -u ./corporate-safe.vimrc .
```

Check `:echo $MYVIMRC` in a normal Vim launch before installing. These
commands use the standard home path. Keep the backup until you are satisfied.

```bash
(
  set -e
  target="$HOME/.vimrc"
  if [ -L "$target" ] || [ -e "$target.before-corporate" ] || [ -L "$target.before-corporate" ]; then
    echo "Check the symlink or existing backup first."
    exit 1
  fi
  if [ -f "$target" ]; then cp -p "$target" "$target.before-corporate"; fi
  cp corporate-safe.vimrc "$target"
)
```

To roll back, move the installed file to a free name with
`mv -i ~/.vimrc ~/.vimrc.disabled`, then restore your backup if present with
`mv -i ~/.vimrc.before-corporate ~/.vimrc`.

## Native Windows Vim

Use PowerShell in a new folder. Skip the download for an offline copy.

```powershell
Invoke-WebRequest https://raw.githubusercontent.com/ikelaiah/vimrc/v3.2.1/.vimrc -OutFile corporate-safe.vimrc
vim -u ./corporate-safe.vimrc .
```

Verify the actual Vim home with `:echo expand('~')`. For the standard path run

```powershell
$target = "$HOME\_vimrc"
if (Test-Path "$target.before-corporate") { throw "Backup already exists" }
if (Test-Path $target) {
    Copy-Item $target "$target.before-corporate" -ErrorAction Stop -Confirm
}
Copy-Item ./corporate-safe.vimrc $target -ErrorAction Stop
```

To roll back, rename `_vimrc` to a free name and restore `_vimrc.before-corporate`
to `_vimrc` if present. Restart Vim after installation or rollback. Review the
[storage locations](corporate-policy.md) separately before clearing any history.

## Verify a release

Get the assets from the [GitHub releases page](https://github.com/ikelaiah/vimrc/releases).
Choose `corporate-safe.vimrc` for a single file or the versioned
`corporate-safe-vim-3.2.1.zip` for offline use. The ZIP contains the same
configuration named `.vimrc`, which may be hidden in a file manager.
For searchable help, extract `corporate-safe-vim-docs-3.2.1.zip` separately and open
`index.html` inside the extracted folder. Keep the assets folder beside it.

Use the SHA256SUMS attached to the **same release**. The automatically
generated GitHub source archives have different contents.

With the standalone file, starter.vim, both ZIPs and SHA256SUMS in one directory, run `sha256sum -c SHA256SUMS`
on Linux or `shasum -a 256 -c SHA256SUMS` on macOS. For a single file,
compare `sha256sum corporate-safe.vimrc` with the matching line in SHA256SUMS.
On Windows use PowerShell.

```powershell
Get-FileHash .\corporate-safe.vimrc -Algorithm SHA256
Get-Content .\SHA256SUMS
```

Verify before editing or converting line endings. Stop if the values differ.
Checksums detect changed downloads. They depend on a trusted copy of the
manifest and do not provide a publisher signature.

## Separate personal preferences

The standalone installation still works. For easier upgrades, use the
[starter file](starter.vim) as your personal vimrc. This layout uses the
same library path on Windows, Linux and macOS.

1. Check the home path with `:echo expand('~')` and the active file with
   `:echo $MYVIMRC`. Back up both the current startup file and any existing
   library to unused names. Check for symlinks before replacing files.
2. Create the `.vim` folder under that home directory. Save the standalone
   download (or the ZIP's top-level `.vimrc`) as `.vim/corporate-safe.vim`.
3. In a working copy of starter.vim, move your profile and preference
   assignments above the loader. Keep just one profile assignment, using
   get() as shown. Keep the loader intact. Never paste a second distribution.
4. Run `vim -u ./starter.vim` from the folder containing that copy. Check
   `:CorporateSafeSettings`. Save the tested starter at the active startup
   path (normally ~/.vimrc or ~/_vimrc on native Windows). Restart normally.
5. For future updates replace only `.vim/corporate-safe.vim` with the verified
   standalone download. Keep your personal startup file. Restart and verify
   the version in `:CorporateSafeHealth`.

If startup fails, use `vim -Nu NONE` to inspect the paths. Roll back by
restoring the previous library, or restore your original startup file for
the single-file layout. A missing library stops setup and leaves Vim without
the distribution's protections. Resolve the error before editing sensitive files.
