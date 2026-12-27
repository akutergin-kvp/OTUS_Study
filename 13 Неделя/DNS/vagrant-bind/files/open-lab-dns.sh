#!/usr/bin/env bash
set -euo pipefail

if ! systemctl is-active --quiet firewalld; then
    exit 0
fi

interface=$(ip -o -4 addr show to "$1/32" | awk 'NR == 1 {print $2}')
test -n "$interface"
zone=$(firewall-cmd --get-zone-of-interface="$interface" 2>/dev/null || true)
if [[ -z "$zone" || "$zone" == "no zone" ]]; then
    zone=$(firewall-cmd --get-default-zone)
fi

rule='rule family="ipv4" source address="192.168.50.0/24" service name="dns" accept'
if ! firewall-cmd --permanent --zone="$zone" --query-rich-rule="$rule" >/dev/null; then
    firewall-cmd --permanent --zone="$zone" --add-rich-rule="$rule"
    echo 'DNS_FIREWALL_CHANGED'
fi
if ! firewall-cmd --zone="$zone" --query-rich-rule="$rule" >/dev/null; then
    firewall-cmd --zone="$zone" --add-rich-rule="$rule"
    echo 'DNS_FIREWALL_CHANGED'
fi
