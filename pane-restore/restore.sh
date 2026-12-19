#!/usr/bin/env bash
# Usage: restore.sh [timeout_seconds] [conf_file]
# For each "label | process | command" line in the conf file, find the pane with
# that label and:
#   - do nothing if <process> is already in the pane's foreground,
#   - type <command> if the pane's shell is idle at its prompt,
#   - otherwise keep waiting (shell still starting, or another program in front).
# Gives up on panes still pending after the timeout. Never types into a program
# other than the shell.
set -u

timeout=${1:-90}
herdr=${HERDR_BIN_PATH:-herdr}
conf=${2:-${HERDR_PLUGIN_CONFIG_DIR:-$("$herdr" plugin config-dir local.pane-restore 2>/dev/null)}/panes.conf}

log() { printf '%s [pane-restore] %s\n' "$(date '+%F %T')" "$*"; }
trim() {
    local s=$1
    s=${s#"${s%%[![:space:]]*}"}
    printf '%s' "${s%"${s##*[![:space:]]}"}"
}

[[ -r $conf ]] || {
    log "no config at $conf (copy panes.conf.example there)"
    exit 0
}

declare -a labels procs cmds
while IFS='|' read -r label proc cmd; do
    label=$(trim "$label")
    [[ -z $label || $label == \#* ]] && continue
    labels+=("$label")
    procs+=("$(trim "$proc")")
    cmds+=("$(trim "$cmd")")
done <"$conf"
((${#labels[@]})) || {
    log "no entries in $conf"
    exit 0
}

declare -A finished idle_seen
deadline=$((SECONDS + timeout))
log "start: ${labels[*]} (timeout ${timeout}s)"

while ((SECONDS < deadline)); do
    panes=$("$herdr" pane list 2>/dev/null) || panes=''
    pending=0
    for i in "${!labels[@]}"; do
        label=${labels[i]} proc=${procs[i]} cmd=${cmds[i]}
        [[ -n ${finished[$label]:-} ]] && continue
        pending=1

        pane=$(jq -r --arg l "$label" \
            'first(.result.panes[]? | select(.label == $l) | .pane_id) // empty' <<<"$panes" 2>/dev/null)
        [[ -z $pane ]] && continue # pane not restored yet

        info=$("$herdr" pane process-info --pane "$pane" 2>/dev/null) || continue
        read -r shell_pid fg_pgid running < <(jq -r --arg p "$proc" '.result.process_info |
            "\(.shell_pid // 0) \(.foreground_process_group_id // -1) \(
              any(.foreground_processes[]?; .name == $p))"' <<<"$info")

        if [[ $running == true ]]; then
            log "$label ($pane): $proc already running"
            finished[$label]=1
        elif [[ $fg_pgid == "$shell_pid" ]]; then
            # Require the shell to be idle on two consecutive polls, so rc files have finished.
            if [[ -n ${idle_seen[$label]:-} ]]; then
                if "$herdr" pane run "$pane" "$cmd" >/dev/null; then
                    log "$label ($pane): started '$cmd'"
                else
                    log "$label ($pane): pane run failed"
                fi
                finished[$label]=1
            else
                idle_seen[$label]=1
            fi
        else
            unset 'idle_seen[$label]'
        fi
    done
    ((pending)) || {
        log "all done"
        exit 0
    }
    sleep 1
done

for label in "${labels[@]}"; do
    [[ -z ${finished[$label]:-} ]] && log "$label: gave up after ${timeout}s (pane missing or shell busy)"
done
exit 0
