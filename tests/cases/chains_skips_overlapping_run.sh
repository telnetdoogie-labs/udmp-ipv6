#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/chains_fixture.sh
source "$(dirname "$0")/../lib/chains_fixture.sh"

# Arrange: WAN rules need moving, but an earlier run still holds the lock.
prepare_chains_fixture
set_route '8.8.8.8 via 203.0.113.1 dev eth8 src 203.0.113.45 uid 0'
write_rules '*filter' '-A FORWARD -i eth8 -j UBIOS_WAN_IN_USER' 'COMMIT'
exec 8>"$UDMP_IPV6_LOCK_FILE"
flock -n 8

# Act: a second run starts.
run_chains

# Expect: it leaves the firewall to the run in progress.
expect_eq 0 "$chains_status" 'overlapping run exits cleanly'
expect_contains "$chains_output" 'Another run is in progress' 'skip is reported'
expect_file_absent "$IP6TABLES_RESTORED" 'overlapping run restores nothing'
