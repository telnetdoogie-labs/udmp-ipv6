#!/bin/bash
# Mock ip, ip6tables-save and ip6tables-restore for configure-he-ipv6-chains.sh cases.
# Source after test_env.sh.
# shellcheck disable=SC2154,SC2034

prepare_chains_fixture() {
  chains_bin="$test_tmp_dir/chains-bin"
  mkdir -p "$chains_bin"
  export ROUTE_OUTPUT="$test_tmp_dir/route.txt"
  export IP6TABLES_SAVE_OUTPUT="$test_tmp_dir/ip6tables-save.txt"
  export IP6TABLES_RESTORED="$test_tmp_dir/ip6tables-restored.txt"
  export UDMP_IPV6_IP6TABLES_PATH="$chains_bin"
  export UDMP_IPV6_LOCK_FILE="$test_tmp_dir/chains.lock"
  : > "$ROUTE_OUTPUT"
  : > "$IP6TABLES_SAVE_OUTPUT"

  # 'ip route get <address>' prints the route set with set_route; with none, it fails as it does without a route.
  cat > "$chains_bin/ip" <<'EOF'
#!/bin/sh
[ "$1 $2" = 'route get' ] || exit 1
if [ ! -s "$ROUTE_OUTPUT" ]; then
  echo 'RTNETLINK answers: Network is unreachable' >&2
  exit 2
fi
cat "$ROUTE_OUTPUT"
EOF
  # ip6tables-save prints the rules set with write_rules; IP6TABLES_SAVE_FAILS=1 makes it fail.
  cat > "$chains_bin/ip6tables-save" <<'EOF'
#!/bin/sh
[ "${IP6TABLES_SAVE_FAILS:-}" = 1 ] && exit 1
cat "$IP6TABLES_SAVE_OUTPUT"
EOF
  # ip6tables-restore keeps the rule set it was given. The file only exists once a restore has happened.
  cat > "$chains_bin/ip6tables-restore" <<'EOF'
#!/bin/sh
cat > "$IP6TABLES_RESTORED"
EOF
  chmod +x "$chains_bin/ip" "$chains_bin/ip6tables-save" "$chains_bin/ip6tables-restore"
  export PATH="$chains_bin:$PATH"
}

# One line of 'ip route get 8.8.8.8' output.
set_route() {
  printf '%s\n' "$1" > "$ROUTE_OUTPUT"
}

# The ip6tables-save output, one argument per line.
write_rules() {
  printf '%s\n' "$@" > "$IP6TABLES_SAVE_OUTPUT"
}

# Runs the production script once, as cron does. Sets chains_status and chains_output.
run_chains() {
  chains_status=0
  chains_output=$(bash "$repo_dir/data/ipv6/configure-he-ipv6-chains.sh" 2>&1) || chains_status=$?
}

restored_rules() {
  cat "$IP6TABLES_RESTORED"
}
