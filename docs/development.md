# Building and releasing Corporate-Safe Vim

The downloadable vimrc runs on stock Vim. Contributors need Python 3.9+
with the standard library to build it. The shell wrapper runs the same
commands as `python3 scripts/build.py`.

## Source layout

| Source | Responsibility |
| --- | --- |
| VERSION | Release version embedded in the standalone file |
| src/bootstrap.vim | Compatibility, encoding and version checks |
| src/profiles.vim | Startup presets, validated preferences and reports |
| src/core.vim | Defaults and local state paths |
| src/appearance.vim | Colors, display and status line |
| src/editing.vim | Indentation, clipboard, highlighting and whitespace |
| src/navigation.vim | File lookup, working directories and netrw |
| src/storage.vim | Backup, swap, undo and large files |
| src/search.vim | Project search and quickfix |
| src/results.vim | Search history, results and statistics |
| src/replace.vim | Preview, selection and buffer-only replacement |
| src/projects.vim | Project lists and bookmarks |
| src/personal.vim | Favourites and project file history |
| src/preview.vim | Read-only preview and file-list controls |
| src/interactive.vim | Picker filters, actions and focus mode |
| src/symbols.vim | Declaration discovery and lazy symbol index |
| src/hierarchy.vim | Incoming calls, outgoing calls and bounded traversal |
| src/dependencies.vim | Import and reverse reference candidates |
| src/impact.vim | Impact evidence and test candidates |
| src/investigation.vim | In-memory investigation navigation |
| src/legacy.vim | Definitions, references and inspection |
| src/git.vim | Optional Git commands |
| src/sessions.vim | Project roots and session lifecycle |
| src/health.vim and src/help.vim | Diagnostic and help windows |
| src/mappings.tsv | Global mappings, topic names and descriptions |

The builder assembles modules in the order listed in `MODULES`. They share
one script-local namespace. Register new modules in that list. Keep mappings
that belong only to a scratch buffer next to the code creating the buffer.

## Change a shortcut

Edit a tab-separated row in `src/mappings.tsv`. Each section starts with
two hash signs, a topic key and the section title. Each row contains the
topic key, a Vim mapping command and a description. Append an asterisk
to the topic key to also list it on the index, or a plus sign to require
clipboard access. Keep one mapping per mode and key. Add a corresponding
help binding when creating a topic.

Run these commands from the repository root.

```sh
scripts/build.sh
scripts/build.sh --check
python3 tests/mappings.py
python3 tests/distribution.py
bash tests/portable.sh
```

Commit the source, generated `.vimrc` and generated `docs/keyboard.md`
together. The distribution test exercises stale output, duplicate bindings,
repeatable ZIPs and standalone startup. CI also runs the smoke and platform
suites. Development tools and source modules stay out of the runtime file.

## Build the searchable guides

Use Python 3.12 in a virtual environment. Only documentation builds and
release publishing require DocSprout. From a full clone with release tags, run

```sh
python3 -m pip install -r scripts/docs-requirements.txt
scripts/build.sh --check --package
python3 scripts/docs.py --history
```

Open `build-temp/pages/index.html` or extract the docs ZIP from `dist/`.
Edit the Markdown in docs and add new pages to `docs/layout.json`.
The build stages the README and changelog, checks local links and search
coverage, and compares the offline files with the site.

Set Settings → Pages → Source to GitHub Actions. On main, the DocSprout
workflow publishes the current guides at [the site root](https://ikelaiah.github.io/vimrc/)
and a snapshot under the VERSION number, for example
[3.2.1](https://ikelaiah.github.io/vimrc/3.2.1/). It rebuilds earlier editions
from merged release tags starting with v3.2.1. Omit `--history` for a local
build of just the current edition.

## Release procedure

1. Update VERSION, the changelog, README badge and pinned download links.
   Regenerate both outputs. Open a PR and verify every CI job.
2. CI runs `scripts/build.sh --check --package` and uploads an artifact
   containing the standalone file, starter.vim, offline ZIP and SHA256SUMS. ZIP entries
   have a fixed order, timestamp and permissions. The offline ZIP includes
   the docs, screenshots, example, changelog, version and license.
3. After merge, fetch origin and check out the tested main commit in a clean
   Linux clone with the documentation dependencies installed. With release authorization, GitHub CLI and sha256sum, run
   `scripts/release.sh "Release title"`. The script verifies the build,
   derives release notes from the changelog and publishes both ZIPs, both Vim files and SHA256SUMS
   at the checked-out commit. The distribution check has read-only repository access.
4. Verify the tag against the merge SHA. Download all five release assets
   into a new directory and verify the hashes using the
   [installation instructions](installation.md#verify-a-release).

[Back to the overview](../README.md)

## Publishing from GitHub Actions

As an alternative to publishing locally, run **Publish verified release**
manually on main after reviewing the CI results. Supply the full merge SHA
and the title without the version. The job checks that the requested SHA
is the selected main revision and verifies the package before publishing.
Only the manually dispatched publishing job requests repository write access.
Use one publishing method per version.

## Measuring interactive performance

Run `python3 tests/picker.py` to create 10,000 disposable files and time
the first open, second open and a filter. Use `python3 tests/startup.py`
on Linux for warm startup and peak memory. Compare builds on the same
machine. CI checks correctness and reports times without fixed hardware
thresholds.

For v2.3 search changes, run `python3 tests/search_benchmark.py` to filter
10,000 real results and open a contextual preview. Run
`python3 tests/replacement.py` on Linux to verify on-disk bytes, skipped
targets, literal replacement, undo and interruption during the second file.
The interruption test sends SIGINT to its own disposable Vim process.

Run `bash tests/symbols.sh` for language and navigation fixtures and
`python3 tests/symbol_benchmark.py` for 5,000 symbols. Compare cold scans
separately from cached opening, filtering and contextual preview.

## Recovering a hosted runner failure

Inspect the failed job's annotations and logs first. If GitHub reports
that no hosted runner acquired the job, use **Re-run failed jobs** on
the same revision. On reruns the macOS job requests macOS 15 ARM instead
of the initial Intel runner. A test failure requires diagnosis and a fix. Keep all
platforms enabled and wait for the merge commit checks before publishing.
Each main commit has its own concurrency group. Superseded PR runs cancel
automatically. Smoke tests run on PRs and main and include timings in the
Actions summary.

## Measure the overview

Run `python3 tests/overview_benchmark.py` on Linux with space for 50,000
temporary empty files. It reports process launch including exit, rows on
the first screen, time to render, time to resume, time to close and peak
resident memory. Compare row counts as well as latency. Directory layout
and filesystem caching can change results substantially. A wide root can
use a second bounded step if the initial scan only queues directories.
