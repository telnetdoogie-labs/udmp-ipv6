#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"

# Arrange: the cron entries were copied to /data with a group-writable mode, which cron would ignore.
export UDMP_IPV6_CRONJOBS_DIR="$test_tmp_dir/cronjobs"
export UDMP_IPV6_CRON_D="$test_tmp_dir/cron.d"
mkdir -p "$UDMP_IPV6_CRONJOBS_DIR" "$UDMP_IPV6_CRON_D"
cp "$repo_dir/data/cronjobs/update_ipv6_chains" "$UDMP_IPV6_CRONJOBS_DIR/"
chmod 664 "$UDMP_IPV6_CRONJOBS_DIR/update_ipv6_chains"

# Act: the boot script runs.
expect_success 'boot script succeeds' bash "$repo_dir/data/on_boot.d/99-add-cronjobs.sh"

# Expect: the entries are installed unchanged, owned by root and not writable by group or others.
installed="$UDMP_IPV6_CRON_D/update_ipv6_chains"
expect_files_equal "$repo_dir/data/cronjobs/update_ipv6_chains" "$installed" 'entries installed unchanged'
expect_eq 644 "$(stat -c %a "$installed")" 'mode cron accepts'
expect_eq root:root "$(stat -c %U:%G "$installed")" 'owned by root'
