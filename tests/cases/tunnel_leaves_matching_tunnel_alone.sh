#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/tunnel_fixture.sh
source "$(dirname "$0")/../lib/tunnel_fixture.sh"

# Arrange: the tunnel already exists with the right endpoints (a later cron run).
prepare_tunnel_fixture
configure_tunnel_script 216.66.22.2 2001:db8:1f0e::2/64
set_route '216.66.22.2 via 203.0.113.1 dev eth8 src 203.0.113.45 uid 0'
set_existing_tunnel 216.66.22.2 203.0.113.45

# Act: one run.
run_tunnel

# Expect: the tunnel is not re-created or changed, and nothing is logged.
expect_eq 0 "$tunnel_status" 'run succeeds'
expect_eq "$(printf '%s\n' \
  'link set he-ipv6 mtu 1480 up' \
  '-6 addr replace 2001:db8:1f0e::2/64 dev he-ipv6' \
  '-6 route replace ::/0 dev he-ipv6')" "$(cat "$IP_LOG")" 'only idempotent commands run'
expect_eq '' "$(cat "$LOGGER_LOG")" 'quiet when nothing changed'
