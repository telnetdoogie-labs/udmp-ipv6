#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/tunnel_fixture.sh
source "$(dirname "$0")/../lib/tunnel_fixture.sh"

# Arrange: TUNNEL_MTU is empty, and the WAN interface's MTU can't be read.
prepare_tunnel_fixture
configure_tunnel_script 216.66.22.2 2001:db8:1f0e::2/64
set_route '216.66.22.2 via 203.0.113.1 dev eth8 src 203.0.113.45 uid 0'
set_existing_tunnel 216.66.22.2 203.0.113.45
export FAKE_WAN_MTU=none

# Act: one run.
run_tunnel

# Expect: the tunnel stays up with the MTU it has, and the log says how to choose one.
expect_eq 0 "$tunnel_status" 'run succeeds'
expect_file_contains "$IP_LOG" 'link set he-ipv6 up' 'tunnel brought up'
expect_file_lacks "$IP_LOG" ' mtu ' 'MTU not guessed'
expect_file_contains "$LOGGER_LOG" 'Could not read the MTU of eth8' 'unknown WAN MTU logged'
expect_file_contains "$LOGGER_LOG" 'Set TUNNEL_MTU' 'log says how to choose one'
