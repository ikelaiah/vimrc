# Changelog

All notable changes to this project are documented here.

## [Unreleased]

## [4.0.0] - 2026-12-30

- Open `Space Pd` and press Tab for a compact task view. The dashboard, command palette and workspace share the same available investigation actions.
- Reuse up to 8 MiB of source reads during a repository assessment, discard them afterward and streamline Python declaration detection. Existing shortcuts and storage formats remain compatible.

## [3.7.0] - 2026-12-30

- Press `Space Ph` to inspect maintenance markers, uncertain imports, shared dependencies, large files and candidate tests.
- Drill into saved evidence or draft a location-only Markdown inventory. Index limits and unsaved maintenance files are flagged.

## [3.6.0] - 2026-12-30

- Start or resume guided investigation checklists with `Space Pb`. Track steps separately in each Vim tab and define personal sequences of supported actions.
- Four built-in playbooks cover onboarding, debugging, Git review and maintenance handoff.

## [3.5.0] - 2026-12-30

- Follow incoming and outgoing imports with `Space PM`. Inspect the statement behind a link, retrace your steps and refresh after edits.
- The map shares evidence with the existing architecture list and keeps ambiguous paths visible.

## [3.4.0] - 2026-12-30

- Review unstaged changes with `Space Gi` and staged snapshots with `Space GI`. Inspect potential callers, references, imports and test candidates.
- Track reviewed files, record findings and draft a Markdown checklist. Git and Vim job support are optional for other features.

## [3.3.0] - 2026-12-30

