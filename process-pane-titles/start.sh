#!/bin/sh
set -eu

plugin_dir=${HERDR_PLUGIN_ROOT:-$(dirname "$0")}
state_dir=${HERDR_PLUGIN_STATE_DIR:-${TMPDIR:-/tmp}/herdr-process-pane-titles}
mkdir -p "$state_dir"

# Startup hooks are short-lived in Herdr. Start the watcher independently.
if [ -f "$state_dir/pid" ]; then
    old_pid=$(cat "$state_dir/pid" 2>/dev/null || true)
    if [ -n "$old_pid" ] && kill -0 "$old_pid" 2>/dev/null; then
        exit 0
    fi
fi

nohup sh "$plugin_dir/watch.sh" </dev/null >>"$state_dir/watch.log" 2>&1 &
printf '%s\n' "$!" >"$state_dir/pid"
