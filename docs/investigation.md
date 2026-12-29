# Investigate a change

Start Vim at the project root. Use uppercase I after Space. The first
project investigation reads saved files on demand. The current-file
outline reads the open buffer, including unsaved edits.

## Try it

Open `demo/example.py` from the repository root. Press `Space Is`, then
`f`, type part of a name and press Enter to filter. Press `p` to preview
the saved source. Press Enter to jump to a definition. Place the cursor
on its name and press `Space Ia` to review possible effects of a change.

| Shortcut | Action |
| --- | --- |
| `Space I?` | Open investigation help |
| `Space Is` | Browse indexed symbols |
| `Space Io` | Browse declarations in this buffer |
| `Space Iu` | Rescan saved files and open the symbol list |
| `Space Ia` | Review change impact for the word under the cursor |
| `Space Ic` | Browse incoming and outgoing calls |
| `Space Ii` | Show likely callers |
| `Space IO` | Show outgoing calls for the selected name |
| `Space Id` | Inspect dependencies of this file |
| `Space It` | Find related tests by filename and symbol |
| `Space Ih` | Choose an investigation to reopen |
| `Space Ib` / `Space In` | Revisit the previous or next investigation |

## Read an impact report

The title counts likely definitions, reference lines, files containing
references, call candidates and distinct possible test files. The final
entries name up to three files with the most reference lines. Multiple
definitions are flagged as ambiguous. A caller can also appear under
references. Counts overlap.

Press `d` for definitions, `c` for callers, uppercase `R` for references,
`t` for tests or `a` for all evidence. A test filename such as
`test_bill.py`, `bill_test.py`, `bill.spec.js`, `bill.test.js` or
`BillTest.java` is a clue. A test reference means the source contains
the name. Neither establishes coverage. Inspect the line before editing.

In call lists, use `l` to follow a call and `b` to go back. Following
stops on cycles or after two steps by default. Enter opens source. Call
ownership is estimated from nearby declarations and Python indentation.
Calls inside strings, nested scopes and inline comments can be misleading.
Dynamic dispatch, multiline declarations and aliases may be missed.

## Dependencies and scope

Local results open a likely indexed file. Reverse references open the
importing line. Ambiguous and unresolved results open the source statement.
The scanner recognises simple Python imports, JavaScript and TypeScript
imports and require calls, PHP use and include statements, Java imports and
SQL object references. It checks names and paths without executing imports.
Package aliases, generated code and runtime resolution require manual review.

The declaration scanner covers common Python, JavaScript, TypeScript, PHP,
Java, SQL and shell declarations, Markdown headings and top-level YAML keys.
It skips unsupported extensions, binary files, files over the byte limit
and lines longer than 4,096 bytes. Results are text-based candidates.
Use the [legacy navigation tools](legacy-navigation.md) for additional
languages, tags and quickfix workflows.

## Settings and privacy

Set these options in your vimrc. Scope the glob to a subtree for large
projects. File expansion uses Vim's wildcard and ignore rules. The file
limit bounds analysis after wildcard expansion. Ctrl-C interrupts scanning.
A partial label indicates a scan or result limit was reached.

```vim
let g:corporate_safe_analysis_glob = '**/*'
let g:corporate_safe_analysis_max_bytes = 1048576
let g:corporate_safe_symbol_file_limit = 2000
let g:corporate_safe_symbol_limit = 5000
let g:corporate_safe_symbol_cache_seconds = 60
let g:corporate_safe_call_depth = 2
let g:corporate_safe_investigation_history_limit = 20
```

The symbol cache lives in memory. Writes clear it. Refresh with `Space Iu`
after external edits. A zero cache lifetime disables reuse. Relationship
views inspect saved text again when opened. Use `:CorporateSafeHealth`
for limits and counts. Investigation history stores names, file paths and
view types in memory. Clear it with `:CorporateSafeClearInvestigations`
or set the history limit to zero before starting Vim.

[Keyboard reference](keyboard.md) · [Back to overview](../README.md)

## Explore SQL

Press `Space Iq` or select Explore SQL usage in the workspace. The picker
shows likely definitions, reads, writes and calls in saved .sql files in
the analysis index. No database is contacted and no statement is executed.
Press f to filter, p to preview or Enter to jump to the identifier.

Try `:CorporateSafeSQL active_customers` from the demo root. Inspect both
the view definition and the read. Place the cursor on customers after
FROM and press `Space IQ` to look up that name. A short name can match
several schemas. Pass a qualified name such as `:CorporateSafeSQL dbo.customers`
for a narrower lookup. Names are compared without case or identifier quotes.

The scanner looks for common CREATE, SELECT FROM, JOIN, INSERT INTO,
UPDATE, DELETE FROM, MERGE INTO, ALTER TABLE, DROP TABLE, TRUNCATE TABLE,
CALL and EXEC forms. The keyword and target must be on the same line.
It masks ordinary single-quoted strings, -- comments and block comments.
Dynamic SQL, CTEs, aliases, embedded queries, nested comments, quoted
identifiers and dialect-specific syntax can produce missing or misleading
matches. Verify results against source. Long lines over 4096 bytes are
omitted. The symbol index limits and exclusions also apply. Use `Space Iu`
to refresh after external changes.
