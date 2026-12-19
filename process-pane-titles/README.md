# Herdr Process Tab Titles

This plugin gives each tab a short automatic label based on the focused pane's
foreground process. For example, `nvim path/to/file` becomes `nvim`.

It renames tabs, not panes.

## Requirements

- Herdr 0.7 or newer
- `jq`
- `socat`

The plugin uses Herdr's Unix socket API directly; the Herdr CLI does not need
to provide JSON output flags.

## Install

```sh
herdr plugin install jzyinq/herdr-plugins/process-pane-titles   # or, for development:
herdr plugin link /path/to/herdr-plugins/process-pane-titles
```

The plugin polls every two seconds because foreground-process changes are not
currently exposed as a dedicated plugin event. It renames the tab itself, so a
name you gave a tab by hand is replaced when its foreground process changes.

Unlink it with:

```sh
herdr plugin unlink local.process-pane-titles
```
