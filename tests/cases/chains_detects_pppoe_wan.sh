#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/chains_fixture.sh
source "$(dirname "$0")/../lib/chains_fixture.sh"

# Arrange: a PPPoE WAN has no gateway, so 'dev' moves to field 2 of the route. The rules hold numbers that an earlier
# version mistook for the interface: the routing table (201) and the last octet of the source address (45).
prepare_chains_fixture
write_rules '*filter' \
  '-A UBIOS_FORWARD_IN_USER -i ppp0 -m comment --comment 00000000000000000201 -j UBIOS_WAN_IN_USER' \
  '-A UBIOS_WAN_LOCAL_USER -p tcp -m tcp --dport 45 -j ACCEPT' \
  'COMMIT'

for route in '8.8.8.8 dev ppp0 table 201 src 198.51.100.45 uid 0' '8.8.8.8 dev ppp0 src 198.51.100.45 uid 0'; do
  rm -f "$IP6TABLES_RESTORED"
  set_route "$route"

  # Act: one cron run.
  run_chains

  # Expect: ppp0 is replaced, and nothing else changes.
  expect_eq 0 "$chains_status" "run succeeds for: $route"
  expect_eq "$(printf '%s\n' '*filter' \
    '-A UBIOS_FORWARD_IN_USER -i he-ipv6 -m comment --comment 00000000000000000201 -j UBIOS_WAN_IN_USER' \
    '-A UBIOS_WAN_LOCAL_USER -p tcp -m tcp --dport 45 -j ACCEPT' \
    'COMMIT')" "$(restored_rules)" "only ppp0 is rewritten for: $route"
done
