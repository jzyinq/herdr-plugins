# copy-pane-link

Copies a link to the focused pane, `herdr://pane/<pane_id>` (e.g.
`herdr://pane/wQ:p1Y`), to the clipboard and shows a notification.

Neovim's `gx` (in `jzyinq/nvchad-custom`, `lua/custom/herdr_link.lua`) opens
such a link by focusing that pane's tab and the pane, through the Herdr socket.

Pane IDs last as long as the Herdr server: after a server restart an old link
points nowhere.

Needs `jq` and a clipboard tool (`pbcopy`, `wl-copy`, `xclip` or `xsel`).

## Key binding

In `~/.config/herdr/config.toml`:

```toml
[[keys.command]]
key = "prefix+l"
type = "plugin_action"
command = "local.copy-pane-link.copy"
description = "copy pane link"
```
