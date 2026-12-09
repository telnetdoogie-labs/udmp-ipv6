#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/chains_fixture.sh
source "$(dirname "$0")/../lib/chains_fixture.sh"

# Arrange: an earlier run already moved the WAN rules to the tunnel.
prepare_chains_fixture
set_route '8.8.8.8 via 203.0.113.1 dev eth8 src 203.0.113.45 uid 0'
write_rules '*filter' \
  '-A FORWARD -i he-ipv6 -j UBIOS_WAN_IN_USER' \
  'COMMIT'

# Act: the next cron run.
run_chains

# Expect: the firewall is not restored at all.
expect_eq 0 "$chains_status" 'run succeeds'
expect_file_absent "$IP6TABLES_RESTORED" 'no restore when nothing changed'
