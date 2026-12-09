#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/chains_fixture.sh
source "$(dirname "$0")/../lib/chains_fixture.sh"

# Arrange: there is no IPv4 route out (WAN down), but rules are present.
prepare_chains_fixture
write_rules '*filter' '-A FORWARD -i eth8 -j UBIOS_WAN_IN_USER' 'COMMIT'

# Act: one cron run.
run_chains

# Expect: the run stops without guessing an interface.
expect_eq 1 "$chains_status" 'missing route stops the run'
expect_contains "$chains_output" 'Could not determine WAN interface' 'failure is reported'
expect_file_absent "$IP6TABLES_RESTORED" 'nothing restored without a WAN interface'
