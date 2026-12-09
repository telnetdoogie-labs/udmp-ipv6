#!/bin/bash
# shellcheck source=tests/lib/test_env.sh
source "$(dirname "$0")/../lib/test_env.sh"

# Arrange: the cron file users copy to /data/cronjobs.
cron_file="$repo_dir/data/cronjobs/update_ipv6_chains"

# Expect: cron ignores a last line without a newline, and a CR breaks every command.
expect_eq '' "$(tail -c 1 "$cron_file")" 'file ends with a newline'
expect_file_lacks "$cron_file" $'\r' 'no CRLF line endings'

# Expect: every job runs as root and calls a script that ships in data/.
jobs=0
while read -r minute hour dom month dow user command _; do
  [[ -z "$minute" || "$minute" == \#* || "$minute" == *=* ]] && continue
  jobs=$((jobs + 1))
  expect_eq root "$user" "job $jobs runs as root"
  expect_contains "$minute $hour $dom $month $dow" '*' "job $jobs has a five-field schedule"
  expect_file_exists "$repo_dir${command}" "job $jobs calls a shipped script (${command})"
done < "$cron_file"
expect_eq 2 "$jobs" 'chains and tunnel jobs present'
