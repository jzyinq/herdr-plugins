# copy-pane-link

Copies a markdown link to the focused pane to the clipboard and shows a
notification:

```
[Herdr pane links from Neovim](herdr://pane/wQ:p1Y)
```

The link text is the pane's label if it has one, else its terminal title (for
an agent, its task title), else the tab label: one line, at most 60
characters, with `[ ] \ < > |` escaped.

The link is meant for notes: an editor can open it by focusing that pane
through the Herdr socket. The handler for `herdr://` links, for example for
Neovim's `gx`, is not part of this plugin.

Pane IDs last as long as the Herdr server: after a server restart an old link
points nowhere.

Needs `jq`. The copy rides out as OSC 52 through a pane, so it works over SSH
without any clipboard tool; `pbcopy`, `wl-copy`, `xclip` or `xsel` on the
server fill that machine's own clipboard too when Herdr runs on a desktop.

## Install

```sh
herdr plugin install jzyinq/herdr-plugins/copy-pane-link
```

## Key binding

In `~/.config/herdr/config.toml`:

```toml
[[keys.command]]
key = "prefix+l"
type = "plugin_action"
command = "local.copy-pane-link.copy"
description = "copy pane link"
```
