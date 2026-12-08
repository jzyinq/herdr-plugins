#!/bin/sh
set -eu

# Copy the focused pane's working directory to the clipboard.
#
# OSC 52 is what delivers the text: Herdr relays it from pane output to the
# attached terminal, so the copy lands in the clipboard of the machine the
# terminal runs on even when Herdr itself sits on a headless box behind SSH.
# A local clipboard tool (pbcopy, wl-copy, xclip, xsel) is tried on top of
# that, best effort, for sessions that run where a clipboard exists.
#
# The OSC 52 has to come from pane output, not from a command the server
# spawns in the background, so the plugin action only dispatches:
#   copy-cwd.sh dispatch  the action: open the tiny `copy` pane, handing it
#                         the focused pane's id through the env
#   copy-cwd.sh copy      inside that pane: read the directory, emit OSC 52

herdr=${HERDR_BIN_PATH:-herdr}

if [ "${1:-copy}" = dispatch ]; then
  # Herdr passes the focused pane via HERDR_PANE_ID or the plugin context JSON.
  pane=${HERDR_PANE_ID:-}
  if [ -z "$pane" ] && [ -n "${HERDR_PLUGIN_CONTEXT_JSON:-}" ]; then
    pane=$(printf '%s' "$HERDR_PLUGIN_CONTEXT_JSON" | jq -r '.focused_pane_id // empty')
  fi
  # Pane ids like "wF:p4" never contain spaces, so these two expansions stay
  # whole words (or vanish together) without quoting.
  # shellcheck disable=SC2086
  exec "$herdr" plugin pane open --plugin local.copy-cwd --entrypoint copy \
    ${pane:+--env} ${pane:+COPY_CWD_PANE=$pane}
fi

pane=${COPY_CWD_PANE:-${HERDR_PANE_ID:-}}
if [ -n "$pane" ]; then
  json=$("$herdr" pane get "$pane")
else
  json=$("$herdr" pane current)
fi

# foreground_cwd follows the running program (e.g. after `cd` in a subshell); fall back to the pane cwd.
dir=$(printf '%s' "$json" | jq -r '.result.pane.foreground_cwd // .result.pane.cwd // empty')
if [ -z "$dir" ]; then
  printf 'copy-cwd: could not read a working directory\n' >&2
  exit 1
fi

# `base64 -w0` is GNU-only; tr works on both Linux and macOS.
printf '\033]52;c;%s\007' "$(printf '%s' "$dir" | base64 | tr -d '\n')"

# setsid: xclip and wl-copy keep serving the selection after this pane is gone.
if command -v pbcopy >/dev/null 2>&1; then
  printf '%s' "$dir" | pbcopy || true
elif [ -n "${WAYLAND_DISPLAY:-}" ] && command -v wl-copy >/dev/null 2>&1; then
  printf '%s' "$dir" | setsid -w wl-copy || true
elif command -v xclip >/dev/null 2>&1; then
  printf '%s' "$dir" | setsid -w xclip -selection clipboard >/dev/null 2>&1 || true
elif command -v xsel >/dev/null 2>&1; then
  printf '%s' "$dir" | setsid -w xsel --clipboard --input || true
fi

printf 'copied %s\n' "$dir"
sleep 0.4
