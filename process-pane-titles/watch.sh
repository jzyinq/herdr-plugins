#!/bin/sh
set -eu

plugin_dir=${HERDR_PLUGIN_ROOT:-$(dirname "$0")}

while :; do
    sh "$plugin_dir/update.sh" || true
    sleep 2
done
