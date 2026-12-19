#!/bin/sh
set -eu

# Copy a markdown link to the focused pane to the clipboard.
#
# OSC 52 is what delivers the text: Herdr relays it from pane output to the
# attached terminal, so the copy lands in the clipboard of the machine the
# terminal runs on even when Herdr itself sits on a headless box behind SSH.
# A local clipboard tool (pbcopy, wl-copy, xclip, xsel) is tried on top of
# that, best effort, for sessions that run where a clipboard exists.
#
# The OSC 52 has to come from pane output, not from a command the server
# spawns in the background, so the plugin action only dispatches:
#   copy-pane-link.sh dispatch  the action: open the tiny `copy` pane,
#                               handing it the focused pane's id through env
#   copy-pane-link.sh copy      inside that pane: build the link, emit OSC 52

herdr=${HERDR_BIN_PATH:-herdr}

if [ "${1:-copy}" = dispatch ]; then
  # Herdr passes the focused pane via HERDR_PANE_ID or the plugin context JSON.
  pane=${HERDR_PANE_ID:-}
  if [ -z "$pane" ] && [ -n "${HERDR_PLUGIN_CONTEXT_JSON:-}" ]; then
    pane=$(printf '%s' "$HERDR_PLUGIN_CONTEXT_JSON" | jq -r '.focused_pane_id // empty')
  fi
  # Pane IDs (e.g. wQ:p1Y) never contain spaces, so these two expansions stay
  # whole words (or vanish together) without quoting.
  # shellcheck disable=SC2086
  exec "$herdr" plugin pane open --plugin local.copy-pane-link --entrypoint copy \
    ${pane:+--env} ${pane:+COPY_PANE_LINK_PANE=$pane}
fi

pane=${COPY_PANE_LINK_PANE:-${HERDR_PANE_ID:-}}
if [ -n "$pane" ]; then
  pane_json=$("$herdr" pane get "$pane" 2>/dev/null || true)
else
  pane_json=$("$herdr" pane current 2>/dev/null || true)
  pane=$(printf '%s' "$pane_json" | jq -r '.result.pane.pane_id // empty' 2>/dev/null || true)
fi
[ -n "$pane" ] || {
  printf 'copy-pane-link: no focused pane\n' >&2
  exit 1
}

# Pane IDs (e.g. wQ:p1Y) last as long as the Herdr server; a link can go stale after a restart.
url="herdr://pane/$pane"

# Link text: the pane's own label, else its terminal title (an agent's task title), else the tab label.
name=$(printf '%s' "$pane_json" | jq -r '.result.pane | (.label // "") as $l | if $l != "" then $l else (.terminal_title_stripped // "") end' 2>/dev/null || true)
if [ -z "$name" ]; then
  tab=$(printf '%s' "$pane_json" | jq -r '.result.pane.tab_id // empty' 2>/dev/null || true)
  [ -z "$tab" ] || name=$("$herdr" tab get "$tab" 2>/dev/null | jq -r '.result.tab.label // empty' || true)
fi
[ -n "$name" ] || name=$pane

# One line, at most 60 characters, with markdown's link syntax escaped so the title cannot end the link early.
name=$(printf '%s' "$name" | jq -Rrs 'gsub("[[:space:][:cntrl:]]+"; " ") | sub("^ "; "") | sub(" $"; "") | .[0:60] | gsub("(?<c>[][\\\\<>|])"; "\\\(.c)")')
link="[$name]($url)"

# `base64 -w0` is GNU-only; tr works on both Linux and macOS.
printf '\033]52;c;%s\007' "$(printf '%s' "$link" | base64 | tr -d '\n')"

# setsid: xclip and wl-copy keep serving the selection after this pane is gone.
if command -v pbcopy >/dev/null 2>&1; then
  printf '%s' "$link" | pbcopy || true
elif [ -n "${WAYLAND_DISPLAY:-}" ] && command -v wl-copy >/dev/null 2>&1; then
  printf '%s' "$link" | setsid -w wl-copy || true
elif command -v xclip >/dev/null 2>&1; then
  printf '%s' "$link" | setsid -w xclip -selection clipboard >/dev/null 2>&1 || true
elif command -v xsel >/dev/null 2>&1; then
  printf '%s' "$link" | setsid -w xsel --clipboard --input || true
fi

printf 'copied %s\n' "$link"
"$herdr" notification show "Copied pane link" --body "$link" --sound none >/dev/null 2>&1 || true
sleep 0.4
