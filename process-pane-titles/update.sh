#!/bin/sh
set -eu

socket=${HERDR_SOCKET_PATH:?HERDR_SOCKET_PATH is required}
state_dir=${HERDR_PLUGIN_STATE_DIR:-${TMPDIR:-/tmp}/herdr-process-pane-titles}
cache="$state_dir/titles"
tab=$(printf '\t')
mkdir -p "$state_dir"
touch "$cache"

request() {
    request_id=$$
    printf '{"id":"%s","method":"%s","params":%s}\n' "$request_id" "$1" "$2" |
        socat - UNIX-CONNECT:"$socket"
}

panes=$(request pane.list '{}' 2>/dev/null || true)
[ -n "$panes" ] || exit 0

printf '%s\n' "$panes" |
    jq -r '(.result.panes // .result // [])[] | [.tab_id, .pane_id, (.focused // false)] | @tsv' |
    while IFS=$tab read -r tab_id pane_id focused; do
        [ "$focused" = "true" ] || continue
        if [ -z "$tab_id" ] || [ -z "$pane_id" ]; then continue; fi

        process_json=$(request pane.process_info "{\"pane_id\":\"$pane_id\"}" 2>/dev/null || true)
        process_name=$(printf '%s' "$process_json" |
            jq -r '(.result.process_info.foreground_processes // .result.foreground_processes // .result.processes // []) | .[0] // {} | (.name // .command // .argv[0] // "") | split("/")[-1] | split(" ")[0]' 2>/dev/null || true)
        if [ -z "$process_name" ] || [ "$process_name" = "null" ]; then continue; fi

        previous=$(awk -F '\t' -v tab="$tab_id" '$1 == tab { print $2 }' "$cache")
        [ "$previous" = "$process_name" ] && continue

        request tab.rename "{\"tab_id\":\"$tab_id\",\"label\":\"$process_name\"}" >/dev/null 2>&1 || continue

        tmp="$cache.tmp.$$"
        awk -F '\t' -v tab="$tab_id" '$1 != tab' "$cache" >"$tmp"
        printf '%s\t%s\n' "$tab_id" "$process_name" >>"$tmp"
        mv "$tmp" "$cache"
    done
