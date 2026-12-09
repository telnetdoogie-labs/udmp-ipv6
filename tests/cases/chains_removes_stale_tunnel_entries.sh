#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/chains_fixture.sh
source "$(dirname "$0")/../lib/chains_fixture.sh"

# Arrange: UniFi re-created the WAN rules, and tunnel entries from an earlier run are still there.
prepare_chains_fixture
set_route '8.8.8.8 via 203.0.113.1 dev eth8 src 203.0.113.45 uid 0'
write_rules '*filter' \
  ':HE-IPV6_STALE - [0:0]' \
  '-A FORWARD -i he-ipv6 -j DROP' \
  '-A FORWARD -i eth8 -j UBIOS_WAN_IN_USER' \
  'COMMIT'

# Act: one cron run.
run_chains

# Expect: the old tunnel entries are gone, and the new ones appear once.
expect_eq 0 "$chains_status" 'run succeeds'
expect_eq "$(printf '%s\n' '*filter' \
  '-A FORWARD -i he-ipv6 -j UBIOS_WAN_IN_USER' \
  'COMMIT')" "$(restored_rules)" 'stale he-ipv6 entries removed'
