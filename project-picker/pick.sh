#!/bin/sh
# Fuzzy-pick a project directory.
#   enter      copy its absolute path to the clipboard (OSC 52, works over SSH)
#   alt-enter  cd to it in the pane that was focused when the popup opened
#   ctrl-o     open a new tab in it, in the current workspace
#   alt-o      pick the workspace to open that tab in, or a new workspace named
#              after the project
#   tab     pick a file or directory inside it instead; the same keys then
#           apply to that entry (a file opens in $EDITOR, default nvim, with
#           the project as working directory), esc goes back
#   ctrl-f  toggle it as a favorite; favorites are listed first
# `pick.sh --list` only prints the candidates.
set -eu

herdr=${HERDR_BIN_PATH:-herdr}
cfg=${HERDR_PLUGIN_CONFIG_DIR:-$HOME/.config/herdr/plugins/config/local.project-picker}
conf=$cfg/dirs.conf
favs=$cfg/favorites # absolute paths, one per line
self=$(cd "$(dirname "$0")" && pwd)/pick.sh

# One glob per line; every matching directory is a candidate.
patterns() {
  if [ -r "$conf" ]; then
    grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$conf" || true
  else
    # list() expands the tilde.
    # shellcheck disable=SC2088
    printf '%s\n' '~/projects/*/*'
  fi
}

list() {
  old_ifs=$IFS
  IFS='
'
  set --
  for pat in $(
    set -f
    patterns
  ); do
    case $pat in
      '~'/*) pat=$HOME${pat#'~'} ;;
    esac
    for dir in $pat; do
      [ -d "$dir" ] && set -- "$@" "${dir%/}"
    done
  done
  IFS=$old_ifs
  [ $# -gt 0 ] || return 0
  # "mark<TAB>path" per line. Favorites first, then the rest, each group
  # newest first like `ls -t`; a directory matched twice is listed once.
  # shellcheck disable=SC2012
  ls -1dt -- "$@" | awk -v home="$HOME" -v favs="$favs" '
    BEGIN { while ((getline line < favs) > 0) fav[line] = 1 }
    seen[$0]++ { next }
    {
      shown = $0
      if (index($0, home "/") == 1) shown = "~" substr($0, length(home) + 1)
      if ($0 in fav) print "★\t" shown
      else rest[n++] = " \t" shown
    }
    END { for (i = 0; i < n; i++) print rest[i] }'
}

# Absolute path of a listed directory.
expand() {
  case $1 in
    '~'/*) printf '%s\n' "$HOME${1#'~'}" ;;
    *) printf '%s\n' "$1" ;;
  esac
}

toggle_favorite() {
  dir=$(expand "$1")
  mkdir -p "$cfg"
  touch "$favs"
  if grep -Fxq -- "$dir" "$favs"; then
    grep -Fxv -- "$dir" "$favs" >"$favs.tmp" || true
    mv "$favs.tmp" "$favs"
  else
    printf '%s\n' "$dir" >>"$favs"
  fi
}

copy() {
  # OSC 52 first: Herdr relays it from this popup's output to the attached
  # terminal, so the copy lands on the terminal's clipboard even when the
  # Herdr server runs headless behind SSH.
  printf '\033]52;c;%s\007' "$(printf '%s' "$1" | base64 | tr -d '\n')"
  # The local clipboard tools are only a best-effort addition for sessions
  # running where a clipboard exists.
  # setsid: xclip and wl-copy keep serving the selection after the popup's
  # terminal is gone.
  if command -v pbcopy >/dev/null 2>&1; then
    printf '%s' "$1" | pbcopy || true
  elif [ -n "${WAYLAND_DISPLAY:-}" ] && command -v wl-copy >/dev/null 2>&1; then
    printf '%s' "$1" | setsid -w wl-copy || true
  elif command -v xclip >/dev/null 2>&1; then
    printf '%s' "$1" | setsid -w xclip -selection clipboard >/dev/null 2>&1 || true
  elif command -v xsel >/dev/null 2>&1; then
    printf '%s' "$1" | setsid -w xsel --clipboard --input || true
  fi
}

fail() {
  printf 'project-picker: %s\n\npress enter to close' "$1" >&2
  read -r _ || true
  exit 1
}

case ${1:-} in
  --list)
    list
    exit 0
    ;;
  --toggle-favorite)
    toggle_favorite "$2"
    exit 0
    ;;
esac

# Herdr starts plugin panes without the interactive shell's PATH.
PATH=$PATH:$HOME/.fzf/bin:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin
command -v fzf >/dev/null 2>&1 || fail "fzf not found in PATH"
command -v jq >/dev/null 2>&1 || fail "jq not found in PATH"

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

# The tiled pane that was focused when this popup opened; the popup itself
# is not a pane, its context JSON carries the caller's focused pane.
origin=$(printf '%s' "${HERDR_PLUGIN_CONTEXT_JSON:-}" |
  jq -r '.focused_pane_id // empty' 2>/dev/null || true)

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

# Two-line legend; a single line is truncated in the popup's 60% width.
keys='enter: copy · alt-enter: cd in focused pane · tab: files'
keys2='ctrl-o: new tab · alt-o: pick workspace · ctrl-f: favorite'

while :; do
  list >"$tmp"
  choose --expect=alt-enter,ctrl-o,alt-o,tab --prompt='project> ' \
    --delimiter='\t' --nth=2.. --tabstop=2 \
    --bind="ctrl-f:execute-silent(sh $(quote "$self") --toggle-favorite {2..})+reload(sh $(quote "$self") --list)" \
    --header="$keys
$keys2" <"$tmp" || exit 0
  dir=$(expand "${sel#*	}")
  name=${dir##*/}
  path=$dir   # what enter copies
  target=$dir # where a tab opens
  cddir=$dir  # where alt-enter cd's
  file=       # what the editor opens there

  if [ "$key" = tab ]; then
    # A file or directory inside the project. esc goes back.
    entries "$dir" >"$tmp"
    choose --expect=alt-enter,ctrl-o,alt-o --prompt="$name> " \
      --header='enter: copy · alt-enter: cd in focused pane · esc: back
ctrl-o: new tab · alt-o: pick workspace' <"$tmp" || continue
    path=$dir/${sel%/}
    if [ -d "$path" ]; then
      target=$path
      cddir=$path
    else
      file=$sel
      cddir=$(dirname "$path") # cd goes to the directory holding the file
    fi
  fi

  case $key in
    alt-enter)
      [ -n "$origin" ] || fail "no pane was focused when the picker opened"
      "$herdr" pane run "$origin" "cd $(quote "$cddir")" >/dev/null
      ;;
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
