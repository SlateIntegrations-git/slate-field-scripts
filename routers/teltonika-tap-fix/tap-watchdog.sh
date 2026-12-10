#!/bin/sh
# Teltonika TAP-to-LAN Bridge Watchdog
# Ensures all TAP interfaces remain attached to br-lan.

LOGTAG="tap-watchdog"

while true; do
    for IF in $(ip -o link show | awk -F': ' '{print $2}' | grep '^tap'); do
        brctl show br-lan >/dev/null 2>&1 || continue

        if ! brctl show br-lan 2>/dev/null | grep -qw "$IF"; then
            logger -t "$LOGTAG" "Adding $IF to br-lan"
            brctl addif br-lan "$IF" 2>/dev/null ||                 logger -t "$LOGTAG" "Failed to add $IF to br-lan"
        fi
    done
    sleep 3
done
