#!/bin/sh
set -eu

# Herdr passes the focused pane via HERDR_PANE_ID or the plugin context JSON.
pane=${HERDR_PANE_ID:-}
if [ -z "$pane" ] && [ -n "${HERDR_PLUGIN_CONTEXT_JSON:-}" ]; then
  pane=$(printf '%s' "$HERDR_PLUGIN_CONTEXT_JSON" | jq -r '.focused_pane_id // empty')
fi
if [ -z "$pane" ]; then
  pane=$(herdr pane current | jq -r '.result.pane.pane_id // empty')
fi
[ -n "$pane" ] || exit 1

# Pane IDs (e.g. wQ:p1Y) last as long as the Herdr server; a link can go stale after a restart.
link="herdr://pane/$pane"

if command -v pbcopy >/dev/null 2>&1; then
  printf '%s' "$link" | pbcopy
elif [ -n "${WAYLAND_DISPLAY:-}" ] && command -v wl-copy >/dev/null 2>&1; then
  printf '%s' "$link" | wl-copy
elif command -v xclip >/dev/null 2>&1; then
  printf '%s' "$link" | xclip -selection clipboard
elif command -v xsel >/dev/null 2>&1; then
  printf '%s' "$link" | xsel --clipboard --input
else
  herdr notification show "Copy pane link" --body "no clipboard tool found" --sound none >/dev/null 2>&1 || true
  exit 1
fi

herdr notification show "Copied pane link" --body "$link" --sound none >/dev/null 2>&1 || true
