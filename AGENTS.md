# AGENTS.md

Guidance for AI agents (and the people steering them) contributing to this repository. Read this before opening an issue or pull request. Human contributors are welcome to follow it too.

## What this project is

`udmp-ipv6` sets up a Hurricane Electric Tunnel Broker IPv6 tunnel (`he-ipv6`) on UniFi OS devices, and keeps the UniFi IPv6 firewall rules applied to that tunnel.

Most users are UniFi owners following the README. They are not shell experts. They copy files into `/data` over SSH and need the scripts to either work or stop safely with a clear message in `/var/log/messages`. Judge every change from their point of view.

## Scope

**In scope:**

- Creating, updating, and keeping up the `he-ipv6` tunnel (`data/ipv6/enable-he-ipv6.sh`)
- Copying the UniFi IPv6 WAN firewall rules to the tunnel (`data/ipv6/configure-he-ipv6-chains.sh`)
- The boot and cron entries that run them (`data/on_boot.d/`, `data/cronjobs/`)
- Tests and CI for the above

**Out of scope:**

- Other tunnel brokers or tunnel types
- Multi-WAN load balancing or failover, until a maintainer agrees on an approach (see issue #5)
- Running the on-boot framework itself (that is [unifi-common](https://github.com/unifi-utilities/unifi-common))
- Anything that adds new setup steps for users, such as env files, config files, or extra tools to install

If you are unsure whether something is in scope, open an issue and ask before writing code.

## Rules for pull requests

1. **One change per PR.** One bug fix, one feature, or one test area. If your branch touches several unrelated things, split it before asking for review. Large PRs will be sent back to be split, not reviewed.
2. **Keep it small.** Prefer the smallest change that fixes the problem. Do not refactor, rename, reformat, or "modernize" code you didn't need to touch.
3. **No new tools, languages, or dependencies without asking first.** This is a Bash project. Do not add Python, Node, new CI jobs, linters, scanners, or package manifests without an issue where a maintainer has agreed.
4. **No style-only churn.** Do not mix formatting or syntax conversions (for example `[` to `[[`) into behavior changes.
5. **Don't change user-facing behavior silently.** If a change makes a previously working setup stop or behave differently, say so plainly in the PR description.
6. **Link an issue.** Reference the issue the PR fixes (`Fixes #123`). For anything beyond a small bug fix, the issue should exist and be agreed upon before the PR.
7. **Use conventional commit titles**, such as `fix(chains): ...`, `feat(tunnel): ...`, `test: ...`, `docs: ...`, `ci: ...`.
8. **Don't add a CHANGELOG entry or bump a version.** Maintainers publish releases with the Release workflow, and release notes are generated from PR titles (`.github/release.yml`), so write a clear PR title instead.

## AI disclosure

- Tick the AI box in the PR template and say which tool you used and how.
- Say what a human actually checked: what was read, what was run, and what was not.
- Non-maintainers may have only one AI-assisted PR open at a time.
- An agent must not approve or merge its own PR.

## Writing the scripts

- Scripts use `#!/bin/bash` and may use Bash features.
- Use only the tools UniFi OS ships: `ip`, `ip6tables-save`, `ip6tables-restore`, `logger`, `flock`, `awk`, `sed`, `grep`, and standard shell utilities. Don't assume a tool is installed because it is on your workstation.
- Cron runs with a minimal `PATH`. Scripts add the system `sbin` and `bin` directories to `PATH` themselves; don't rely on the caller's.
- Keep paths that tests need to replace overridable with a `UDMP_IPV6_*` variable, defaulting to the real path on the device.
- Use 2-space indentation.
- The code must pass ShellCheck with no new warnings, run as CI does (ShellCheck 0.10.0, `-x`, severity `warning`).

## Safety rules

These scripts rewrite the IPv6 firewall on someone's router. A mistake can leave their network exposed or cut off.

- **Fail closed.** If a lookup, save, or check fails, stop with a clear message. Never restore an empty or partial rule set, and never guess an interface name.
- **Match interface names exactly.** A rule rewrite must only touch the WAN interface it detected, as a whole word. `eth8` must never change `eth80`, `eth8.10`, rule comments, addresses, or ports.
- **Firewall and tunnel changes must be idempotent.** Running a script again with nothing to change must change nothing.
- **Don't widen exposure.** A change must never leave the tunnel or the WAN with fewer IPv6 rules than the UniFi configuration intends.
- **Don't touch what you didn't create.** Only change the `he-ipv6` tunnel, its address and default route, and the `he-ipv6` firewall entries.

## Output for users

- Log messages should say what happened and what to do next, in plain words.
- Scripts log through `logger` (or print to stdout, which cron sends to `logger`), so messages appear in `/var/log/messages`.
- Keep output short. Don't add banners, emoji, promotional links, or extra links without maintainer agreement.

## Tests

The README's "Testing" section is the full guide. The short version:

- Run the suite in the disposable test image, never on a router:
  ```bash
  docker build -t udmp-ipv6-tests -f tests/Dockerfile .
  docker run --rm -v "$PWD:/workspace:ro" udmp-ipv6-tests
  ```
- Run one case by its file name without `.sh`:
  ```bash
  docker run --rm -v "$PWD:/workspace:ro" udmp-ipv6-tests bash tests/run.sh chains_detects_pppoe_wan
  ```
- Add or update a case in `tests/cases/` for any behavior you change. One file per behavior, named after what it protects, written as arrange → act → expect, using the named assertions in `tests/lib/test_env.sh`. Put shared setup in a narrow fixture under `tests/lib/`, and keep each case's expectations visible in the case.
- Test the production script that actually enforces the behavior, not a copy of its logic.
- Run your case on its own and with the full suite.
- Don't change existing assertions to make them pass. If a test fails, fix the code or explain in the PR why the expected behavior changed.

## Being honest about testing

- Mocked tests are not device tests. Never claim UniFi OS compatibility you haven't verified on real hardware.
- In the PR description, say exactly what you ran (tests, ShellCheck, a device model and UniFi OS version, PPPoE or not) and what you didn't.
- If CI hasn't run yet (fork workflows need maintainer approval), say so rather than reporting it as passing.
- Only change the README's "Validation status" for a run you actually did, and name the device model and UniFi OS version.

## Before you open a PR

- [ ] It's in scope, and it's one change
- [ ] There's an agreed issue, and the PR links it
- [ ] No new tools, languages, or dependencies, unless agreed
- [ ] Tests added or updated, and the full suite passes
- [ ] ShellCheck passes
- [ ] The PR description says what changed, why, how it was tested, and how AI was used
