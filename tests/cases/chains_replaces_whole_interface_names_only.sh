#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/chains_fixture.sh
source "$(dirname "$0")/../lib/chains_fixture.sh"

# Arrange: the WAN is eth8, and other interfaces share its name as a prefix.
prepare_chains_fixture
set_route '8.8.8.8 via 203.0.113.1 dev eth8 src 203.0.113.45 uid 0'
write_rules '*filter' \
  '-A FORWARD -i eth8 -j UBIOS_WAN_IN_USER' \
  '-A FORWARD -i eth80 -j ACCEPT' \
  '-A FORWARD -i eth8.10 -j ACCEPT' \
  '-A UBIOS_ETH80_USER -j RETURN' \
  'COMMIT'

# Act: one cron run.
run_chains

# Expect: only eth8 itself is rewritten.
expect_eq 0 "$chains_status" 'run succeeds'
expect_eq "$(printf '%s\n' '*filter' \
  '-A FORWARD -i he-ipv6 -j UBIOS_WAN_IN_USER' \
  '-A FORWARD -i eth80 -j ACCEPT' \
  '-A FORWARD -i eth8.10 -j ACCEPT' \
  '-A UBIOS_ETH80_USER -j RETURN' \
  'COMMIT')" "$(restored_rules)" 'eth80, eth8.10 and ETH80 left alone'
