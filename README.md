# herdr-plugins

Small plugins for Herdr, written in plain shell. Each one lives in its own
directory and is installed on its own.

Part of [inq.pm](https://inq.pm).

| Plugin | What it does | Needs |
|---|---|---|
| [`pane-restore`](pane-restore/README.md) | Restarts configured commands in labelled panes after a Herdr restart | `bash` 4+, `jq` |
| [`project-picker`](project-picker/README.md) | fzf popup over your project directories: copy the path, `cd` to it, open it in a tab or workspace, or browse its files | `fzf`, `jq` |
| [`copy-cwd`](copy-cwd/README.md) | Copies the focused pane's working directory to the clipboard | `jq` |
| [`copy-pane-link`](copy-pane-link/README.md) | Copies a markdown link (`[pane name](herdr://pane/<id>)`) to the focused pane | `jq` |
| [`process-pane-titles`](process-pane-titles/README.md) | Names each tab after the process in its focused pane | `jq`, `socat` |

All of them run on Linux and macOS. `process-pane-titles` needs Herdr 0.7 or
newer, the others 0.9 or newer.

## Install

Install the ones you want:

```sh
herdr plugin install jzyinq/herdr-plugins/pane-restore
herdr plugin install jzyinq/herdr-plugins/project-picker
herdr plugin install jzyinq/herdr-plugins/copy-cwd
herdr plugin install jzyinq/herdr-plugins/copy-pane-link
herdr plugin install jzyinq/herdr-plugins/process-pane-titles
```

Each plugin's README covers its configuration and key binding. Update later
with `herdr plugin update`.

See also [herdr-bar](https://github.com/jzyinq/herdr-bar), which has its own
repository.

## Development

Link a plugin from a clone, so edits apply right away:

```sh
herdr plugin link /path/to/herdr-plugins/<plugin>
```

CI runs these checks on every push and pull request:

```sh
shellcheck */*.sh
shfmt -d .
```

Each plugin has its own version in its `herdr-plugin.toml`; raise it when the
plugin changes.

## License

[MIT](LICENSE)
