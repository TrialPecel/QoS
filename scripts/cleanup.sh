#!/usr/bin/env bash
source "$(dirname "$0")/config.sh"
sudo tc qdisc del dev "$DEV" root 2>/dev/null || true
echo "qdisc pada $DEV direset:"
tc qdisc show dev "$DEV"
