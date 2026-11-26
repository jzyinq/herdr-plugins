#!/bin/sh
# Fuzzy-pick a project directory.
#   enter   copy its absolute path to the clipboard
#   ctrl-o  open a new tab in it, in the current workspace
#   alt-o   pick the workspace to open that tab in, or a new workspace named
#           after the project
#   tab     pick a file or directory inside it instead; the same keys then
#           apply to that entry (a file opens in $EDITOR, default nvim, with
#           the project as working directory), esc goes back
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

# Open directory $2 in workspace $1; with $3, edit that file there.
# $1 is a workspace id, "new" for a new workspace labelled $name, or empty
# for Herdr's focused workspace.
open_in() {
  case $1 in
    new) json=$("$herdr" workspace create --cwd "$2" --label "$name" --focus) ;;
    '') json=$("$herdr" tab create --cwd "$2" --focus) ;;
    *) json=$("$herdr" tab create --workspace "$1" --cwd "$2" --focus) ;;
  esac
  [ -n "${3:-}" ] || return 0
  pane=$(printf '%s' "$json" | jq -r '.result.root_pane.pane_id // empty')
  [ -n "$pane" ] || fail "could not find the new pane"
  "$herdr" pane run "$pane" "${EDITOR:-nvim} $(quote "$3")" >/dev/null
}

# "id<TAB>title" per line: the new-workspace entry, then the open workspaces.
workspaces() {
  printf 'new\t+ new workspace "%s"\n' "$name"
  "$herdr" workspace list |
    jq -r '.result.workspaces[] | [.workspace_id, "\(.number)  \(.label // "")"] | @tsv'
}

# Sets $key and $sel from fzf's --expect output; fails when nothing was picked.
choose() {
  out=$(fzf --scheme=path --layout=reverse "$@") || return 1
  key=$(printf '%s\n' "$out" | sed -n 1p)
  sel=$(printf '%s\n' "$out" | sed -n 2p)
  [ -n "$sel" ]
}

keys='enter: copy path · ctrl-o: open in new tab · alt-o: open in workspace…'

while :; do
  list >"$tmp"
  choose --expect=ctrl-o,alt-o,tab --prompt='project> ' \
    --header="$keys · tab: browse files" <"$tmp" || exit 0
  case $sel in
    '~'/*) dir=$HOME${sel#'~'} ;;
    *) dir=$sel ;;
  esac
  name=${dir##*/}
  path=$dir   # what enter copies
  target=$dir # where a tab opens
  file=       # what the editor opens there

  if [ "$key" = tab ]; then
    # A file or directory inside the project. esc goes back.
    entries "$dir" >"$tmp"
    choose --expect=ctrl-o,alt-o --prompt="$name> " \
      --header="$keys · esc: back" <"$tmp" || continue
    path=$dir/${sel%/}
    if [ -d "$path" ]; then
      target=$path
    else
      file=$sel
    fi
  fi

  case $key in
    ctrl-o) open_in "${HERDR_WORKSPACE_ID:-}" "$target" "$file" ;;
    alt-o)
      workspaces >"$tmp"
      choose --expect=alt-o --scheme=default --delimiter='\t' --with-nth=2.. \
        --prompt='workspace> ' --header='enter: open there · esc: back' <"$tmp" || continue
      open_in "${sel%%	*}" "$target" "$file"
      ;;
    *) copy "$path" ;;
  esac
  exit 0
done
