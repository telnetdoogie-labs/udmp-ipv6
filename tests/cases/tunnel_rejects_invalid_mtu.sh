#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/tunnel_fixture.sh
source "$(dirname "$0")/../lib/tunnel_fixture.sh"

# Arrange: TUNNEL_MTU values that would break IPv6 on the tunnel or that HE can't carry.
prepare_tunnel_fixture
set_route '216.66.22.2 via 203.0.113.1 dev eth8 src 203.0.113.45 uid 0'

for mtu in 1000 1279 1481 1500 abc 01280; do
  configure_tunnel_script 216.66.22.2 2001:db8:1f0e::2/64 "$mtu"
  : > "$LOGGER_LOG"

  # Act: one run.
  run_tunnel

  # Expect: it stops before touching the tunnel, and says what to fix.
  expect_eq 1 "$tunnel_status" "TUNNEL_MTU=$mtu stops the run"
  expect_file_contains "$LOGGER_LOG" 'TUNNEL_MTU must be empty or a number from 1280 to 1480' "TUNNEL_MTU=$mtu is explained"
  expect_eq '' "$(cat "$IP_LOG")" "no tunnel commands run for TUNNEL_MTU=$mtu"
done
