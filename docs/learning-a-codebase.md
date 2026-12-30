# Learn a codebase

From the repository or extracted ZIP, change into demo/legacy-app. Start
Vim with your installed configuration using `vim main.py`. With the ZIP
you can also use `vim -u ../../.vimrc main.py`. No project scripts need
to run. Keep the project root as the startup directory.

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
