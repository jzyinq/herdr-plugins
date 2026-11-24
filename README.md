# herdr-plugins

Personal Herdr plugins, one per directory.

| Directory | Plugin ID | What it does |
|---|---|---|
| `pane-restore/` | `local.pane-restore` | Restarts configured commands in labelled panes after a Herdr restart |
| `copy-cwd/` | `local.copy-cwd` | Copies the focused pane's working directory to the clipboard |
| `process-pane-titles/` | `local.process-pane-titles` | Labels tabs with the focused pane's foreground process name |

`herdr-bar` lives in its own repo: `jzyinq/herdr-bar`.

## Install on a new machine

Needs GitHub access to this private repo (`gh auth login`; git uses
`gh auth git-credential`).

```sh
herdr plugin install jzyinq/herdr-plugins/pane-restore
herdr plugin install jzyinq/herdr-plugins/copy-cwd
herdr plugin install jzyinq/herdr-plugins/process-pane-titles
```

Then copy `pane-restore/panes.conf.example` to
`$(herdr plugin config-dir local.pane-restore)/panes.conf` and edit it.

Update later with `herdr plugin update`.

## Development

On the main machine the plugins are linked from this checkout, so edits apply
immediately:

```sh
herdr plugin link ~/projects/private/herdr-plugins/<dir>
```

Every change, and every new plugin (as a new directory), is committed and
pushed here.
