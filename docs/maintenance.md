# Review legacy maintenance notes

Open Vim in demo/legacy-app and press `Space Im`, or choose Maintenance
queue from `Space Pw`. This picker reads saved files in the analysis
index. It is independent of the quickfix list. For a glob-based quickfix
search across additional file types, use `Space fT`.

| Key | Action |
| --- | --- |
| f / r | Filter by marker, path or text / reset filter |
| p | Preview the original location |
| Enter / v / t | Inspect in a split, vertical split or tab |
| x | Toggle reviewed status for a note |
| u | Show pending notes only or restore all |
| q | Close and discard the review marks |

## Trace the inactive customer case

1. Look for TODO in customer_repository.py. Press Enter to inspect the
   repository. The fixture returns a customer by ID without checking active.
2. Place the cursor on find_customer. Press `Space Pk` to pin the line
   if history is enabled. Use `Space Ia` to inspect references and callers.
3. Use `:CorporateSafeSQL customers` and preview the active filter in
   customers.sql. Check whether the database and application agree.
4. Review tests/test_customer.py. Identify what should happen when the
   record exists and is inactive. Check that assumption with the owner
   before updating behaviour. Draft a regression test before editing code.
5. Close the source split to return to the queue. Mark the note reviewed
   with x. This leaves the TODO in the source. Reopening starts a fresh
   review. For a rename, [preview changes](search.md#review-a-replacement).

The queue finds the first TODO, FIXME, HACK, BUG, XXX, DEPRECATED or
WORKAROUND marker on each line, including prose and strings. It can miss
unsupported languages, excluded files and lines over 4096 bytes. The
symbol limits apply. Unsaved buffers are skipped at scan time. A changed
source line or newly modified buffer blocks the jump. Reopen after saving
and refresh the index with `Space Iu` after external file changes.
