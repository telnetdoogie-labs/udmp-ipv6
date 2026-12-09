#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/tunnel_fixture.sh
source "$(dirname "$0")/../lib/tunnel_fixture.sh"

# Arrange: TUNNEL_MTU is left empty, so the MTU comes from the WAN interface the HE server is reached through.
prepare_tunnel_fixture
configure_tunnel_script 216.66.22.2 2001:db8:1f0e::2/64

# Each case: WAN interface, its MTU, and the tunnel MTU expected. The tunnel header takes 20 bytes; the result stays
# within the 1280 IPv6 minimum and the 1480 HE maximum.
for wan in 'eth8 1500 1480' 'ppp0 1492 1472' 'eth8 9000 1480' 'eth8 1280 1280'; do
  read -r dev wan_mtu expected <<< "$wan"
  rm -f "$TUNNEL_STATE" "$TUNNEL_STATE.mtu"
  : > "$IP_LOG"
  : > "$LOGGER_LOG"
  export FAKE_WAN_MTU=$wan_mtu
  set_route "216.66.22.2 dev $dev src 203.0.113.45 uid 0"

  # Act: first run, which creates the tunnel.
  run_tunnel

  # Expect: the tunnel comes up with the derived MTU.
  expect_eq 0 "$tunnel_status" "run succeeds on $dev with MTU $wan_mtu"
  expect_file_contains "$IP_LOG" "link set he-ipv6 mtu $expected up" "tunnel MTU $expected on $dev with MTU $wan_mtu"
done

# Expect: the PPPoE change from the kernel's 1480 is logged, so users can see it in /var/log/messages.
export FAKE_WAN_MTU=1492
rm -f "$TUNNEL_STATE" "$TUNNEL_STATE.mtu"
: > "$LOGGER_LOG"
set_route '216.66.22.2 dev ppp0 src 203.0.113.45 uid 0'
run_tunnel
expect_file_contains "$LOGGER_LOG" 'Set he-ipv6 MTU to 1472 (was 1480)' 'MTU change logged'
