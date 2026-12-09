#!/bin/bash
# Creates the he-ipv6 tunnel at boot, once networking has had time to come up.
DELAY=60

#delay start, since networking is still not started yet
echo "Adding he-ipv6 tunnel in $DELAY seconds..." | /usr/bin/logger
sleep "$DELAY" && /data/ipv6/enable-he-ipv6.sh &
