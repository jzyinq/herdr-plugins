#!/bin/sh
set -eu

plugin_dir=${HERDR_PLUGIN_ROOT:-$(dirname "$0")}
state_dir=${HERDR_PLUGIN_STATE_DIR:-${TMPDIR:-/tmp}/herdr-process-pane-titles}
mkdir -p "$state_dir"

# The watcher handles refreshes continuously; this event hook wakes it early.
touch "$state_dir/wake"

# Run an immediate refresh for installations where the watcher is not active.
sh "$plugin_dir/update.sh" >/dev/null 2>&1 || true
