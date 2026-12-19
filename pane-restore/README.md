# Herdr Pane Restore

Herdr resumes agent sessions after a restart, but plain panes come back as
fresh shells. This plugin restarts configured commands in labelled panes.

On every Herdr start it reads `panes.conf`, finds each pane by its label, and:

- does nothing if the expected process is already in the foreground,
- types the command if the pane's shell is idle at its prompt (seen idle on two
  consecutive polls, so rc files have finished loading),
- never types into any other foreground program; it waits, then gives up.

It retries for up to 90 seconds while panes are being restored.

## Requirements

- Herdr 0.9 or newer
- `bash` 4 or newer (macOS ships 3.2: `brew install bash`), `jq`

## Configure

The config lives outside the plugin, in Herdr's per-plugin config dir, so
plugin updates never overwrite it:

```sh
cfg=$(herdr plugin config-dir local.pane-restore)
mkdir -p "$cfg" && cp panes.conf.example "$cfg/panes.conf"
```

`panes.conf`, one pane per line:

```
# label | process name meaning "already running" | command typed into the shell
dev-daily | nvim   | dev-daily
gojira    | gojira | gojira worklogs
```

The command runs in the pane's interactive shell, so aliases and functions work.
Label a pane in the TUI with `prefix+shift+p`, or:

```sh
herdr pane rename <pane_id> <label>
```

## Install

```sh
herdr plugin install jzyinq/herdr-plugins/pane-restore   # or, for development:
herdr plugin link /path/to/herdr-plugins/pane-restore
```

Optional key binding in `~/.config/herdr/config.toml` to run it on demand:

```toml
[[keys.command]]
key = "prefix+r"
type = "plugin_action"
command = "local.pane-restore.restore"
description = "restore pane processes"
```

Log: `~/.local/state/herdr/plugins/local.pane-restore/restore.log`

Manual run with a custom timeout and config: `bash restore.sh 20 path/to/panes.conf`
(without a path it reads `panes.conf` from the config dir).
