# Learn a codebase

Trace a customer lookup from Python to SQL and find a missing test case.
You only need Vim. The demo runs without a database or Python interpreter.

## Open the demo

[Download the configuration ZIP](https://github.com/ikelaiah/vimrc/releases/latest)
named `corporate-safe-vim-<version>.zip` and extract it. The separate docs
ZIP contains the guides only. If you already have the repository, use that
folder instead.

Open a terminal in the extracted folder or repository. Run these commands
to use the bundled vimrc for this session and keep your own settings intact.

```sh
cd demo/legacy-app
vim -u ../../.vimrc main.py
```

If you installed Corporate-Safe Vim, use `vim main.py` from the same demo
directory. You should see a call to `show_customer(42)`. Press Esc to
enter Normal mode. Type each shortcut one key at a time, matching the case.

## Follow the customer lookup

1. Press `Space Pg` for the guide. Choose the first step and look for
   README.md. Press p to preview and q to close. Press `Space Pt` to
   examine the folders, then `Space Pe` to find main.py.
2. Press `Space Px`. Look for the import from controllers/customer.py
   to services/customer_service.py. Press p to inspect the statement
   and Enter to open the source. Press `Space Id` for file dependencies.
3. Press `Space Is`, then f and enter customer_name. Open the definition.
   Put the cursor on its name and press `Space Ic` to trace calls.
   Follow find_customer to the repository. The sample uses fixture data.
4. Use `Space rg` to search for active_customers in sql/*.sql. Read the
   view definition. Compare its active filter with the repository lookup.
5. On show_customer press `Space It` to find candidate tests. Inspect
   tests/test_customer.py. Which case is missing? Try an inactive record.
6. Use `Space fT` to look for maintenance notes. Before changing code,
   place the cursor on a name and press `Space Ia` to review impact.
   Use `Space rw` to preview a rename. Press q to leave without applying.
7. [Record the evidence and export a report](notebook.md#walkthrough-with-the-legacy-app)
   comparing inactive customer handling in Python, SQL and the tests.

## Terminal tips

Press q to dismiss a picker. Use the status words and bracketed labels
without colour. On narrow screens open a fresh picker for shorter hints.
Set `let g:corporate_safe_ascii = 1` for ASCII picker labels. Non-ASCII
characters appear as question marks in those labels. Source text, filtering
and file paths retain their original characters.

The overview uses filenames. The architecture view reads saved files in the
analysis scope. Both can be incomplete. Check the [limitations](projects.md)
and confirm findings against source and tests.
