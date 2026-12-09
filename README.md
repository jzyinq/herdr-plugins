# herdr-plugins

Personal Herdr plugins, one per directory.

| Directory | Plugin ID | What it does |
|---|---|---|
| `pane-restore/` | `local.pane-restore` | Restarts configured commands in labelled panes after a Herdr restart |
| `copy-cwd/` | `local.copy-cwd` | Copies the focused pane's working directory to the clipboard |
| `copy-pane-link/` | `local.copy-pane-link` | Copies a markdown link (`[pane name](herdr://pane/<id>)`) to the focused pane; Neovim's `gx` jumps back to it |
| `process-pane-titles/` | `local.process-pane-titles` | Labels tabs with the focused pane's foreground process name |
| `project-picker/` | `local.project-picker` | fzf popup over project directories: enter copies the path, alt-enter cd's to it in the focused pane, ctrl-o opens a tab there, alt-o opens it in a chosen or new workspace, tab browses files inside the project |

`herdr-bar` lives in its own repo: `jzyinq/herdr-bar`.

## Install on a new machine

Needs GitHub access to this private repo (`gh auth login`; git uses
`gh auth git-credential`).

```sh
herdr plugin install jzyinq/herdr-plugins/pane-restore
herdr plugin install jzyinq/herdr-plugins/copy-cwd
herdr plugin install jzyinq/herdr-plugins/copy-pane-link
herdr plugin install jzyinq/herdr-plugins/process-pane-titles
herdr plugin install jzyinq/herdr-plugins/project-picker
```

Then copy `pane-restore/panes.conf.example` to
`$(herdr plugin config-dir local.pane-restore)/panes.conf` and edit it.

`copy-pane-link` needs a key binding: see `copy-pane-link/README.md`.

`project-picker` needs `fzf` and `jq`, plus a key binding: see
`project-picker/README.md`. Copies go out as OSC 52, so no clipboard tool is
required when the Herdr server runs headless (e.g. a box reached over SSH).

Update later with `herdr plugin update`.

## Development

On the main machine the plugins are linked from this checkout, so edits apply
immediately:

```sh
herdr plugin link ~/projects/private/herdr-plugins/<dir>
```

Every change, and every new plugin (as a new directory), is committed and
pushed here.
