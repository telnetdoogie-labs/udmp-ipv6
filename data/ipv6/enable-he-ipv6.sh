#!/bin/bash
# Creates the he-ipv6 tunnel to Hurricane Electric, or brings an existing one up to date.
#
# Safe to run more than once: it creates the tunnel if it is missing, updates its endpoints if your WAN IPv4 address
# (or the HE server address below) has changed, and otherwise changes nothing. It runs at boot from
# /data/on_boot.d/41-enable-he-ipv6.sh and every 5 minutes from cron. Messages go to /var/log/messages.

# cron runs with a minimal PATH, so add the system directories
PATH="${PATH:+$PATH:}/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

# Remote endpoint used for your tunnel, HE calls this "Server IPv4 Address:" on tunnelbroker.net under Tunnel Details.
REMOTE_ENDPOINT="YOUR_HE_SERVER_IPV4_ADDRESS"

# Local IPv6 for tunnel, HE calls this "Client IPv6 Address:" on tunnelbroker.net under Tunnel Details
# (include the prefix length, e.g. 2001:db8:1234::2/64)
LOCAL_IPV6="YOUR_HE_CLIENT_IPV6_ADDRESS"

# MTU for the tunnel. Leave empty to use your WAN interface's MTU minus 20 bytes for the tunnel header (1480 on a
# 1500-byte WAN, 1472 on PPPoE). If some sites hang or don't load over IPv6, set this to the MTU on the Advanced tab of
# your tunnel on tunnelbroker.net, or to 1280, which always works.
TUNNEL_MTU=""

TUNNEL=he-ipv6

if [[ ! "${REMOTE_ENDPOINT}" =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}$ ]]; then
  logger -s -t enable-he-ipv6 -p INFO "REMOTE_ENDPOINT is not set to a valid IPv4 address, edit $0"
  exit 1
fi

if [[ "${LOCAL_IPV6}" != *:* ]]; then
  logger -s -t enable-he-ipv6 -p INFO "LOCAL_IPV6 is not set to a valid IPv6 address, edit $0"
  exit 1
fi

# IPv6 needs at least 1280, and HE tunnels carry at most 1480
if [[ -n "${TUNNEL_MTU}" ]] && { [[ ! "${TUNNEL_MTU}" =~ ^[1-9][0-9]*$ ]] || (( TUNNEL_MTU < 1280 || TUNNEL_MTU > 1480 )); }; then
  logger -s -t enable-he-ipv6 -p INFO "TUNNEL_MTU must be empty or a number from 1280 to 1480, edit $0"
  exit 1
fi

get_local_endpoint() {
  ip route get "$REMOTE_ENDPOINT" 2>/dev/null | awk -F"src " 'NR==1{split($2,a," ");print a[1]}'
}

# Retry getting local endpoint, if one is not yet ready
i=0
LOCAL_ENDPOINT=$(get_local_endpoint)
while [ -z "$LOCAL_ENDPOINT" ] && [ $i -lt 10 ]; do
  logger -t enable-he-ipv6 -p INFO "No route yet (try $i)"
  sleep 1
  i=$((i+1))
  LOCAL_ENDPOINT=$(get_local_endpoint)
done
if [ -z "$LOCAL_ENDPOINT" ]; then
  logger -s -t enable-he-ipv6 -p INFO "No route to $REMOTE_ENDPOINT found, exiting"
  exit 1
elif [ $i -gt 0 ]; then
  logger -t enable-he-ipv6 -p INFO "Found route to $REMOTE_ENDPOINT after $i tries: $LOCAL_ENDPOINT"
fi

# Prints the value after <key> on the first line of a command's output, such as "mtu" from 'ip link show'
field_after() {
  awk -v key="$1" '{ for (i = 1; i < NF; i++) if ($i == key) { print $(i + 1); exit } }'
}

# Work out the tunnel MTU: TUNNEL_MTU if set, otherwise the WAN interface's MTU minus the 20-byte tunnel header
MTU=$TUNNEL_MTU
if [ -z "$MTU" ]; then
  WAN_DEV=$(ip route get "$REMOTE_ENDPOINT" 2>/dev/null | field_after dev)
  WAN_MTU=""
  if [ -n "$WAN_DEV" ]; then
    WAN_MTU=$(ip link show "$WAN_DEV" 2>/dev/null | field_after mtu)
  fi
  if [[ "$WAN_MTU" =~ ^[1-9][0-9]*$ ]]; then
    MTU=$((WAN_MTU - 20))
    if (( MTU > 1480 )); then
      MTU=1480
    elif (( MTU < 1280 )); then
      MTU=1280
    fi
  else
    logger -t enable-he-ipv6 -p INFO "Could not read the MTU of ${WAN_DEV:-the WAN interface}; leaving the $TUNNEL MTU as it is. Set TUNNEL_MTU in $0 to choose one"
  fi
fi

tunnel_field() {
  ip tunnel show "$TUNNEL" 2>/dev/null | awk -v key="$1" '{ for (i = 1; i < NF; i++) if ($i == key) { print $(i + 1); exit } }'
}

if ip link show "$TUNNEL" >/dev/null 2>&1; then
  CURRENT_REMOTE=$(tunnel_field remote)
  CURRENT_LOCAL=$(tunnel_field local)
  if [ "$CURRENT_REMOTE" != "$REMOTE_ENDPOINT" ] || [ "$CURRENT_LOCAL" != "$LOCAL_ENDPOINT" ]; then
    if ! ip tunnel change "$TUNNEL" mode sit remote "$REMOTE_ENDPOINT" local "$LOCAL_ENDPOINT" ttl 255; then
      logger -s -t enable-he-ipv6 -p INFO "Could not update $TUNNEL endpoints, exiting"
      exit 1
    fi
    logger -t enable-he-ipv6 -p INFO "Updated $TUNNEL endpoints: remote ${CURRENT_REMOTE:-none} -> $REMOTE_ENDPOINT, local ${CURRENT_LOCAL:-none} -> $LOCAL_ENDPOINT"
  fi
else
  if ! ip tunnel add "$TUNNEL" mode sit remote "$REMOTE_ENDPOINT" local "$LOCAL_ENDPOINT" ttl 255; then
    logger -s -t enable-he-ipv6 -p INFO "Could not create $TUNNEL, exiting"
    exit 1
  fi
  logger -t enable-he-ipv6 -p INFO "HE-IPV6 enabled"
fi

CURRENT_MTU=$(ip link show "$TUNNEL" 2>/dev/null | field_after mtu)
LINK_SETTINGS=(up)
if [ -n "$MTU" ]; then
  LINK_SETTINGS=(mtu "$MTU" up)
fi

if ! ip link set "$TUNNEL" "${LINK_SETTINGS[@]}" \
  || ! ip -6 addr replace "$LOCAL_IPV6" dev "$TUNNEL" \
  || ! ip -6 route replace ::/0 dev "$TUNNEL"; then
  logger -s -t enable-he-ipv6 -p INFO "Could not bring up $TUNNEL with $LOCAL_IPV6 and a default route, exiting"
  exit 1
fi

if [ -n "$MTU" ] && [ "$CURRENT_MTU" != "$MTU" ]; then
  logger -t enable-he-ipv6 -p INFO "Set $TUNNEL MTU to $MTU (was ${CURRENT_MTU:-unknown})"
fi
