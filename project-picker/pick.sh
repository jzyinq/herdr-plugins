#!/bin/sh
# Fuzzy-pick a project directory.
#   enter   copy its absolute path to the clipboard
#   ctrl-o  open a new tab in it
#   tab     pick a file or directory inside it instead: enter copies its
#           path, ctrl-o opens a tab (a file opens in $EDITOR, default nvim,
#           with the project as working directory), esc goes back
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
command -v jq >/dev/null 2>&1 || fail "jq not found in PATH"

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

# Files and directories inside project $1, relative to it.
entries() {
  (
    cd "$1" || exit 0
    if command -v fd >/dev/null 2>&1; then
      fd --hidden --exclude .git
    elif command -v fdfind >/dev/null 2>&1; then
      fdfind --hidden --exclude .git
    else
      find . -mindepth 1 -name .git -prune -o -print | sed 's|^\./||'
    fi
  )
}

quote() {
  printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"
}

# Open a tab in directory $1; with $2, edit that file there.
open_tab() {
  if [ -n "${HERDR_WORKSPACE_ID:-}" ]; then
    json=$("$herdr" tab create --workspace "$HERDR_WORKSPACE_ID" --cwd "$1" --focus)
  else
    json=$("$herdr" tab create --cwd "$1" --focus)
  fi
  [ -n "${2:-}" ] || return 0
  pane=$(printf '%s' "$json" | jq -r '.result.root_pane.pane_id // empty')
  [ -n "$pane" ] || fail "could not find the new tab's pane"
  "$herdr" pane run "$pane" "${EDITOR:-nvim} $(quote "$2")" >/dev/null
}

# Sets $key and $sel from fzf's --expect output; fails when nothing was picked.
choose() {
  out=$(fzf --scheme=path --layout=reverse "$@") || return 1
  key=$(printf '%s\n' "$out" | sed -n 1p)
  sel=$(printf '%s\n' "$out" | sed -n 2p)
  [ -n "$sel" ]
}

while :; do
  list >"$tmp"
  choose --expect=ctrl-o,tab --prompt='project> ' \
    --header='enter: copy path · ctrl-o: open in new tab · tab: browse files' <"$tmp" || exit 0
  case $sel in
    '~'/*) dir=$HOME${sel#'~'} ;;
    *) dir=$sel ;;
  esac

  case $key in
    ctrl-o) open_tab "$dir"; exit 0 ;;
    tab) ;;
    *) copy "$dir"; exit 0 ;;
  esac

  # Second stage: a file or directory inside the project. esc goes back.
  entries "$dir" >"$tmp"
  choose --expect=ctrl-o --prompt="${sel##*/}> " \
    --header='enter: copy path · ctrl-o: open in new tab (files in editor) · esc: back' <"$tmp" || continue
  path=$dir/${sel%/}
  case $key in
    ctrl-o)
      if [ -d "$path" ]; then
        open_tab "$path"
      else
        open_tab "$dir" "$sel"
      fi
      ;;
    *) copy "$path" ;;
  esac
  exit 0
done