- Record a finding with `Space Pn`, browse it with `Space PN` and preview a Markdown report with `Space PX`. [Try the customer investigation](https://ikelaiah.github.io/vimrc/3.3.0/notebook.html).
- Trail pins and notes check saved file content before jumping. Changed, missing and unverifiable locations stay visible for review.
- Notes stay in memory by default. Opt in to per-project JSON storage to resume across restarts. Private mode disables the notebook.

## [3.2.2] - 2026-12-30

- Choose Classic, Paper, E-ink or Glassmorphic from the documentation style selector. Use Mode separately for System, Light or Dark.
- Replace the default homepage cards with Vim workflows and check the rendered guides for missing styles and unrelated content. Vim settings and mappings are unchanged.

## [3.2.1] - 2026-12-30

- Start with a task, follow the Python-to-SQL demo and search the [online guides](https://ikelaiah.github.io/vimrc/).
- Download the separate documentation ZIP, extract it and open index.html for offline search. No Vim settings or mappings changed.

## [3.2.0] - 2026-12-29

- Review saved maintenance notes with Space Im or from the exploration workspace. Filter, preview and inspect source while retaining the queue.
- Mark notes reviewed with x and toggle pending-only with u. Closing discards the marks. No source edits or quickfix changes are required.
- Follow the inactive customer walkthrough in docs/maintenance.md to trace code, SQL and test coverage.

## [3.1.0] - 2026-12-29

- Explore SQL definitions, reads, writes and calls with Space Iq. Trace a name with Space IQ or :CorporateSafeSQL dbo.customers.
- Preview or jump to source evidence. This heuristic scans saved .sql files locally without executing queries or connecting to a database.

## [3.0.0] - 2026-12-29

- Open the integrated exploration workspace with Space Pw. Launch existing investigation tools from the source window.
- Pin project locations with Space Pk and revisit them from the in-memory trail. Private mode disables the trail.
- Existing installation layouts and keyboard shortcuts remain supported.

## [2.9.1] - 2026-12-29

- Try one extra bounded discovery step when a wide root yields no files. Cache filename classifications during exploration.
- Add a reproducible Linux overview benchmark for 1000, 10000 and 50000 files and an empty-result diagnostic.

## [2.9.0] - 2026-12-29

- Open the guided tour with Space Pg. Use Space Po, Pe and Pt in the project shortcut group for landmarks, entry points and paths.
- Inspect repository import evidence with Space Px. Results are textual clues and may be partial.
- Try the legacy application walkthrough in docs/learning-a-codebase.md. Includes compact picker controls and optional ASCII labels.

## [2.8.1] - 2026-12-29

- Escape cancels replacement prompts. Empty input followed by Enter explicitly previews deletion.
- Preserve missing final newlines during normal writes without leaving fixendofline disabled after undo.
- Use compact controls and relative filenames in the review window.

## [2.8.0] - 2026-12-29

- Review project replacements line by line with Space rr or Space rw. Press x to toggle all matches on one line, c for original context and [f or ]f to move between file headers.
- Check partial file selections and exact match counts before typing APPLY. Edits stay in buffers until explicitly saved.
- Press Enter on a Changed row to inspect the first edit in a separate split. Undo remains one step per file.
- Skip files with mixed line endings even when the only LF-only line is blank.
- Try the walkthrough in docs/search.md on demo/example.py.

## [2.7.0] - 2026-12-29

- Browse large projects incrementally with Space Pf. Press m to discover more files while retaining the filter and selection. Close to discard a partial scan.
- The large profile now defaults to 200 files per request and 2000 total. Set g:corporate_safe_picker_batch_size to 0 to restore the full scan.
- Incremental discovery skips dot names and symlinks. The default profile and custom globs retain full wildcard expansion. See docs/projects.md for limits and exclusions.

## [2.6.0] - 2026-12-28

- Keep using one standalone vimrc or install starter.vim as your personal file and replace only ~/.vim/corporate-safe.vim on upgrades.
- Draft startup and language settings with Space Uc, compare with Space Ud and preview a snippet with Space Ue. Saving requires a new filename. Review and merge the snippet before restarting.
- Check installation mode, custom settings and warnings with :CorporateSafeHealth. The offline ZIP includes the starter and guide.
- Private mode disables crash recovery. Saving a snippet explicitly still writes a file.

## [2.5.1] - 2026-12-28

- Profile setup now preserves command-line overrides. Replace any unconditional profile assignment copied from v2.5.0 with the get() example in docs/profiles.md.
- Private startup warns about disabled crash recovery. Check actual storage options and warnings with Space Us.

## [2.5.0] - 2026-12-28

- Choose a startup profile with `g:corporate_safe_profile`. Existing installations keep the default behaviour. Other choices are `large`, `private` and `terminal`.
- Browse presets with `Space Up`, inspect effective settings with `Space Us` and adjust indentation in one buffer with `Space Ui`.
- Set per-filetype indentation, tabs, wrapping and guide columns with `g:corporate_safe_filetypes`.
- Private mode disables local crash recovery. Review `docs/profiles.md` before using it. No extra installation files or dependencies are required.

## [2.4.0] - 2026-12-28

- Review likely definitions, reference lines, calls and related test files with `Space Ia`.
- Browse project symbols with `Space Is` and the current outline with `Space Io`. The first scan runs on demand. Use `Space Iu` to refresh saved files.
- Follow call candidates with `Space Ic`, inspect dependencies with `Space Id` and reopen investigations with `Space Ih`.
- Check limits in `:CorporateSafeHealth`. See `docs/investigation.md` for supported heuristics and limitations. The standalone install and existing session format are unchanged.

## [2.3.1] - 2026-12-28

- Limit retained replacement snapshots to 16 MiB by default. Create target buffers only after confirmation.
- Preserve undo history, UTF-8 BOM, CRLF and missing final newlines. Skip mixed endings and unsupported encodings.
- Check stale search previews and centre long Unicode lines around matches.
- Report counts, limits and cache status in `:CorporateSafeHealth`. See the search guide for recovery steps.
- Run smoke checks on pull requests and main, isolate merge checks by commit and publish benchmark timings in CI summaries.

## [2.3.0] - 2026-12-28

- Find literal text with `Space rg`, including single-line Visual selections. Existing regex and whole-word search remain available.
- Browse matches with `Space rs`, preview context with `p` and view statistics with `Space ri`. Revisit searches with `Space rh` or repeat with `Space rl`.
- Preview case-sensitive replacements with `Space rr` or `Space rw`. Select files and type `APPLY` to edit buffers. Review and save or undo each file separately.
- Check project scope and limits in `:CorporateSafeHealth`. Read `docs/search.md` in the offline ZIP for safeguards and recovery steps.
- Retain the standalone Vim 8.2+ installation with no new dependencies.

## [2.2.0] - 2026-12-28

- Preview saved text with `p` in file lists. Use `v`, `s` or `t` for splits and tabs.
- Add project favourites with `Space Pa`, browse with `Space Pm` and revisit files with `Space Pl`. Disable persistence with `g:corporate_safe_persist_favourites`.
- Reuse file lists in memory for 30 seconds. `Space Pu` refreshes immediately. Configure directory exclusions, result limits and preview size in the project guide.
- Use `Space Pd` for dashboard actions and counts. Project scans run on demand.
- Keep the standalone install, global shortcuts and existing session formats.

## [2.1.1] - 2026-12-28

- Cancel filter prompts with Esc without losing results. Esc also closes the picker.
- Restore visual guides on buffer changes and in new splits.
- Match separate search words on older Vim builds. Test history previews with punctuation and Unicode.
- Add a repeatable 10,000-file project benchmark.

## [2.1.0] - 2026-12-28

- Open the command palette with `Space a` and project dashboard with `Space Pd`.
- Filter project files, buffers and other lists with `f`. Reset with `r`.
- Use `Space bb` for a buffer picker. The previous manual commands remain available as `:ls` and `:b`.
- Press `s` in help to find shortcuts across topics. Use `Space :` to review command history before executing a selection.
- Toggle window-local focus mode with `Space Z`. The alternate-file and wrap shortcuts are unchanged.

## [2.0.1] - 2026-12-28

- Check saved sessions before restoring and preserve failed sessions on exit. See the recovery guide before replacing a damaged layout.
- Handle Git rename destinations with spaces, Unicode and literal arrows. Tighten picker and search glob checks.
- Verify every documented mapping and report startup time and peak memory in CI.
- Use macOS 15 Intel runners after hosted ARM capacity cancellations. The portability badge follows main.

## [2.0.0] - 2026-12-28

- Install the standalone `corporate-safe.vimrc` as before. Existing settings, shortcuts and project sessions are retained.
- Build the distribution from focused Vim modules. A shared mapping catalog generates the bindings, in-editor help, health reference and keyboard guide.
- Download the offline ZIP for documentation and examples. Verify either download against `SHA256SUMS`.
- See `docs/migration.md` for upgrades and `docs/development.md` for the build and release process.

## [1.9.0] - 2026-12-28

- Browse project files, recent saved projects and extension counts with `Space Pf`, `Space Pr` and `Space Ps`. Use uppercase P to preserve clipboard paste.
- Revisit global marks and recent jumps within the current project with `Space fm` and `Space fl`.
- Investigate the enclosing function with `Space fA`, compare likely duplicate definitions with `Space fD` and group references by file with `Space fR`.
- Session saves record the project root in a comment for the recent list. Older sessions remain usable and appear after their next save.

## [1.8.0] - 2026-12-28

- Test Vim 8.2 and 9.1, macOS, Git Bash and native Windows in the portability workflow.
- Detect terminal RGB and likely clipboard access. Override RGB with `g:corporate_safe_truecolor`.
- Add SSH and storage recommendations to `:CorporateSafeHealth`.
- Preserve Windows drive roots and UNC prefixes. Exercise mapped paths and simulated remote terminal environments.

## [1.7.1] - 2026-12-28

- Preserve the last completed session during saves and report unwritable storage. Manual restore leaves active terminals alone.
- Restore the selected working file from HEAD after confirmation and refuse unsaved buffers. File operations treat Git pathspecs literally.
- Handle empty cursor lines, unmatched globs and cancelled searches.
- Exercise 10,001 files, Unicode paths, interruptions, Git safeguards and documented mappings in CI.

## [1.7.0] - 2026-12-27

- Use `Space fC` to find likely call sites while keeping `Space fc` for all references.
- Step between definitions with `Space fn` and `Space fp` without replacing quickfix results.
- Press Enter on inspection results to open the source in the report split.
- Reduce false positives from member access and empty argument calls in language heuristics.

## [1.6.0] - 2026-12-27

- Find definitions with one project scan and apply language rules only to matching lines.
- Scope recursive file lookup with `g:corporate_safe_find_path`.
- Set `g:corporate_safe_search_limit` to cap interactive matches. Truncated lists are labeled.
- Inspect effective settings in the health report and measure startup and lookup with `bash tests/profile.sh`.

## [1.5.0] - 2026-12-27

### Fixed

- Deleting a session pauses exit saving until the next manual save.
- Search, Git and legacy lists now retain descriptive titles and separate quickfix history entries.
- Minimal local state disables netrw directory history.

### Usability

- Added contextual help, configurable mapping timeout and full-build checks for Vim 8.2+.
- Documented reversible installation, offline use, troubleshooting and everyday workflows.

### Added

- Added `Space qq` to toggle the quickfix window without changing the current result list.
- Added `Space bb` as a lightweight buffer jump helper using Vim's built-in `:ls` and `:b`.
- Added README quickfix workflow guidance so project search, legacy navigation, TODO scans, hotspot scans, and Git changed files share one navigation model.

### Changed

- Clarified quickfix titles for project search, legacy outlines, TODO markers, and Git changed files.
- Updated in-editor help and health mapping output for the new quickfix and buffer shortcuts.

## [1.4.0] - 2026-05-05

### Added

- Added explicit file-trust defaults that disable project-controlled modelines and local vimrc/exrc loading.
- Added manual trailing-whitespace cleanup with `Space tw` / `:CorporateSafeTrimWhitespace`.
- Added quickfix auto-open and quickfix history mappings with `Space cw`, `Space cn`, and `Space cp`.
- Added large-file mode with configurable `g:corporate_safe_large_file_bytes`.
- Added staged Git diff and unstage actions with `Space GD`, `Space Gu`, `Space GU`, and focused `:CorporateSafeGit...` commands.
- Expanded stock filetype indentation defaults for TypeScript, JSX/TSX, HTML/XML, CSS preprocessors, Vue/Svelte, and Go.

### Changed

- System clipboard integration is no longer enabled globally by default; explicit `Space y` / `Space p` mappings remain available when Vim has clipboard support, with opt-in automatic clipboard through `g:corporate_safe_auto_clipboard`.
- `Space GA` now confirms before staging all Git changes.

### Removed

- Removed the `Space Q` force-quit mapping; use Vim's built-in `:q!` when discarding changes is intentional.

## [1.3.0] - 2026-05-04

### Added

- Added outgoing-call quickfix navigation for the current function with `Space fO` / `:CorporateSafeOutgoing`.
- Added a legacy symbol inspection report with `Space fI` / `:CorporateSafeInspect`.
- Added TODO marker and legacy hotspot quickfix scans with `Space fT`, `Space fh`, `:CorporateSafeTodos`, and `:CorporateSafeHotspots`.
- Expanded legacy outline and definition heuristics for Perl, PowerShell, T-SQL, COBOL, and ABAP-style files.
- Added `:CorporateSafeTagsHealth` / `Space fH` for tags-file discovery diagnostics.
- Added a README tutorial for inspecting legacy code and triaging issues without AI tooling.

## [1.2.0] - 2026-05-04

### Added

- Added plugin-free legacy-code navigation helpers for current-file outlines, likely definitions, references/callers, and combined symbol flow using quickfix and `vimgrep`.
- Added optional Vim tags-file jump support through `Space ft` / `:CorporateSafeTag` with upward `tags` file discovery.
- Added `g:corporate_safe_legacy_glob` to scope legacy symbol searches separately from normal project grep.
- Documented the new legacy navigation workflow and surfaced the mappings in help and health output.

## [1.1.0] - 2026-05-04

### Added

- Added optional stock-Vim Git workflow commands and `Space G...` mappings for status, changed-file quickfix, current-file diff, log, blame, staging, commit, push, pull, and restore.
- Added `:Git`, `:CorporateSafeGit`, and focused `:CorporateSafeGit...` commands for plugin-free Git use from the repository root.
- Added Git availability and repository detection to `:CorporateSafeHealth`.
- Documented the optional Git workflow and clarified that Git is only called when those mappings or commands are invoked.
- Guarded ad hoc `:Git {args}` commands against shell separators, redirects, and command substitution.

## [1.0.0] - 2026-04-29

### Added

- Declared `g:corporate_safe_vim_version` as `1.0.0` and surfaced it in the built-in help buffer.
- Added defensive runtime directory creation for backup, undo, swap, and session storage.
- Added yank highlighting through built-in Vim match/timer APIs when available.
- Added safer quickfix navigation wrappers for `]q` and `[q`.
- Added CI smoke coverage for relative-number toggling, netrw sidebar toggling, and session save/restore.
- Added `:CorporateSafeHealth` for stock-Vim diagnostics on locked-down workstations.
- Added `Space cd` to change the local working directory to the current file's directory.
- Added guarded `Space y` and `Space p` system clipboard mappings when Vim has clipboard support.
- Added `g:corporate_safe_no_local_state` for sensitive folders that should avoid Vim-managed backup, swap, undo, session, and viminfo/shada writes.
- Added README badges for version and the GitHub Actions smoke test.

### Changed

- Truecolor is now enabled with a guarded `silent! set termguicolors` path so non-truecolor environments continue startup.
- Theme fallback now guards both `gruvbox` and `desert` so stripped-down Vim runtimes keep starting.
- Encoding is set to UTF-8 early so list characters load correctly in Git Bash Vim.
- The `Space e` file explorer mapping now silently toggles an existing netrw sidebar from any buffer.
- Relative line numbers are now off by default and toggle with `Space rn`.
- Auto sessions remain enabled by default and can be disabled with `g:corporate_safe_auto_sessions = 0`.
- Deep `:find` support can be disabled with `g:corporate_safe_deep_find = 0`.
- Project search now uses configurable `g:corporate_safe_search_glob` as the default file glob.
- Health output now includes all configured mappings, clearer session status, local-state status, and search settings.
- Comment continuation from normal-mode `o` is disabled through `formatoptions-=o`.
- Session save and restore now report real failures instead of silently claiming success.
- Project grep now rejects file globs containing command separators or control characters.
- README now documents the versioned baseline, policy footprint, runtime directory fallback behavior, and editing safeguards.

### Removed

- Removed `set lazyredraw`; modern Vim redraw behavior is more reliable without it.
- Removed the legacy `F2` paste-mode toggle.
- Removed the custom `Space fb` buffer picker; use Vim's built-in `:ls` and `:b` instead.
