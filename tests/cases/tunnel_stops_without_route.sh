#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"
# shellcheck source=tests/lib/tunnel_fixture.sh
source "$(dirname "$0")/../lib/tunnel_fixture.sh"

# Arrange: a configured script, but no route to the HE server (WAN still down).
prepare_tunnel_fixture
configure_tunnel_script 216.66.22.2 2001:db8:1f0e::2/64

# Act: one run, which retries the route lookup before giving up.
run_tunnel

# Expect: it stops without touching the tunnel, and says why.
expect_eq 1 "$tunnel_status" 'missing route stops the run'
expect_file_contains "$LOGGER_LOG" 'No route to 216.66.22.2 found' 'failure is logged'
expect_eq '' "$(cat "$IP_LOG")" 'no tunnel commands run'
