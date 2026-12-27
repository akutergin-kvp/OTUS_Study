#!/usr/bin/env bash
set -euo pipefail

mkdir -p results
output_dir=$(mktemp -d results/run.XXXXXXXX)
printf 'Output directory: %s\n' "$output_dir"

for round in 1 2 3; do
    for direction in forward reverse; do
        options=""
        if [ "$direction" = reverse ]; then
            options="-R"
        fi

        for mode in direct tun tap; do
            case "$mode" in
                direct) target=192.168.56.10 ;;
                tun) target=10.77.10.1 ;;
                tap) target=10.77.20.1 ;;
            esac

            printf '%s %s run %s\n' "$mode" "$direction" "$round"
            vagrant ssh client -c "iperf3 -c $target -P 1 -t 20 -O 3 -J $options" \
                > "$output_dir/$mode-$direction-$round.json"
        done
    done
done