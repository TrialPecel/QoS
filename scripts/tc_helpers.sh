#!/usr/bin/env bash
# Helper untuk apply/reset qdisc
source "$(dirname "${BASH_SOURCE[0]}")/config.sh"

tc_reset() {
  sudo tc qdisc del dev "$DEV" root 2>/dev/null || true
}

tc_apply() {
  # $1 = tc rule string (mis: "netem delay 100ms")
  local rule="$1"
  tc_reset
  if [[ "$rule" == "NONE" || -z "$rule" ]]; then
    return 0
  fi
  sudo tc qdisc add dev "$DEV" root $rule
}

tc_show() {
  tc qdisc show dev "$DEV"
}
