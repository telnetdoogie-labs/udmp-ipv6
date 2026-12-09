#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/chains_fixture.sh
source "$(dirname "$0")/../lib/chains_fixture.sh"

# Arrange: WAN rules are present, but ip6tables-save fails.
prepare_chains_fixture
set_route '8.8.8.8 via 203.0.113.1 dev eth8 src 203.0.113.45 uid 0'
write_rules '*filter' '-A FORWARD -i eth8 -j UBIOS_WAN_IN_USER' 'COMMIT'
export IP6TABLES_SAVE_FAILS=1

# Act: one cron run.
run_chains

# Expect: the run stops without restoring anything.
expect_eq 1 "$chains_status" 'failed save stops the run'
expect_contains "$chains_output" 'ip6tables-save failed' 'failure is reported'
expect_file_absent "$IP6TABLES_RESTORED" 'nothing restored after a failed save'

# Arrange: ip6tables-save succeeds but prints nothing.
unset IP6TABLES_SAVE_FAILS
: > "$IP6TABLES_SAVE_OUTPUT"

# Act: one cron run.
run_chains

# Expect: an empty rule set is never restored.
expect_eq 1 "$chains_status" 'empty save stops the run'
expect_file_absent "$IP6TABLES_RESTORED" 'nothing restored after an empty save'
