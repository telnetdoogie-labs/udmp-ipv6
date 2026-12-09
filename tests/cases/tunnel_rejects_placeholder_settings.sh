#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/tunnel_fixture.sh
source "$(dirname "$0")/../lib/tunnel_fixture.sh"

# Arrange: the script as shipped, before the user fills in their tunnel details.
prepare_tunnel_fixture
set_route '216.66.22.2 via 203.0.113.1 dev eth8 src 203.0.113.45 uid 0'

# Act: run it unedited.
run_tunnel "$repo_dir/data/ipv6/enable-he-ipv6.sh"

# Expect: it stops, says which setting to fill in, and creates nothing.
expect_eq 1 "$tunnel_status" 'placeholder settings stop the run'
expect_file_contains "$LOGGER_LOG" 'REMOTE_ENDPOINT is not set to a valid IPv4 address' 'missing setting is named'
expect_eq '' "$(cat "$IP_LOG")" 'no tunnel commands run'
