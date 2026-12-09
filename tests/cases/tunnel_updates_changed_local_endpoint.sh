#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/tunnel_fixture.sh
source "$(dirname "$0")/../lib/tunnel_fixture.sh"

# Arrange: the tunnel was created with an old WAN address, and the ISP has since assigned a new one.
prepare_tunnel_fixture
configure_tunnel_script 216.66.22.2 2001:db8:1f0e::2/64
set_route '216.66.22.2 via 203.0.113.1 dev eth8 src 203.0.113.45 uid 0'
set_existing_tunnel 216.66.22.2 198.51.100.7

# Act: the next cron run.
run_tunnel

# Expect: the tunnel's local endpoint follows the new address, and the change is logged.
expect_eq 0 "$tunnel_status" 'run succeeds'
expect_file_contains "$IP_LOG" 'tunnel change he-ipv6 mode sit remote 216.66.22.2 local 203.0.113.45 ttl 255' 'endpoint updated'
expect_file_lacks "$IP_LOG" 'tunnel add' 'tunnel not re-created'
expect_file_contains "$LOGGER_LOG" 'local 198.51.100.7 -> 203.0.113.45' 'old and new address logged'
