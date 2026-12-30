# Choose your next task

Open a file from the repository root. Press Esc, then Space, uppercase P
and lowercase d. Press Tab in the project dashboard to switch between
all actions and a short task list. Use the key on the left or select
a row with j and k and press Enter. Press q to close a picker.

![The dashboard task view in a terminal](../assets/tasks.png)

## Start with a question

| Question | Dashboard key | Next step |
| --- | --- | --- |
| Where should I start? | B | [Choose a playbook](playbooks.md) |
| What imports this file? | M | [Follow the map](dependency-map.md) |
| What needs attention? | H | [Inspect maintenance evidence](assessment.md) |
| Why does this line matter? | n | [Record a finding](notebook.md) |
| What have I learned? | N or X | [Browse notes or draft a report](notebook.md#export-a-report) |
| What changed on disk? | i | [Inspect unstaged changes](change-review.md) |
| What will I commit? | I | [Review the index](change-review.md) |

Use f to filter or r to clear a filter. Tab clears the filter when changing
views. Lowercase h still opens Vim health diagnostics. From a source file
you can also use `Space Pw` for a panel or `Space a` for the command palette.

## Why a task may be absent

The task list hides notebook actions in private mode or with a zero note
limit. Git review appears with an installed Git executable and Vim job
support. Launch it at a trusted repository root. Other tasks work offline
without Git. Opening the dashboard does not scan source files.

## Try it on the demo

[Launch the customer example](learning-a-codebase.md). In the task view
press M to follow the controller import. Press o to inspect the statement,
then `Space Pn` to explain the link in your own words. Open the dashboard
again and press X. Read your finding in the Markdown draft and use
`:q` to discard the untouched draft.
