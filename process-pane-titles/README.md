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

Make the scripts executable and link the plugin:

```sh
chmod +x start.sh refresh.sh watch.sh update.sh
herdr plugin link /path/to/herdr-process-pane-titles
```

The plugin polls every two seconds because foreground-process changes are not
currently exposed as a dedicated plugin event. It reports titles as metadata,
so an explicit title from another source can take precedence depending on the
Herdr version and renderer.

Unlink it with:

```sh
herdr plugin unlink local.process-pane-titles
```
