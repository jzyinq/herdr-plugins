#!/bin/sh
set -eu

# Herdr passes the focused pane via HERDR_PANE_ID or the plugin context JSON.
pane=${HERDR_PANE_ID:-}
if [ -z "$pane" ] && [ -n "${HERDR_PLUGIN_CONTEXT_JSON:-}" ]; then
  pane=$(printf '%s' "$HERDR_PLUGIN_CONTEXT_JSON" | jq -r '.focused_pane_id // empty')
fi

if [ -n "$pane" ]; then
  json=$(herdr pane get "$pane")
else
  json=$(herdr pane current)
fi

# foreground_cwd follows the running program (e.g. after `cd` in a subshell); fall back to the pane cwd.
dir=$(printf '%s' "$json" | jq -r '.result.pane.foreground_cwd // .result.pane.cwd // empty')
[ -n "$dir" ] || exit 1

if command -v pbcopy >/dev/null 2>&1; then
  printf '%s' "$dir" | pbcopy
elif [ -n "${WAYLAND_DISPLAY:-}" ] && command -v wl-copy >/dev/null 2>&1; then
  printf '%s' "$dir" | wl-copy
elif command -v xclip >/dev/null 2>&1; then
  printf '%s' "$dir" | xclip -selection clipboard
elif command -v xsel >/dev/null 2>&1; then
  printf '%s' "$dir" | xsel --clipboard --input
else
  exit 1
fi
