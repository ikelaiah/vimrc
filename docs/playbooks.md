# Follow a playbook

Press `Space Pb` in a source file. Pick **First day**, **Trace a bug**,
**Review a change** or **Maintenance handoff**. Press Enter to open the
checklist. Each step runs only when you choose it.

![First day checklist with the first two steps marked complete](../assets/playbooks.png)

## Your first day

1. Open [the demo](learning-a-codebase.md). In First day, press Enter on
   the overview step. Inspect its results, then return to your source.
2. Reopen `Space Pb`. Press x to mark the step complete and advance.
   Press Enter on the entry point step and open main.py.
3. Return with `Space Pb`, mark the step, then follow the
   [dependency map](dependency-map.md) from the current file.
4. Continue through the symbol and test pickers. Choose your source file
   and place the cursor on the relevant name before running a step.

Press b to switch checklists, R to restart the current one or q to close.
Each tab remembers its position and marks until the tab closes. The
original one-shot guide remains available with `Space Pg`.

## Create a personal sequence

Add a dictionary to your [startup preferences](installation.md#separate-personal-preferences)
before the configuration loads. Restart Vim to apply it.

```vim
let g:corporate_safe_playbooks = {
      \ 'Verify customer lookup': ['entry', 'calls', 'sql', 'tests', 'note', 'report']
      \ }
```

Available steps are overview, entry, map, symbols, calls, sql, tests,
maintenance, impact, review, staged, note and report. Git review requires
an installed Git executable and Vim job support. The final two notebook
steps are unavailable when notes are disabled, including in private mode.

Names must be unique, at most 60 bytes, and different from the built-in
names. Each list contains 1 to 32 supported IDs. Invalid lists are ignored.
Playbooks do not load project files as configuration or accept arbitrary
commands. They never run tests, stage changes or save reports automatically.
