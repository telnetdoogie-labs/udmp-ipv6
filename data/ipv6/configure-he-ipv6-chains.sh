#!/bin/bash
# Applies the UniFi IPv6 WAN firewall rules to the he-ipv6 tunnel.
#
# UniFi writes its IPv6 firewall rules for the WAN interface, and rewrites them whenever the firewall changes. This
# script finds the active WAN interface and, when its rules are present, replaces that interface with he-ipv6 in the
# whole ip6tables rule set, in a single save and restore. The cron job runs it every minute, so rules come back on
# the tunnel within a minute of a change in the UniFi interface. With nothing to change, it changes nothing.
#
# Tests may override:
#   UDMP_IPV6_IP6TABLES_PATH  directory holding ip6tables-save and ip6tables-restore
#   UDMP_IPV6_LOCK_FILE       lock file that stops runs from overlapping

# cron runs with a minimal PATH, so add the system directories
PATH="${PATH:+$PATH:}/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

# Default ip6tables path is /usr/sbin, but on some devices (UDMP-SE) it is located in /sbin
IP6TABLES_PATH=${UDMP_IPV6_IP6TABLES_PATH:-}
if [[ -z "${IP6TABLES_PATH}" ]]; then
  IP6TABLES_PATH="/usr/sbin"
  if test -x "/sbin/ip6tables-save"; then
    IP6TABLES_PATH="/sbin"
  fi
fi

# Skip this run if a previous one is still going
exec 9>"${UDMP_IPV6_LOCK_FILE:-/var/run/configure-he-ipv6-chains.lock}"
if ! flock -n 9; then
  echo "Another run is in progress, exiting"
  exit 0
fi

# Detect active WAN interface: the word after "dev" in the route lookup.
# (The field position changes when there is no gateway, e.g. on PPPoE.)
WAN_IFACE=$(ip route get 8.8.8.8 2>/dev/null | awk '{ for (i = 1; i < NF; i++) if ($i == "dev") { print $(i + 1); exit } }')

if [[ -z "${WAN_IFACE}" ]]; then
  echo "Could not determine WAN interface, exiting"
  exit 1
fi

if [[ ! "${WAN_IFACE}" =~ ^[A-Za-z0-9_.-]+$ ]] || [[ "${WAN_IFACE}" == "he-ipv6" ]]; then
  echo "Unexpected WAN interface name '${WAN_IFACE}', exiting"
  exit 1
fi

# Match the interface name only as a whole word, so eth8 does not also match eth80 or eth8.10.
# Interface names may contain dots (VLANs), which must be escaped in the regex.
WAN_RE="${WAN_IFACE//./\\.}"
WAN_UPPER_RE="${WAN_RE^^}"
IFACE_PATTERN="(^|[^A-Za-z0-9_.-])${WAN_RE}([^A-Za-z0-9_.-]|$)"
# Chain names use underscores as separators (e.g. UBIOS_ETH8_...), so allow them around the uppercase form
CHAIN_PATTERN="(^|[^A-Za-z0-9])${WAN_UPPER_RE}([^A-Za-z0-9]|$)"

if ! RULES=$("${IP6TABLES_PATH}/ip6tables-save") || [[ -z "${RULES}" ]]; then
  echo "ip6tables-save failed or returned nothing, exiting"
  exit 1
fi

# Check to see if WAN interface rules have been re-created
if grep -Eq "${IFACE_PATTERN}" <<< "${RULES}"; then

  # In one pass: drop any old he-ipv6 entries, then replace WAN interface entries with he-ipv6.
  # Doing it in a single save/restore avoids losing rules UniFi writes in between.
  echo "Updating ip6tables to replace ${WAN_IFACE} with he-ipv6..."
  if ! printf '%s\n' "${RULES}" \
    | sed '/he-ipv6/Id' \
    | sed -E -e "s/${IFACE_PATTERN}/\1he-ipv6\2/g" -e "s/${CHAIN_PATTERN}/\1HE-IPV6\2/g" \
    | "${IP6TABLES_PATH}/ip6tables-restore"; then
    echo "ip6tables-restore failed; the rules were left as they were, exiting"
    exit 1
  fi

fi
