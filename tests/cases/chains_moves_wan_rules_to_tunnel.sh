#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/chains_fixture.sh
source "$(dirname "$0")/../lib/chains_fixture.sh"

# Arrange: a WAN behind a gateway, and UniFi's IPv6 rules written for it.
prepare_chains_fixture
set_route '8.8.8.8 via 203.0.113.1 dev eth8 table 201 src 203.0.113.45 uid 0'
write_rules '*filter' \
  ':UBIOS_ETH8_LOCAL_USER - [0:0]' \
  '-A UBIOS_FORWARD_IN_USER -i eth8 -m comment --comment 00000001095216663483 -j UBIOS_WAN_IN_USER' \
  '-A UBIOS_INPUT_USER_HOOK -i eth8 -j UBIOS_ETH8_LOCAL_USER' \
  'COMMIT'

# Act: one cron run.
run_chains

# Expect: the same rules, on he-ipv6 instead of eth8.
expect_eq 0 "$chains_status" 'run succeeds'
expect_eq "$(printf '%s\n' '*filter' \
  ':UBIOS_HE-IPV6_LOCAL_USER - [0:0]' \
  '-A UBIOS_FORWARD_IN_USER -i he-ipv6 -m comment --comment 00000001095216663483 -j UBIOS_WAN_IN_USER' \
  '-A UBIOS_INPUT_USER_HOOK -i he-ipv6 -j UBIOS_HE-IPV6_LOCAL_USER' \
  'COMMIT')" "$(restored_rules)" 'WAN rules moved to the tunnel'
