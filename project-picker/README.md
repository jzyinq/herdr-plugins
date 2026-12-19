# Herdr Project Picker

A popup with a fuzzy list of project directories: favorites (★) first, then
the rest, each group newest first.

| Key | In the project list | In the file list |
|---|---|---|
| `enter` | Copy the project's absolute path | Copy the file's or directory's absolute path |
| `alt-enter` | `cd` to the project in the pane that was focused when the popup opened | `cd` to the picked directory, or to the directory holding the picked file |
| `ctrl-o` | Open a new tab in the project, in the current workspace | File: new tab in the project with the file open in the editor. Directory: new tab in it |
| `alt-o` | Like `ctrl-o`, but first pick where: an open workspace (new tab there) or a new workspace named after the project directory | Same |
| `tab` | Switch to the files inside the project | |
| `ctrl-f` | Toggle the project as a favorite | |
| `esc` | Close | Back to the project list |

`alt-enter` types `cd <dir>` into the focused pane through `herdr pane run`,
so it only does something useful when a shell prompt owns that pane's
foreground; in an agent pane the text goes to the agent instead.

`ctrl+enter` would be the natural key, but Herdr delivers it to a pane as a
plain Enter unless the pane's app requests kitty keyboard input, which fzf
never does — `alt+enter` is the closest chord a pane can tell apart.

## Requirements

Required:

| Tool | Used for | Ubuntu / Debian | macOS |
|---|---|---|---|
| Herdr 0.9 or newer | popup panes | | |
| `fzf` 0.31 or newer | the picker | `apt install fzf` (24.04 or newer; older releases ship too old a version, install from [junegunn/fzf](https://github.com/junegunn/fzf)) | `brew install fzf` |
| `jq` | reading Herdr's replies | `apt install jq` | `brew install jq` |

`enter` copies via OSC 52, which Herdr relays to the attached terminal, so no
clipboard tool is needed — the copy lands on the machine the terminal runs on
even over SSH. Your terminal must accept OSC 52 writes (kitty, foot, wezterm,
iTerm2 and recent Windows Terminal do; xterm needs `allowExternalProtocols`).

Optional:

| Tool | Used for | Ubuntu / Debian | macOS |
|---|---|---|---|
| a clipboard tool | also filling the *server-side* clipboard when Herdr runs on a desktop session: OSC 52 alone leaves a headless server untouched | X11: `apt install xclip` (or `xsel`). Wayland: `apt install wl-clipboard` | built in (`pbcopy`) |
| `fd` | The file list: respects `.gitignore`. Without it the picker uses `find` and lists ignored files too | `apt install fd-find` (the binary is `fdfind`; both names work) | `brew install fd` |
| `nvim` | `ctrl-o` on a file. Set `$EDITOR` to use another editor | `apt install neovim` | `brew install neovim` |

Everything on Ubuntu in one go:

```sh
sudo apt install fzf jq fd-find neovim
```

The picker looks for the tools in Herdr's `PATH`, then in `~/.fzf/bin`,
`~/.local/bin`, `/opt/homebrew/bin` and `/usr/local/bin`.

## Install

```sh
herdr plugin install jzyinq/herdr-plugins/project-picker
```

## Configure

Without a config the picker lists `~/projects/*/*`. To change that, list globs
in `dirs.conf` in Herdr's per-plugin config dir:

```sh
cfg=$(herdr plugin config-dir local.project-picker)
mkdir -p "$cfg" && cp dirs.conf.example "$cfg/dirs.conf"
```

One glob per line; every directory it matches is listed. A leading `~` is your
home directory.

Favorites are kept in `favorites` in the same directory, one absolute path per
line.

Bind a key in Herdr's `config.toml`, then run `herdr server reload-config`:

```toml
[[keys.command]]
key = "prefix+j"
type = "plugin_action"
command = "local.project-picker.open"
description = "project picker"
```
