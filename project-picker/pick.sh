#!/bin/sh
# Fuzzy-pick a project directory.
#   enter   copy its absolute path to the clipboard
#   ctrl-o  open a new tab in it
# `pick.sh --list` only prints the candidates (newest first).
set -eu

herdr=${HERDR_BIN_PATH:-herdr}
conf=${HERDR_PLUGIN_CONFIG_DIR:-}/dirs.conf

# One glob per line; every matching directory is a candidate.
patterns() {
  if [ -r "$conf" ]; then
    grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$conf" || true
  else
    printf '%s\n' '~/projects/*/*'
  fi
}

list() {
  old_ifs=$IFS
  IFS='
'
  set --
  for pat in $(set -f; patterns); do
    case $pat in
      '~'/*) pat=$HOME${pat#'~'} ;;
    esac
    for dir in $pat; do
      [ -d "$dir" ] && set -- "$@" "${dir%/}"
    done
  done
  IFS=$old_ifs
  [ $# -gt 0 ] || return 0
  # Newest first, like `ls -t`; a directory matched twice is listed once.
  ls -1dt -- "$@" | awk -v home="$HOME" '
    !seen[$0]++ { if (index($0, home "/") == 1) $0 = "~" substr($0, length(home) + 1); print }'
}

copy() {
  # setsid: xclip and wl-copy keep serving the selection after the popup's
  # terminal is gone.
  if command -v pbcopy >/dev/null 2>&1; then
    printf '%s' "$1" | pbcopy
  elif [ -n "${WAYLAND_DISPLAY:-}" ] && command -v wl-copy >/dev/null 2>&1; then
    printf '%s' "$1" | setsid -w wl-copy
  elif command -v xclip >/dev/null 2>&1; then
    printf '%s' "$1" | setsid -w xclip -selection clipboard >/dev/null 2>&1
  elif command -v xsel >/dev/null 2>&1; then
    printf '%s' "$1" | setsid -w xsel --clipboard --input
  else
    fail "no clipboard tool found (pbcopy, wl-copy, xclip, xsel)"
  fi
}

fail() {
  printf 'project-picker: %s\n\npress enter to close' "$1" >&2
  read -r _ || true
  exit 1
}

if [ "${1:-}" = --list ]; then
  list
  exit 0
fi

# Herdr starts plugin panes without the interactive shell's PATH.
PATH=$PATH:$HOME/.fzf/bin:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin
command -v fzf >/dev/null 2>&1 || fail "fzf not found in PATH"

out=$(list | fzf --expect=ctrl-o --scheme=path --layout=reverse \
  --prompt='project> ' \
  --header='enter: copy path · ctrl-o: open in new tab') || exit 0

key=$(printf '%s\n' "$out" | sed -n 1p)
dir=$(printf '%s\n' "$out" | sed -n 2p)
[ -n "$dir" ] || exit 0
case $dir in
  '~'/*) dir=$HOME${dir#'~'} ;;
esac

case $key in
  ctrl-o)
    if [ -n "${HERDR_WORKSPACE_ID:-}" ]; then
      "$herdr" tab create --workspace "$HERDR_WORKSPACE_ID" --cwd "$dir" --focus >/dev/null
    else
      "$herdr" tab create --cwd "$dir" --focus >/dev/null
    fi
    ;;
  *)
    copy "$dir"
    ;;
esac
