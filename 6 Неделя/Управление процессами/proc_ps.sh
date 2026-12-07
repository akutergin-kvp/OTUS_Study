#!/usr/bin/env bash

set -u

printf '%-8s %-8s %-6s %s\n' 'PID' 'PPID' 'STATE' 'COMMAND'

for proc_dir in /proc/[0-9]*; do
    [[ -r "$proc_dir/status" ]] || continue

    pid=${proc_dir##*/}
    ppid=''
    state=''
    name=''

    while IFS= read -r line; do
        case "$line" in
            Name:*)  name=${line#Name:};  name=${name#[$' \t']};;
            State:*) state=${line#State:}; state=${state#[$' \t']}; state=${state:0:1} ;;
            PPid:*)  ppid=${line#PPid:};  ppid=${ppid#[$' \t']} ;;
        esac
    done < "$proc_dir/status" 2>/dev/null

    [[ "$ppid" =~ ^[0-9]+$ && -n "$state" && -n "$name" ]] || continue

    command=''
    if [[ -r "$proc_dir/cmdline" ]]; then
        command=$(tr '\0\n\t' '   ' < "$proc_dir/cmdline" 2>/dev/null) || command=''
    fi
    command=${command% }
    [[ -n "$command" ]] || command="[$name]"

    printf '%s\t%s\t%s\t%s\n' "$pid" "$ppid" "$state" "$command"
done | sort -t $'\t' -k1,1n | awk -F '\t' '{
    printf "%-8s %-8s %-6s %s\n", $1, $2, $3, $4
}'