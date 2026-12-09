#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/tunnel_fixture.sh
source "$(dirname "$0")/../lib/tunnel_fixture.sh"

# Arrange: no tunnel yet, and the kernel refuses to create one (for example, no sit module).
prepare_tunnel_fixture
configure_tunnel_script 216.66.22.2 2001:db8:1f0e::2/64
set_route '216.66.22.2 via 203.0.113.1 dev eth8 src 203.0.113.45 uid 0'
export IP_FAILS='tunnel add'

# Act: one run.
run_tunnel

# Expect: it stops there, reports the failure, and does not claim the tunnel is enabled.
expect_eq 1 "$tunnel_status" 'failed create stops the run'
expect_file_contains "$LOGGER_LOG" 'Could not create he-ipv6' 'failure is logged'
expect_file_lacks "$LOGGER_LOG" 'HE-IPV6 enabled' 'no success message'
expect_file_lacks "$IP_LOG" 'route replace' 'no default route through a missing tunnel'
