# Legacy Code Navigation

These mappings are intentionally heuristic. They are meant to help you orient yourself in old codebases when plugins, language servers, ripgrep, and ctags are not available.

| Action | Shortcut / command |
| ------ | ------------------ |
| Investigate the enclosing function | `Space fA` or `:CorporateSafeInvestigate` |
| Compare definitions of one name | `Space fD` or `:CorporateSafeDuplicates {name}` |
| Group mentions by file | `Space fR` or `:CorporateSafeReferenceSummary {name}` |
| Current file function/class outline | `Space fo` or `:CorporateSafeOutline` |
| Likely definition for a symbol | `Space fd` or `:CorporateSafeDefinitions {name}` |
| Next definition in file | `Space fn` or `:CorporateSafeNextDefinition` |
| Previous definition in file | `Space fp` or `:CorporateSafePreviousDefinition` |
| Likely call sites | `Space fC` or `:CorporateSafeCallSites {name}` |
| References for a symbol | `Space fc` or `:CorporateSafeReferences {name}` |
| Combined symbol flow | `Space fF` or `:CorporateSafeFlow {name}` |
| Outgoing calls from current function | `Space fO` or `:CorporateSafeOutgoing` |
| Symbol inspection report | `Space fI` or `:CorporateSafeInspect {name}` |
| TODO/FIXME/HACK/BUG markers | `Space fT` or `:CorporateSafeTodos {glob}` |
| Legacy hotspot patterns | `Space fh` or `:CorporateSafeHotspots {glob}` |
| Jump/select from an existing tags file | `Space ft` or `:CorporateSafeTag {name}` |
| Tags health report | `Space fH` or `:CorporateSafeTagsHealth` |

`Space fo` scans the current buffer for common function, method, class, procedure, subroutine, shell-function, SQL routine, JavaScript arrow/property, Go, Python, Perl, PowerShell, VB-style, COBOL, ABAP, and C-like definitions, then loads the outline into quickfix.

`Space fd`, `Space fc`, and `Space fF` prompt for a symbol and file glob. The matching commands use the configured default glob when you pass `{name}`. `Space fF` puts likely definitions first and then references, so `]q` and `[q` can step through a rough flow for the function under investigation. `Space fO` works from the function under your cursor and lists likely callees in quickfix. `Space fI` opens a read-only report with likely definitions, references, current context, and outgoing calls.

`Space fT` searches for comment markers such as `TODO`, `FIXME`, `HACK`, and `BUG`. `Space fh` searches for common legacy risk patterns such as hardcoded secrets, dynamic evaluation, shell execution, SQL strings, disabled SSL verification, debug leftovers, broad catches, and unsafe temp-file usage. These are triage aids, not proof of a defect.

The default glob is configurable separately from normal project search:

```vim
let g:corporate_safe_legacy_glob = 'src/**/*'
```

Vim tag navigation is enabled with `set tags=./tags;,tags;`, so Vim searches for `tags` files from the current file upward. This configuration does not require or generate ctags; `Space ft` only becomes useful if your environment already provides an approved tags file.

## Investigate a function

Place the cursor inside a named function and press `Space fA`. This uses
the configured legacy glob and the enclosing definition, even if your
cursor is on a different symbol. Press Enter on a report row to jump.
For a different search scope, use `Space fI` and enter a symbol and glob.

The report counts text occurrences, including definitions, and lists
likely calls separately. The outgoing list describes the current context.
Counts cover all hits even when long sections display only the first results.
Use `Space fC` for the full call-site list.

`Space fR` puts one quickfix entry per file at its first mention.
`Space fD` opens quickfix only when two or more likely definitions match.
Review overloads and names in different namespaces before treating them
as duplicates. Both prompts accept a symbol and glob.

## Trace a call

Open `demo/example.py` from the repository root. Place the cursor on
`calculate_total`, press `Space fC`, accept the name and replace the glob
with `demo/*.py`. The list points to the invocation on line 6. Use
`Space fc` for all mentions, including definitions and assignments.
The older `:CorporateSafeCallers` alias still returns all references.

The call-site filter looks for a name followed by an opening parenthesis.
It skips common declarations and whole-line comments. Strings, inline
comments and ambiguous language constructs can still match. Calls split
across lines and calls without parentheses may be missed.

Press `Space fI` and move to a definition, reference or outgoing call.
Press Enter to open that location in the report split, leaving the original
window in place. Use `Space fn` and `Space fp` for local movement without
changing the quickfix list. These motions stop at the file boundaries.

## Legacy Investigation Tutorial

Use this workflow when you inherit a file and need to understand or inspect it without AI tools, plugins, or language servers:

1. Open the file and run `Space fo` to build a function/class outline. Use `]q` and `[q` to jump between likely entry points.
2. Put the cursor on a suspicious function name and run `Space fI`. The report gives you likely definitions, references/callers, the current function context, and likely outgoing calls.
3. From inside a function, run `Space fO` to list what it calls. Jump to each callee with `]q`, then run `Space fd` on names that need deeper inspection.
4. Run `Space fT` across a narrow glob such as `src/**/*.php` or `app/**/*.sql` to find stale TODOs, workarounds, and known-risk comments.
5. Run `Space fh` with the same narrow glob to find legacy hotspots. Inspect each result manually; treat matches as review prompts.
6. If a `tags` file exists, run `Space fH` to verify Vim can see it, then use `Space ft` for more precise jumps.

Keep the glob narrow in very large repositories. Start with the subsystem you are investigating, then broaden only when the result set is manageable.

[Back to the overview](../README.md)
