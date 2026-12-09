# herdr-plugins

Personal Herdr plugins, one per top-level directory, each with its own
`herdr-plugin.toml`. Remote: `jzyinq/herdr-plugins` (private).

## Keep it in sync

- On this machine every plugin is **linked** from this checkout
  (`herdr plugin link ~/projects/private/herdr-plugins/<dir>`), so edits apply live.
- After any change to a plugin here: commit and push to `origin main`.
- A new plugin goes in a new directory here (not elsewhere), gets linked with
  `herdr plugin link`, gets a row in `README.md`, and is committed and pushed.
- Machine-specific config never goes in the repo: read it from
  `$HERDR_PLUGIN_CONFIG_DIR` (`herdr plugin config-dir <id>`) and ship a
  `*.example` file instead.
- `herdr-bar` is not here; it has its own public repo (`jzyinq/herdr-bar`).
