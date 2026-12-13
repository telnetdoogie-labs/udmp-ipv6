#!/bin/bash
# Installs the cron entries from /data/cronjobs into /etc/cron.d at boot, since /etc does not survive a reboot.
#
# Tests may override:
#   UDMP_IPV6_CRONJOBS_DIR  where the cron entries are kept
#   UDMP_IPV6_CRON_D        where cron reads them from

cronjobs_dir=${UDMP_IPV6_CRONJOBS_DIR:-/data/cronjobs}
cron_d=${UDMP_IPV6_CRON_D:-/etc/cron.d}

# cron ignores files in /etc/cron.d that are group- or world-writable, so set owner and mode explicitly
if ! install -o root -g root -m 0644 "${cronjobs_dir}"/* "${cron_d}/"; then
  echo "Could not install the cron entries from ${cronjobs_dir} into ${cron_d}" | /usr/bin/logger
  exit 1
fi

# cron notices changes in /etc/cron.d on its own within a minute; restart it so they apply right away
if command -v systemctl >/dev/null 2>&1 && systemctl cat cron.service >/dev/null 2>&1; then
  systemctl restart cron
elif [ -x /etc/init.d/cron ]; then
  /etc/init.d/cron restart
fi

exit 0
