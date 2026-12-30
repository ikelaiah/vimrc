# Assess repository maintenance

Press `Space Ph` in a project to open a read-only inventory. Choose a
category with Enter, then p to preview a row. Press q to return. From the
summary, use f to filter, r to rescan and m to draft a Markdown inventory
of all categories. Save it explicitly with `:write ~/assessment.md`.
Review filenames before sharing. The draft omits source lines.

![The five categories in the demo project](../assets/assessment.png)

## Decide what to inspect

| Category | Question to ask |
| --- | --- |
| Maintenance markers | Which comments still describe work to do? |
| Unresolved or ambiguous imports | Is the module external, generated or outside the index? |
| Shared dependencies | Which files have at least two distinct possible importers? |
| Large indexed files | Is a file generated, or does it mix unrelated responsibilities? |
| Possible test files | Which behaviours do the named test files actually exercise? |

In [the customer demo](learning-a-codebase.md), inspect the maintenance
marker in customer_repository.py. Compare it with the SQL view and the
candidate test file. Use the [dependency map](dependency-map.md) to check
which entry point and tests import the controller. Record any questions in
the [notebook](notebook.md).

## Understand the limits

Counts cover supported saved files within the analysis limits. A partial
label means a limit was reached. The maintenance scan skips unsaved files.
Other categories reflect disk content. External imports often appear
unresolved. A test-like name proves neither coverage nor passing tests.

Large files default to 65,536 bytes or more. Set
`g:corporate_safe_assessment_bytes` before startup to adjust this threshold.
Files larger than the analysis size limit are excluded altogether.
Use `:CorporateSafeHealth` for Vim installation diagnostics.
