# Corporate-Safe Vim

[Try the guided demo](learning-a-codebase.md) to trace a customer lookup from Python to SQL, find a missing test and record your findings.

## Your first investigation

1. [Install the configuration](installation.md) and open Vim from the project root. To practise without changing your setup, [use the bundled demo](learning-a-codebase.md).
2. Press `Esc`, then `Space Pg` to open the guide. Press Space, uppercase P and lowercase g in sequence. Choose a step with Enter and return with q.
3. Open a source file. Press `Space Pn` to [record a finding](notebook.md) and `Space PN` to revisit it.

![The exploration guide open below the customer lookup in Vim](../assets/guide.png)

## Choose a task

Press `Space Pd`, then Tab to [choose a task inside Vim](tasks.md).

| Task | Start in Vim | Guide |
| --- | --- | --- |
| Find where the application starts | `Space Pe` | [Explore the repository](projects.md) |
| Trace callers and related tests | `Space Ia` | [Investigate a change](investigation.md) |
| Find which queries read a table | `Space Iq` | [Explore SQL](investigation.md#explore-sql) |
| Review a replacement before editing | `Space rr` | [Preview and undo](search.md) |
| Work through old TODOs | `Space Im` | [Review maintenance notes](maintenance.md) |
| Record and revisit findings | `Space Pn` and `Space PN` | [Investigation notebook](notebook.md) |
| Draft a report | `Space PX` | [Export Markdown](notebook.md#export-a-report) |
| Review Git changes | `Space Gi` | [Review Git changes](change-review.md) |
| Navigate dependencies | `Space PM` | [Navigate dependencies](dependency-map.md) |
| Follow a playbook | `Space Pb` | [Follow a playbook](playbooks.md) |
| Assess repository maintenance | `Space Ph` | [Assess repository maintenance](assessment.md) |
| Choose your next task | `Space Pd` | [Choose your next task](tasks.md) |
| Keep settings across upgrades | `Space Uc` | [Personalise Vim](personalisation.md) |

## Keep these handy

[Keyboard reference](keyboard.md) · [Troubleshooting](troubleshooting.md) · [Download Vim configuration](https://github.com/ikelaiah/vimrc/releases/latest)
