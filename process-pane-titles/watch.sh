#!/bin/sh
set -eu

plugin_dir=${HERDR_PLUGIN_ROOT:-$(dirname "$0")}
state_dir=${HERDR_PLUGIN_STATE_DIR:-${TMPDIR:-/tmp}/herdr-process-pane-titles}

while :; do
    sh "$plugin_dir/update.sh" || true
    sleep 2
done
