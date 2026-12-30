# Corporate-Safe Vim

Learn an unfamiliar codebase with a single vimrc. The editor works offline on Vim 8.2 or later, without a plugin manager.

![Guided exploration in Vim](../assets/guide.png)

## Try your first investigation

[Install the configuration](installation.md), open a source file and press **Space**, then uppercase **P**, then lowercase **g**. Choose a step with Enter. Press q to return.

[Follow a customer lookup from Python to SQL](learning-a-codebase.md) in the included demo. No database connection required.

## What do you want to do?

| Task | Start in Vim | Guide |
| --- | --- | --- |
| Find where the application starts | `Space Pe` | [Explore the repository](projects.md) |
| Trace callers and related tests | `Space Ia` | [Investigate a change](investigation.md) |
| Find which queries read a table | `Space Iq` | [Explore SQL](investigation.md#explore-sql) |
| Review a replacement before editing | `Space rr` | [Preview and undo](search.md) |
| Work through old TODOs | `Space Im` | [Review maintenance notes](maintenance.md) |
| Record and revisit findings | `Space Pn` and `Space PN` | [Investigation notebook](notebook.md) |
| Draft a report | `Space PX` | [Export Markdown](notebook.md#export-a-report) |
| Keep settings across upgrades | `Space Uc` | [Personalise Vim](personalisation.md) |

## Keep these handy

[Keyboard reference](keyboard.md) · [Troubleshooting](troubleshooting.md) · [Download Vim configuration](https://github.com/ikelaiah/vimrc/releases/latest)
