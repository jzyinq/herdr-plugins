# copy-cwd

Copies the focused pane's working directory to the clipboard. It follows the
program running in the pane, so after a `cd` in a subshell you get the
directory you are actually in.

## Requirements

- Herdr 0.9 or newer
- `jq`

The copy goes out as OSC 52 through a pane, so it works over SSH without any
clipboard tool, as long as your terminal accepts OSC 52. `pbcopy`, `wl-copy`,
`xclip` or `xsel` on the server fill that machine's own clipboard too when
Herdr runs on a desktop.

## Install

```sh
herdr plugin install jzyinq/herdr-plugins/copy-cwd
```

## Key binding

In `~/.config/herdr/config.toml`, with any free key:

```toml
[[keys.command]]
key = "prefix+y"
type = "plugin_action"
command = "local.copy-cwd.copy"
description = "copy working directory"
```
