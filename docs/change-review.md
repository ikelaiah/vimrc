# Review Git changes

Start Vim at the root of a trusted Git repository. Use `Space Gi` to compare
tracked files on disk with the index. Use `Space GI` to compare the index
with HEAD. Save your edits first. Untracked files, submodules and unsaved
buffers are outside these scopes. Git and Vim with +job are needed only
for this workflow.

![Reviewing changes to find_customer](../assets/review.png)

## Review one file at a time

| Key | Action |
| --- | --- |
| Enter | Open a saved file or view the staged snapshot |
| p or d | Preview the source or inspect the patch |
| c or a | List possible call sites or references by path and line |
| t or i | List candidate test files or imports |
| x or u | Toggle reviewed or show pending files |
| f or r | Filter or refresh the review and clear marks |
| n | Open a saved working file and record a notebook finding |
| m | Draft a Markdown checklist for the whole review |
| q | Close a preview or leave the dashboard |

The dashboard leaves quickfix alone. Marks live in the panel only.
A changed patch resets them on the next action. Refresh after edits to
other files. The report omits source and notebook contents. Review it
before using `:write ~/review.md`. The [notebook](notebook.md) has its
own export and privacy settings.

## Try the inactive customer example

1. In a disposable copy of demo/legacy-app, initialise Git with `git init`,
   then run `git add .` and `git commit -m baseline`. Use an existing
   approved Git identity. Open Vim at this root.
2. In repositories/customer_repository.py replace the return statement in
   find_customer with the two lines below, keeping the function indentation.

```python
    customer = CUSTOMERS.get(customer_id)
    return customer if customer and customer["active"] else None
```

3. Save the file and press `Space Gi`. Check d for the patch, then q and c
   for the caller in customer_service.py. Inspect tests/test_customer.py.
   The tests exercise the controller indirectly. A missing direct match
   does not establish missing coverage.
4. Decide how inactive IDs should behave before changing any real code.
   Use n to record the question. Return to the panel, press x then m.
5. In the disposable copy, stage the file with `git add repositories/customer_repository.py`.
   Compare `Space GI` with `Space Gi` after another saved edit.

## Limits and trust

Declarations on or preceding added lines are estimates. Deleted lines,
binary files, renames and unsupported languages can have no resolved symbol.
Counts group all detected names in each file. A name match can refer to
a different definition. Test candidates are tracked test files that mention
the name. No tests run. Staged searches read the index. Unstaged searches
use tracked working files. Git grep uses Git's tracked scope independently
of Vim's file picker. Review only trusted repositories and Git configuration.
External diff and text conversion are disabled. Git's normal clean filters
can still run. Temporary Git output is removed after reading.

The defaults are 100 files, 200 names and 1 MiB per patch or search output.
Set `g:corporate_safe_review_file_limit`, `g:corporate_safe_review_symbol_limit`
or `g:corporate_safe_review_diff_bytes` before startup. The symbol and
analysis size limits also apply. Partial results are labelled. Oversized
patches, control characters in paths and unresolved conflicts can stop
the review. Use [Git status or file diffs](git-workflow.md) for manual review.
