#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/chains_fixture.sh
source "$(dirname "$0")/../lib/chains_fixture.sh"

# Arrange: the WAN is a VLAN interface, whose name has a dot. A dot must not match any character.
prepare_chains_fixture
set_route '8.8.8.8 via 203.0.113.1 dev eth8.10 src 203.0.113.45 uid 0'
write_rules '*filter' \
  '-A FORWARD -i eth8.10 -j UBIOS_WAN_IN_USER' \
  '-A FORWARD -i eth8x10 -j ACCEPT' \
  '-A FORWARD -i eth8 -j ACCEPT' \
  'COMMIT'

# Act: one cron run.
run_chains

# Expect: only eth8.10 is rewritten.
expect_eq 0 "$chains_status" 'run succeeds'
expect_eq "$(printf '%s\n' '*filter' \
  '-A FORWARD -i he-ipv6 -j UBIOS_WAN_IN_USER' \
  '-A FORWARD -i eth8x10 -j ACCEPT' \
  '-A FORWARD -i eth8 -j ACCEPT' \
  'COMMIT')" "$(restored_rules)" 'VLAN WAN rewritten, its parent and look-alikes left alone'
