#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/tunnel_fixture.sh
source "$(dirname "$0")/../lib/tunnel_fixture.sh"

# Arrange: a configured script, a route to the HE server, and no tunnel yet (first boot).
prepare_tunnel_fixture
configure_tunnel_script 216.66.22.2 2001:db8:1f0e::2/64
set_route '216.66.22.2 via 203.0.113.1 dev eth8 src 203.0.113.45 uid 0'

# Act: one run.
run_tunnel

# Expect: the tunnel is created from the WAN address, brought up, addressed and made the IPv6 default route.
expect_eq 0 "$tunnel_status" 'run succeeds'
expect_eq "$(printf '%s\n' \
  'tunnel add he-ipv6 mode sit remote 216.66.22.2 local 203.0.113.45 ttl 255' \
  'link set he-ipv6 mtu 1480 up' \
  '-6 addr replace 2001:db8:1f0e::2/64 dev he-ipv6' \
  '-6 route replace ::/0 dev he-ipv6')" "$(cat "$IP_LOG")" 'tunnel created and configured'
expect_file_contains "$LOGGER_LOG" 'HE-IPV6 enabled' 'creation is logged'
