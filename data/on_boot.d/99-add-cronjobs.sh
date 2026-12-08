#!/bin/bash

# cron ignores files in /etc/cron.d that are group- or world-writable, so set owner and mode explicitly
install -o root -g root -m 0644 /data/cronjobs/* /etc/cron.d/

# cron notices changes in /etc/cron.d on its own within a minute; restart it so they apply right away
if command -v systemctl >/dev/null 2>&1 && systemctl cat cron.service >/dev/null 2>&1; then
    systemctl restart cron
elif [ -x /etc/init.d/cron ]; then
    /etc/init.d/cron restart
fi

exit 0
