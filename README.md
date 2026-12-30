# Corporate-Safe Vim Configuration

<p align="center">
<img src="assets/banner.svg" alt="Corporate Safe Vim">
</p>

![Vim 8.2+](https://img.shields.io/badge/Vim-8.2%2B-brightgreen)
![Version](https://img.shields.io/badge/version-4.0.0-informational)
[![Online documentation](https://img.shields.io/badge/docs-online-166534)](https://ikelaiah.github.io/vimrc/)
[![Vimrc Smoke Test](https://github.com/ikelaiah/vimrc/actions/workflows/vimrc-smoke.yml/badge.svg)](https://github.com/ikelaiah/vimrc/actions/workflows/vimrc-smoke.yml)
[![Vim portability](https://github.com/ikelaiah/vimrc/actions/workflows/portability.yml/badge.svg?branch=main)](https://github.com/ikelaiah/vimrc/actions/workflows/portability.yml)
![Made with Vim](https://img.shields.io/badge/Made%20with-Vim-019733)
![Plugins](https://img.shields.io/badge/plugins-none-blue)
![Dependencies](https://img.shields.io/badge/dependencies-none-success)
![License](https://img.shields.io/badge/license-MIT-lightgrey)

<!-- guide-intro -->
**Explore legacy code. Learn unfamiliar repositories. Review changes with confidence.**

Trace calls, inspect dependencies and locate tests on a locked-down workstation with one
`.vimrc`. No plugin manager, Python, Node.js, ripgrep or ctags required.
Git shortcuts use an installed Git executable only when invoked.

[Choose a task](docs/start.md) · [Search online](https://ikelaiah.github.io/vimrc/) · [Offline documentation ZIP](https://github.com/ikelaiah/vimrc/releases/download/v4.0.0/corporate-safe-vim-docs-4.0.0.zip)

[Release notes](CHANGELOG.md) · [Try it](#try-it) · [Keyboard reference](docs/keyboard.md)

![Editing the demo in Vim](assets/editor.png)

## Installing or upgrading

[Download the standalone vimrc](https://github.com/ikelaiah/vimrc/releases/download/v4.0.0/corporate-safe.vimrc)
or get the [offline ZIP and SHA256SUMS](https://github.com/ikelaiah/vimrc/releases/tag/v4.0.0).
[Verify your download](docs/installation.md#verify-a-release) before use.

**Choose how to install**

- **One file** — Save the standalone download as your vimrc.
- **Separate preferences** — Use [starter.vim](https://github.com/ikelaiah/vimrc/releases/download/v4.0.0/starter.vim)
  as your personal vimrc and keep the standalone file at
  `~/.vim/corporate-safe.vim`. Upgrade by replacing only the latter.
  [Follow the migration and rollback steps](docs/installation.md#separate-personal-preferences).

Moving from v1.9? [Follow the upgrade guide](docs/migration.md).

## Requirements

Check `vim --version` before installing. Use a full Vim 8.2+ build with its
runtime and +eval, +quickfix, +mksession, +find_in_path and +persistent_undo.
Tiny builds are unsupported. The sidebar uses bundled netrw. System clipboard
access requires clipboard support. The default theme falls back to Desert
when Gruvbox is unavailable.

## Try it

From a new folder in Bash, download the pinned version and inspect it before use.

```bash
curl -fsSL https://raw.githubusercontent.com/ikelaiah/vimrc/v4.0.0/.vimrc -o corporate-safe.vimrc
vim -u ./corporate-safe.vimrc .
```

Your existing configuration stays in place. The trial uses normal recovery
and history storage. For sensitive work, review [local storage](#local-storage)
before starting Vim.

See [installation and rollback](docs/installation.md) for backups, offline
installation, PowerShell and Git Bash. After installation, start with `vim .`
from the project root.

## Your first five minutes

Press Esc for Normal mode. Press the keys in sequence. Uppercase letters matter.

| Shortcut | Action |
| --- | --- |
| `Space ?` | Open help. Press `q` to close it. |
| `Space e` | Toggle the sidebar |
| `Space ff` | Type a filename and use Tab to complete |
| `Space g` | Enter a Vim pattern and a file glob |
| `Space w` | Save the file |
| `Space q` | Quit the current window with confirmation if needed |

Run `:CorporateSafeHealth` to check mappings, paths and optional features.
Press `q` to close the report.

[Try the guided exercise](docs/getting-started.md) or
[translate familiar VS Code shortcuts](docs/vscode-transition.md).

## Choose a startup profile

Press `Space Up` to browse profiles and Enter to see how to start one.
Use `Space Us` to check effective settings. `Space Ui` changes indentation
width for the current buffer without reformatting text.

| Profile | When to use it |
| --- | --- |
| `default` | Keep the existing editing and recovery settings |
| `large` | Limit search, file and symbol results in large repositories |
| `private` | Disable local recovery files and automatic clipboard sharing |
| `terminal` | Disable truecolor and allow more time for shortcuts |

For example, try the large-repository settings with your installed vimrc.

```bash
vim --cmd "let g:corporate_safe_profile='large'" .
```

**Private mode disables crash recovery.** It leaves existing files on disk.
[Profile setup, overrides and per-language indentation](docs/profiles.md)

## Personalise Vim

Open a Python file and press `Space Uc` to draft settings for the next
startup. Press `d` to compare with defaults or `e` to preview a snippet.
Press `s` in the preview to save a **new file**. Merge the assignments
into your personal vimrc and restart. Use `Space Us` to verify the result.

[Five-minute guide](docs/personalisation.md) · [All preferences](docs/profiles.md)

![Drafting preferences in a Python buffer](assets/preferences.png)

## Search and navigate

Try `Space g`, clear the suggested word with Ctrl-U, type `TODO`, then
press Enter. Choose `**/*.py` for Python or narrow the scope to `src/**/*.py`.
An empty prompt cancels.

For large trees, [scope file lookup and cap matches](docs/configuration.md#large-project-search-and-profiling).

Search results, outlines, TODO scans and Git changes share Vim's quickfix list.

| Shortcut | Action |
| --- | --- |
| `]q` / `[q` | Next / previous result |
| `Space qq` | Toggle results |
| `Space cp` / `Space cn` | Older / newer result list |

![Search results in quickfix](assets/search.png)

### Find literal text and review changes

Use `Space rg` to find literal text such as `user.name`. Press `Space rs`
to browse matches, then `p` to preview context or `f` to filter. Use
`Space ri` for counts and `Space rh` to revisit a search.

Press `Space rr` to preview a case-sensitive replacement, or `Space rw`
for the whole word under the cursor. Choose a narrow glob under the startup
project root. Press `n` to clear the selection, `c` to see the original
context and `x` to select a line. All matches on that line change together.
Press `A` and type `APPLY` to confirm. **Edits stay in Vim buffers until you save them.**
In the report, press Enter on a changed file to review it in a split.
Use `u` there to undo that file's changes before further editing.

![Selecting individual lines in a project replacement preview](assets/replacement.png)

The default preview budget is 16 MiB of matching input files.
[Review changes, undo and configure limits](docs/search.md).

## Review Git changes

Press `Space Gi` for saved edits or `Space GI` for staged changes. Check likely callers and candidate tests, then draft a Markdown checklist. [Read the guide](docs/change-review.md)

## Navigate dependencies

Open a source file and press `Space PM` to see its imports and importers. Follow a link with Enter or read the import with p. [Read the guide](docs/dependency-map.md)

## Follow a playbook

Use `Space Pb` to follow a first-day checklist or assemble your own investigation from built-in tools. [Read the guide](docs/playbooks.md)

## Assess repository maintenance

Press `Space Ph` for a repository inventory. Inspect import questions, maintenance markers, frequently imported modules and possible tests. [Read the guide](docs/assessment.md)

## Choose your next task

Press `Space Pd`, then Tab for playbooks, dependency maps, notebooks, repository assessment and Git review. Return with Tab. [Read the guide](docs/tasks.md)

## Keep an investigation notebook

Press `Space Pn` on a line to record why it matters. Browse findings with
`Space PN` and press `Space PX` to draft a Markdown report. Review the
report before saving it. Notes stay in memory by default and the private
profile disables the notebook.

[Try the customer investigation](docs/notebook.md#walkthrough-with-the-legacy-app) · [Resume across restarts](docs/notebook.md#resume-an-investigation)

![Investigation notebook in the sample project](assets/notebook.png)

## Explore from one workspace

Press `Space Pw` from a source file to open the workspace. Choose a tool
with Enter. Pin a line with `Space Pk` as you move from a caller to its
definition and tests. Reopen the workspace to jump back to a pin.
[Workspace controls and privacy](docs/projects.md#exploration-workspace)

## New to this repository?

Start Vim at the project root and press `Space Pg` for a guided tour.
Use `Space Po` to find documentation, manifests and possible entry points.
Press `Space Px` to see the import statements behind likely connections.

![Guided repository exploration](assets/guide.png)
![Repository overview](assets/overview.png)
![Import evidence](assets/architecture.png)

[Practise with a miniature legacy application](docs/learning-a-codebase.md)

## Browse a project

Press `Space Pf` to list files, `/` to search and Enter to open a match.
In the **large** profile, the default picker shows up to 200 files at
a time. Press `m` for more while the list says **partial**. Press `f`
to filter the files found so far. The filter stays active across batches.
[Configure discovery and exclusions](docs/projects.md#file-discovery-settings).

Use `Space Pr` to browse recently saved projects or `Space Ps` for file counts.
Set bookmarks with m then A through Z. Use `Space fm` to revisit them and
`Space fl` to see recent jumps. [Project guide](docs/projects.md)

## Maintain a legacy application

Press `Space Im` to collect maintenance notes from indexed files. Use
`p` for context, Enter to inspect the source, `x` to mark a note reviewed
and `u` to show pending notes. The queue leaves quickfix and source files
untouched. [Work through an example](docs/maintenance.md)

![Reviewing maintenance notes](assets/maintenance.png)

## Investigate unfamiliar code

Trace database use with `Space Iq`. Press `Space IQ` on a name to look
for its definitions, reads, writes and calls in saved SQL files.
[SQL investigation guide](docs/investigation.md#explore-sql)

Before changing a function, put the cursor on its name and press
`Space Ia`. Review likely definitions, callers, references and related
tests. Use `p` to preview evidence or Enter to open the source.

| Shortcut | Action |
| --- | --- |
| `Space Is` / `Space Io` | Browse project symbols or this file's outline |
| `Space Ic` | Follow possible calls with `l` and go back with `b` |
| `Space Id` | Inspect local, reverse and unresolved dependencies |
| `Space It` | Find possible tests |
| `Space Ih` | Reopen an investigation |

The project index reads saved files on demand. Press `Space Iu` to
refresh it after external edits. [Investigation guide](docs/investigation.md)

### Quickfix and legacy navigation

Inside a function, `Space fA` shows its likely definitions, calls, outgoing
dependencies and files involved. Use `Space fD` to compare possible duplicate
definitions or `Space fR` for a count of mentions per file.


Start with `Space fo` for a file outline. Put the cursor on a function name
and use `Space fI` to inspect likely definitions, references and outgoing
calls. Press Enter on a report result to open its source.
Use `Space fC` for likely calls or `Space fc` for all references.
Move between definitions with `Space fn` and `Space fp`.

Use `Space fT` for TODOs or `Space fh` for patterns worth reviewing.

These are text-based heuristics. Confirm results in the source.
[Follow the legacy investigation tutorial](docs/legacy-navigation.md).

## Find commands and files

Press `Space a` to open the command palette. Press `f`, type `swtchbuf`
and press Enter to filter for **Switch buffer**. Press Enter again to open
the buffer picker. Use `r` to reset a filter, Esc to cancel a filter prompt, or `q` to close a list.

| Shortcut | Action |
| --- | --- |
| `Space Pd` | Open the project dashboard |
| `Space Pf` | Filter files with `f` and preview with `p` |
| `Space Pa` | Add or remove the current file from favourites |
| `Space Pm` | Browse favourites for this project |
| `Space Pl` | Revisit project files |
| `Space Pu` | Refresh the file list after external changes |
| `Space bb` | Pick a buffer by name or number |
| `Space :` | Review a recent command before running it |
| `Space Z` | Hide visual guides in this window. Press again to restore them. |

In a file list, use `v` or `s` to open a vertical or horizontal split,
`t` for a tab, or Enter to open in the list window. The preview shows
saved text on disk. Press `q` or Esc to close the picker.

[Configure caching, preview limits and private favourites](docs/projects.md#favourites-and-recent-files).

## In-editor help

Press `Space ?`, then `s` to list shortcuts across topics. Press `f` to
filter by key or description. Enter jumps to the matching help entry.

![Shortcut index](assets/cheatsheet.png)

| Shortcut | Topics |
| --- | --- |
| `Space P?` | Project navigation and bookmarks |
| `Space U?` | Profiles and preferences |
| `Space I?` | Symbols, impact and investigation history |
| `Space f?` | Files and code investigation |
| `Space G?` | Optional Git commands |
| `Space b?` | Buffers and windows |
| `Space r?` | Search tools and replacement |
| `Space c?` | Search and quickfix |
| `Space s?` | Sessions |
| `Space t?` | Editing |

Stay in the same help window while changing topics. Press `Space ?` to
return to the index.

## Sessions

Starting Vim without a file or with a single directory restores that
project's layout and saves it on exit. **Save your edits before quitting.**
Session files do not preserve unsaved text.

- `Space ss` saves the layout.
- `Space sr` restores it.
- `Space sd` deletes it and pauses automatic saving for this launch.
  Save manually to resume.

To disable automatic sessions, add `let g:corporate_safe_auto_sessions = 0`
near the top of your installed vimrc.

## Local storage

Backups, swap, persistent undo, sessions and Vim history can contain
source text. For one launch with these features disabled in Bash, run

```bash
vim --cmd 'let g:corporate_safe_no_local_state=1' -u ./corporate-safe.vimrc .
```

This also disables crash recovery. The configuration disables modelines and
local project vimrc files by default. Clipboard sharing is explicit through
`Space y` and `Space p` where supported.

Corporate-Safe describes the small dependency footprint. Check your
organization's rules before use. The project has no formal security
certification or workplace approval.

## Documentation

- [Installation, offline setup and rollback](docs/installation.md)
- [Getting started](docs/getting-started.md)
- [Keyboard reference](docs/keyboard.md) and [shortcut workflows](docs/shortcuts.md)
- [Maintenance review and benchmarks](docs/audit.md)
- [Migration](docs/migration.md) and [compatibility policy](docs/portability.md#compatibility-policy)
- [Build and release guide](docs/development.md)
- [Configuration and large repositories](docs/configuration.md)
- [Corporate policy and recovery files](docs/corporate-policy.md)
- [Search and replace](docs/search.md)
- [Project navigation](docs/projects.md)
- [Legacy navigation](docs/legacy-navigation.md)
- [Optional Git workflows](docs/git-workflow.md)
- [VS Code transition guide](docs/vscode-transition.md)
- [Platform support, SSH and mapped drives](docs/portability.md)
- [Troubleshooting](docs/troubleshooting.md)

## License

[MIT](LICENSE)
