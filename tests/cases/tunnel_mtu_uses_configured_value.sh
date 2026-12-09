#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/tunnel_fixture.sh
source "$(dirname "$0")/../lib/tunnel_fixture.sh"

# Arrange: the user set TUNNEL_MTU to 1280 (issue #12), and their tunnel is still at the kernel's 1480.
prepare_tunnel_fixture
configure_tunnel_script 216.66.22.2 2001:db8:1f0e::2/64 1280
set_route '216.66.22.2 via 203.0.113.1 dev eth8 src 203.0.113.45 uid 0'
set_existing_tunnel 216.66.22.2 203.0.113.45

# Act: the next cron run.
run_tunnel

# Expect: the configured MTU wins over the WAN-derived one, and the change is logged.
expect_eq 0 "$tunnel_status" 'run succeeds'
expect_file_contains "$IP_LOG" 'link set he-ipv6 mtu 1280 up' 'configured MTU applied'
expect_file_contains "$LOGGER_LOG" 'Set he-ipv6 MTU to 1280 (was 1480)' 'MTU change logged'

# Act: the run after that, with nothing left to change.
: > "$LOGGER_LOG"
run_tunnel

# Expect: the MTU is set again (harmless), but nothing is logged.
expect_eq 0 "$tunnel_status" 'second run succeeds'
expect_eq '' "$(cat "$LOGGER_LOG")" 'quiet when the MTU is already right'
