#!/bin/bash
# Mock ip, logger and sleep for enable-he-ipv6.sh cases.
# Source after test_env.sh.
# shellcheck disable=SC2154,SC2034

prepare_tunnel_fixture() {
  tunnel_bin="$test_tmp_dir/tunnel-bin"
  mkdir -p "$tunnel_bin"
  export ROUTE_OUTPUT="$test_tmp_dir/route.txt"
  export TUNNEL_STATE="$test_tmp_dir/tunnel.state"
  export IP_LOG="$test_tmp_dir/ip.log"
  export LOGGER_LOG="$test_tmp_dir/logger.log"
  : > "$ROUTE_OUTPUT"
  : > "$IP_LOG"
  : > "$LOGGER_LOG"

  # Lookups ('route get', 'link show', 'tunnel show') read the fake state. Every other call is logged.
  # 'tunnel add' and 'tunnel change' record the endpoints as the kernel would. IP_FAILS='tunnel add' (for example)
  # makes that call fail.
  cat > "$tunnel_bin/ip" <<'EOF'
#!/bin/sh
case "$1 $2" in
  'route get')
    [ -s "$ROUTE_OUTPUT" ] || exit 2
    cat "$ROUTE_OUTPUT"
    exit 0
    ;;
  'link show')
    [ -f "$TUNNEL_STATE" ]
    exit
    ;;
  'tunnel show')
    [ -f "$TUNNEL_STATE" ] || exit 1
    printf '%s: ipv6/ip %s ttl 255 6rd-prefix 2002::/16\n' "$3" "$(cat "$TUNNEL_STATE")"
    exit 0
    ;;
esac
printf '%s\n' "$*" >> "$IP_LOG"
[ "${IP_FAILS:-}" = "$1 $2" ] && exit 1
case "$1 $2" in
  'tunnel add'|'tunnel change')
    # ip tunnel add|change <name> mode sit remote <remote> local <local> ttl 255
    printf 'remote %s local %s\n' "$7" "$9" > "$TUNNEL_STATE"
    ;;
esac
exit 0
EOF
  cat > "$tunnel_bin/logger" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$LOGGER_LOG"
EOF
  printf '#!/bin/sh\nexit 0\n' > "$tunnel_bin/sleep"
  chmod +x "$tunnel_bin/ip" "$tunnel_bin/logger" "$tunnel_bin/sleep"
  export PATH="$tunnel_bin:$PATH"
}

# One line of 'ip route get <HE server>' output.
set_route() {
  printf '%s\n' "$1" > "$ROUTE_OUTPUT"
}

# An existing he-ipv6 tunnel with these endpoints.
set_existing_tunnel() {
  printf 'remote %s local %s\n' "$1" "$2" > "$TUNNEL_STATE"
}

# Fills in REMOTE_ENDPOINT and LOCAL_IPV6 in a copy of the production script, as the README tells users to.
configure_tunnel_script() {
  tunnel_script="$test_tmp_dir/enable-he-ipv6.sh"
  sed -e "s#^REMOTE_ENDPOINT=.*#REMOTE_ENDPOINT=\"$1\"#" -e "s#^LOCAL_IPV6=.*#LOCAL_IPV6=\"$2\"#" \
    "$repo_dir/data/ipv6/enable-he-ipv6.sh" > "$tunnel_script"
  expect_file_contains "$tunnel_script" "REMOTE_ENDPOINT=\"$1\"" 'server address filled in'
  expect_file_contains "$tunnel_script" "LOCAL_IPV6=\"$2\"" 'client address filled in'
}

# Runs the configured script once. Sets tunnel_status.
run_tunnel() {
  tunnel_status=0
  bash "${1:-$tunnel_script}" >/dev/null 2>&1 || tunnel_status=$?
}
