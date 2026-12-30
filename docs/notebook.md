# Capture your findings

Use the investigation notebook to keep a question beside the line that raised it.
Start Vim in the repository root. Notes belong to that startup project and
stay in memory unless you [enable persistence](#resume-an-investigation).

## Annotate a location

Place the cursor on a saved line and press `Space Pn`. Type a short finding
and press Enter. Repeat at the same file, line and byte column to revise it.
An empty answer cancels. Each note is one line of up to 2,048 bytes.

Open `Space PN` or choose **Investigation notebook** in `Space Pw`.
Uppercase N opens the list. Lowercase n records a finding.

![Four findings from the customer lookup in Vim](../assets/notebook.png)

| Key | Action |
| --- | --- |
| j or k | Select a finding |
| f or r | Filter by note or path, or reset the filter |
| p | Toggle a preview of the saved source |
| Enter | Open a verified location |
| e | Edit the selected note without changing its location |
| d | Delete the selected note immediately |
| x | Preview all findings as Markdown, including filtered-out notes |
| q | Close the list |

Adding a note pins the location when the [workspace trail](projects.md#exploration-workspace)
is enabled. Pins and notes have independent limits. Dropping a pin keeps
its note. Deleting a note leaves a plain pin until you remove it.

## Check a location

Vim compares a digest of the whole saved file when you open the list and
checks again before a jump. It reads only the referenced files on demand.
Even an unrelated edit can change the status.

| Status | Meaning |
| --- | --- |
| OK | The saved content matches the recorded digest. |
| CHANGED | The file changed or its buffer has unsaved edits. |
| MISSING | The original path no longer exists. |
| UNKNOWN | Vim cannot verify the location, for example after recording an unsaved edit, for files over 1 MiB or without SHA-256 support. |

Only OK locations open directly. Close and reopen the list to refresh it.
For a changed or renamed file, find the code manually, verify it and save
your edits. Use `Space Pn` at the correct location. If the location moved,
remove the old entry after confirming the new one. Vim never guesses a new line.

## Export a report

Press `Space PX` from a file or x in the notebook. The editable, unnamed
Markdown buffer includes all project findings in insertion order with
relative paths, line numbers, columns and statuses. It includes no source
excerpts. Add your conclusions under **Follow-up**.

![Markdown preview of the customer investigation](../assets/report.png)

Review paths and text before sharing. Save explicitly with
`:write ~/investigation.md` using an approved destination. Use `:q` to
close an untouched preview or `:q!` to discard edits. Editing a report
does not change your notebook. Saved exports are independent files.

## Resume an investigation

For the [separate preferences layout](installation.md#separate-personal-preferences),
put these lines in the starter before the distribution loads. With a single
vimrc, put them at the top and keep a copy for upgrades.

```vim
let g:corporate_safe_notebook_persist = 1
let g:corporate_safe_notebook_limit = 100
```

Restart Vim from the same project root. Open `Space PN` to resume.
New findings stop at the limit instead of evicting old ones. The default
is 100, the maximum is 1,000 and zero disables the notebook.

### Privacy and deletion

Persistence defaults to 0. The private profile disables the notebook.
With `g:corporate_safe_no_local_state = 1`, notes stay in memory.
When enabled, Vim saves changes to a project-specific `*.notebook.json`
in `~/.vim/sessions/` on Unix or `~/vimfiles/sessions/` on Windows.
The file contains the project root, absolute paths, coordinates, file
digests and your text in plain JSON. Never enter secrets.

Use one writer per project. If a save fails or the stored copy changes
in another session, export your in-memory findings before quitting.
Invalid data is preserved. Persistence requires JSON and SHA-256 support
and a writable state directory outside the project.

Run `:CorporateSafeClearNotebook!` to delete all findings for the current
project. Keep persistence enabled while clearing a saved notebook.
Switching persistence off leaves existing files on disk. Clear plain pins
with `:CorporateSafeClearTrail`. Delete saved Markdown reports separately.

## Walkthrough with the legacy app

From the extracted configuration ZIP, change into `demo/legacy-app` and run
`vim -u ../../.vimrc main.py`. With an installed configuration use
`vim main.py`. The demo needs no database, Python runtime or project scripts.

1. Press `Space Pe` to locate main.py. On the call to show_customer,
   press `Space Pn` and record “Start with customer 42.”
2. Follow show_customer through the [call hierarchy](investigation.md)
   to customer_name and find_customer. Inspect the return statement in
   repositories/customer_repository.py. Record “Lookup uses only the ID.”
3. Press `Space Iq` and open the active_customers view. On the WHERE
   clause record “The view requires an active customer.”
4. Return to show_customer and use `Space It` to inspect tests/test_customer.py.
   The tests cover known and missing IDs. On test_missing_customer record
   “Add an inactive customer case.”
5. Open `Space PN`, filter with f and type inactive. Press p to inspect
   the evidence. Reset with r and press x. Under **Follow-up**, ask
   whether an inactive customer should be hidden. The fixture only contains
   an active customer, so the current demo cannot settle that question.

[Continue exploring the demo](learning-a-codebase.md)
