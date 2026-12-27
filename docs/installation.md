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
curl -fLSs https://raw.githubusercontent.com/ikelaiah/vimrc/v1.5.0/.vimrc -o corporate-safe.vimrc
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
Invoke-WebRequest https://raw.githubusercontent.com/ikelaiah/vimrc/v1.5.0/.vimrc -OutFile corporate-safe.vimrc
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
