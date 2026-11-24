#!/bin/sh
# Usage: start.sh [timeout_seconds] [conf_file]
# Detaches restore.sh so Herdr's short-lived startup hook / action returns immediately.
set -eu

plugin_dir=${HERDR_PLUGIN_ROOT:-$(cd "$(dirname "$0")" && pwd)}
state_dir=${HERDR_PLUGIN_STATE_DIR:-${TMPDIR:-/tmp}/herdr-pane-restore}
mkdir -p "$state_dir"

# Skip if a previous run is still waiting for panes.
if [ -f "$state_dir/pid" ]; then
    old_pid=$(cat "$state_dir/pid" 2>/dev/null || true)
    if [ -n "$old_pid" ] && kill -0 "$old_pid" 2>/dev/null; then
        exit 0
    fi
fi

nohup bash "$plugin_dir/restore.sh" "${1:-90}" "${2:-$plugin_dir/panes.conf}" \
    </dev/null >>"$state_dir/restore.log" 2>&1 &
printf '%s\n' "$!" >"$state_dir/pid"
