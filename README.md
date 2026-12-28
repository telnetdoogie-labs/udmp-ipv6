# udmp-ipv6

> [!NOTE]
> An unofficial way to run a Hurricane Electric Tunnel Broker IPv6 tunnel on UniFi OS devices, with your UniFi IPv6 firewall rules applied to it.

[![Tests](https://github.com/telnetdoogie-labs/udmp-ipv6/actions/workflows/tests.yml/badge.svg)](https://github.com/telnetdoogie-labs/udmp-ipv6/actions/workflows/tests.yml) ![Last Commit][udmp-ipv6-last-commit] ![Issues][udmp-ipv6-issues] ![Pull Requests][udmp-ipv6-pulls]

## Why this exists

If your ISP doesn't give you IPv6, or you want a static IPv6 network, a free [Hurricane Electric Tunnel Broker](https://tunnelbroker.net) tunnel gets you one. UniFi OS has no built-in support for it, and a tunnel set up by hand is **wide open**: the IPv6 firewall rules you configure in UniFi only apply to your WAN interface, not to the tunnel.

These scripts:

- Create the tunnel at boot, and keep it working when your WAN IPv4 address changes
- Apply your UniFi IPv6 firewall rules to the tunnel, and reapply them whenever UniFi rewrites the firewall

If you're comfortable with SSH and editing files on your device, this is for you.

> [!IMPORTANT]
> **This is not supported by Ubiquiti.**
> Based on how the firewall rules are applied, you **MUST** turn off IPv6 on your WAN interfaces before you set this up. The scripts take the IPv6 rules UniFi writes for your WAN interface and move them to the tunnel. If your WAN interface also has a valid IPv6 address of its own (for example, you want a Hurricane Electric tunnel for a static IPv6 network on top of your ISP's IPv6), the WAN is left exposed to IPv6 traffic. Set your internet connection's "IPv6 Connection" to `DISABLED` before you proceed.

### Single WAN only

These scripts are for a Hurricane Electric tunnel on a single WAN. If you have multiple WANs in a load-balanced setup, or your WAN fails over to a secondary WAN, they aren't yet robust enough to handle that. (See [Issue #5](https://github.com/telnetdoogie-labs/udmp-ipv6/issues/5).)

## What these scripts actually do

1. At boot, `41-enable-he-ipv6.sh` waits 60 seconds for networking, then runs `enable-he-ipv6.sh`
2. `enable-he-ipv6.sh` waits for a route to the Hurricane Electric server, creates the `he-ipv6` tunnel from your current WAN address, sets its MTU (see [Tunnel MTU](#tunnel-mtu)), gives it your tunnel's IPv6 address, and makes it the IPv6 default route. If the tunnel already exists with the right addresses, it changes nothing. It stops with a message in `/var/log/messages` if your tunnel details haven't been filled in or there is no route
3. `99-add-cronjobs.sh` installs the cron entries in `/etc/cron.d`, which does not survive a reboot
4. Every 5 minutes, cron runs `enable-he-ipv6.sh` again, so the tunnel follows a new WAN IPv4 address without a reboot
5. Every minute, cron runs `configure-he-ipv6-chains.sh`. It finds your active WAN interface (including PPPoE and VLAN WANs) and, if UniFi has written IPv6 rules for it, moves them to `he-ipv6` in a single save and restore. With nothing to change, it changes nothing. It never restores an empty or partial rule set, and only rewrites the exact WAN interface name (`eth8` never touches `eth80` or `eth8.10`)

## Prerequisites

> [!IMPORTANT]
> These scripts depend on [unifi-common](https://github.com/unifi-utilities/unifi-common) to run scripts in `/data/on_boot.d` at boot. You must set it up before you can use these scripts.

You must first set up an account with [Hurricane Electric Tunnel Broker](https://tunnelbroker.net) and create a tunnel to use. Hurricane Electric requires that your device be pingable from Tunnel Broker's IP when you initially provide your IPv4 address. That connectivity must remain if you're using something like ddclient or inadyn to update your IP with Tunnel Broker dynamically.

This is my firewall rule for allowing Hurricane Electric to ping my device from the internet (not needed if you're already allowing ping from the internet as a general rule). Tunnel Broker's IP, which the pings will come from, is `66.220.2.74` at the time of writing.

<p align="center">
 <img src="https://user-images.githubusercontent.com/17893990/162670587-27812c6c-3259-4eaf-a1a4-19284b65957b.png" width="50%">
</p>

## Installation

SSH into your device and set up the files:

- Add the two files [41-enable-he-ipv6.sh](data/on_boot.d/41-enable-he-ipv6.sh) and [99-add-cronjobs.sh](data/on_boot.d/99-add-cronjobs.sh) to `/data/on_boot.d/`
- Make both of those files executable:
  - `chmod +x /data/on_boot.d/41-enable-he-ipv6.sh`
  - `chmod +x /data/on_boot.d/99-add-cronjobs.sh`
- Create a folder, `mkdir /data/cronjobs/` and put the file [update_ipv6_chains](data/cronjobs/update_ipv6_chains) in that folder.
- Create a folder, `mkdir /data/ipv6/` and drop both files [enable-he-ipv6.sh](data/ipv6/enable-he-ipv6.sh) and [configure-he-ipv6-chains.sh](data/ipv6/configure-he-ipv6-chains.sh) in that folder.
- Make both of those files executable:
  - `chmod +x /data/ipv6/enable-he-ipv6.sh`
  - `chmod +x /data/ipv6/configure-he-ipv6-chains.sh`
- Edit the file `/data/ipv6/enable-he-ipv6.sh` and replace the placeholder values of `REMOTE_ENDPOINT` and `LOCAL_IPV6` with the values from `Server IPv4 Address` and `Client IPv6 Address` respectively
  - those values can be found on tunnelbroker.net on your **tunnel details** page
  - the script exits with an error in `/var/log/messages` if either value is left as a placeholder
  - leave `TUNNEL_MTU` empty unless you need it (see [Tunnel MTU](#tunnel-mtu))

You can either reboot your device at this point, or run `/data/on_boot.d/41-enable-he-ipv6.sh` and `/data/on_boot.d/99-add-cronjobs.sh`.

It is safe to run `/data/ipv6/enable-he-ipv6.sh` again at any time.

Log entries from the scripts show in `/var/log/messages` with a prefix of `user.info`.

## Checking that it works

To confirm that IPv6 is working, while logged into your device and after all scripts are installed and have been executed, run `ping6 2606:4700:4700::1111` and look for a valid response:

```
# ping6 2606:4700:4700::1111
PING 2606:4700:4700::1111 (2606:4700:4700::1111): 56 data bytes
64 bytes from 2606:4700:4700::1111: seq=0 ttl=53 time=32.721 ms
64 bytes from 2606:4700:4700::1111: seq=1 ttl=53 time=32.720 ms
64 bytes from 2606:4700:4700::1111: seq=2 ttl=53 time=45.699 ms
64 bytes from 2606:4700:4700::1111: seq=3 ttl=53 time=32.905 ms
64 bytes from 2606:4700:4700::1111: seq=4 ttl=53 time=32.579 ms
^C
--- 2606:4700:4700::1111 ping statistics ---
5 packets transmitted, 5 packets received, 0% packet loss
round-trip min/avg/max = 32.579/35.324/45.699 ms
```

To confirm that your firewall rules are being applied to the `he-ipv6` interface, run `ip6tables-save | grep he-ipv6`
You should see entries similar to this:

```
# ip6tables-save | grep he-ipv6
-A UBIOS_FORWARD_IN_USER -i he-ipv6 -m comment --comment 00000001095216663483 -j UBIOS_WAN2_PF_IN_USER
-A UBIOS_FORWARD_IN_USER -i he-ipv6 -m comment --comment 00000001095216663484 -j UBIOS_WAN_IN_USER
-A UBIOS_FORWARD_OUT_USER -o he-ipv6 -m comment --comment 00000001095216663483 -j UBIOS_WAN2_PF_OUT_USER
-A UBIOS_FORWARD_OUT_USER -o he-ipv6 -m comment --comment 00000001095216663484 -j UBIOS_WAN_OUT_USER
-A UBIOS_FWD_IN_GEOIP_PRECHK -i he-ipv6 -j UBIOS_IN_GEOIP
-A UBIOS_FWD_OUT_GEOIP_PRECHK -o he-ipv6 -j UBIOS_OUT_GEOIP
-A UBIOS_INPUT_GEOIP_PRECHK -i he-ipv6 -j UBIOS_IN_GEOIP
-A UBIOS_INPUT_USER_HOOK -i he-ipv6 -m comment --comment 00000001095216663482 -j UBIOS_WAN_LOCAL_USER
```

### After a firewall change

Changing firewall rules in the UniFi interface wipes the iptables rules and reapplies them to your WAN interfaces (for example, `eth8` and `eth9`). The cron job will scrape the new rules and will reapply them to the `he-ipv6` interface if they have been removed. In the provided cron job, this runs as often as every minute (if the rules have changed), so there may be a slight lag (1 minute or less) between changing firewall rules and reapplying them to the `he-ipv6` interface.

You can test that the rules are continuing to be updated by the cron job by making a change somewhere in the interface and observing the return of the iptables entries:

```
# ip6tables-save | grep he-ipv6
-A UBIOS_FORWARD_IN_USER -i he-ipv6 -m comment --comment 00000001095216663483 -j UBIOS_WAN2_PF_IN_USER
-A UBIOS_FORWARD_IN_USER -i he-ipv6 -m comment --comment 00000001095216663484 -j UBIOS_WAN_IN_USER
-A UBIOS_FORWARD_OUT_USER -o he-ipv6 -m comment --comment 00000001095216663483 -j UBIOS_WAN2_PF_OUT_USER
-A UBIOS_FORWARD_OUT_USER -o he-ipv6 -m comment --comment 00000001095216663484 -j UBIOS_WAN_OUT_USER
-A UBIOS_FWD_IN_GEOIP_PRECHK -i he-ipv6 -j UBIOS_IN_GEOIP
-A UBIOS_FWD_OUT_GEOIP_PRECHK -o he-ipv6 -j UBIOS_OUT_GEOIP
-A UBIOS_INPUT_GEOIP_PRECHK -i he-ipv6 -j UBIOS_IN_GEOIP
-A UBIOS_INPUT_USER_HOOK -i he-ipv6 -m comment --comment 00000001095216663482 -j UBIOS_WAN_LOCAL_USER

( Admin / UI change made here, rules disappear )

# ip6tables-save | grep he-ipv6
# ip6tables-save | grep he-ipv6

( Wait a while here; rules should return after ~1 minute thanks to cron )

# ip6tables-save | grep he-ipv6
-A UBIOS_FORWARD_IN_USER -i he-ipv6 -m comment --comment 00000001095216663483 -j UBIOS_WAN2_PF_IN_USER
-A UBIOS_FORWARD_IN_USER -i he-ipv6 -m comment --comment 00000001095216663484 -j UBIOS_WAN_IN_USER
-A UBIOS_FORWARD_OUT_USER -o he-ipv6 -m comment --comment 00000001095216663483 -j UBIOS_WAN2_PF_OUT_USER
-A UBIOS_FORWARD_OUT_USER -o he-ipv6 -m comment --comment 00000001095216663484 -j UBIOS_WAN_OUT_USER
-A UBIOS_FWD_IN_GEOIP_PRECHK -i he-ipv6 -j UBIOS_IN_GEOIP
-A UBIOS_FWD_OUT_GEOIP_PRECHK -o he-ipv6 -j UBIOS_OUT_GEOIP
-A UBIOS_INPUT_GEOIP_PRECHK -i he-ipv6 -j UBIOS_IN_GEOIP
-A UBIOS_INPUT_USER_HOOK -i he-ipv6 -m comment --comment 00000001095216663482 -j UBIOS_WAN_LOCAL_USER

```

## Tunnel MTU

The tunnel wraps each IPv6 packet in a 20-byte IPv4 header, so its MTU must be 20 bytes smaller than your WAN's. With `TUNNEL_MTU` left empty, `enable-he-ipv6.sh` sets it from the WAN interface the tunnel uses: 1480 on a standard 1500-byte WAN, and 1472 on PPPoE (1492). It is kept between 1280, the IPv6 minimum, and 1480, the largest Hurricane Electric tunnels carry. Changes are logged to `/var/log/messages`.

If some websites hang or never finish loading over IPv6 while others work (see [#7](https://github.com/telnetdoogie-labs/udmp-ipv6/issues/7) and [#12](https://github.com/telnetdoogie-labs/udmp-ipv6/issues/12)), the MTU is too large somewhere along the path:

1. On tunnelbroker.net, open your tunnel's **Advanced** tab and note the **MTU**. Set `TUNNEL_MTU` in `/data/ipv6/enable-he-ipv6.sh` to the same value, or set both to a lower value.
2. If that doesn't help, set `TUNNEL_MTU="1280"`. Every IPv6 path supports it, at a small cost in throughput.

The change applies the next time the script runs (within 5 minutes), or right away if you run `/data/ipv6/enable-he-ipv6.sh` yourself.

## Assigning IPv6 addresses to your LAN clients

To assign IPv6 addresses to your LAN, you should request a routed /48 from the Tunnel Broker. You can now manually partition your /48 into as many /64s as you need, and use the "static" assignments on each LAN you want to serve IPv6 addresses to via DHCP.

For example, if your /48 was `2000:ffff:1234::/48`, you could assign `2000:ffff:1234:1::1/64` as your VLAN1's "**IPv6 Gateway/Subnet**" (giving the device itself an address of `2000:ffff:1234:1::1` on that VLAN) and use the range `2000:ffff:1234:1::3` to `2000:ffff:1234:1::7d1` as the DHCP range for that network. That would allow you to have VLANs with address ranges like `2000:ffff:1234:1::/64`, `2000:ffff:1234:2::/64`, `2000:ffff:1234:3::/64`, etc., although you can partition the /48 however you'd like. My example uses /64s.

In the Network page, it would look like this:

<p align="center">
<img src="https://user-images.githubusercontent.com/17893990/162674285-a84787d6-853e-4b5d-94d4-8d26065d517a.png" width="50%">
</p>

It's a good idea to ensure your firewall rules work as intended once your LAN clients have received IPv6 addresses. I use [this](http://www.ipv6scanner.com/cgi-bin/main.py) IPv6-capable port scanner to ensure that my expected rules are working correctly.

## Updating your dynamic IP with Tunnel Broker using inadyn

Here is an example `inadyn.conf` entry for Tunnel Broker:

```bash
# Hurricane Electric Tunnel Broker
provider default@tunnelbroker.net {
        checkip-server = default
        username = {your_tunnelbroker_login_id}
        password = {your_tunnel_update_key}            # from the advanced tab in tunnel details
        hostname = tunnel{tunnelid}.tunnelbroker.net   # the 'tid' number from the tunnel details page URL
}
```

## Testing

Run the mocked regression tests in a disposable Docker container:

```bash
docker build -t udmp-ipv6-tests -f tests/Dockerfile .
docker run --rm -v "$PWD:/workspace:ro" udmp-ipv6-tests
```

Run one focused case by its file name without `.sh` (for example, when changing WAN detection):

```bash
docker run --rm -v "$PWD:/workspace:ro" udmp-ipv6-tests bash tests/run.sh chains_detects_pppoe_wan
```

`tests/run.sh` discovers behavior-named scripts in `tests/cases/`. Each file tests one logical behavior. Cases start in fresh Bash processes, run independently, and should not depend on order. The source checkout is mounted read-only. `chains_*` cases run `configure-he-ipv6-chains.sh`, `tunnel_*` cases run `enable-he-ipv6.sh`, and `cronjobs_*` cases cover the cron entries and the boot script that installs them.

**When adding or changing a test, aim for useful feedback and protection of production functionality.** Name the behavior the user relies on, then exercise the production script that actually enforces it. Give each logical behavior an independently runnable case in `tests/cases/`. Keep cases human-readable: use arrange → act → expect, descriptive names, and assertions that explain the expected behavior. Share bulky setup through a narrow fixture, but leave each case's purpose and expectations visible. Run the focused case and the full suite after a change. Do not mistake a passing mock for real UniFi OS compatibility.

Name each assertion's contract instead of using an anonymous `[[ ... ]]` check. For example:

```bash
expect_eq 0 "$chains_status" 'run succeeds'
expect_contains "$chains_output" 'Could not determine WAN interface' 'failure is reported'
expect_file_absent "$IP6TABLES_RESTORED" 'nothing restored after a failed save'
```

`tests/lib/test_env.sh` provides the disposable-image safety guard and named assertions. `tests/lib/chains_fixture.sh` mocks `ip`, `ip6tables-save` and `ip6tables-restore`; `tests/lib/tunnel_fixture.sh` mocks `ip`, `logger` and `sleep`. The scripts read a few `UDMP_IPV6_*` variables so tests can point them at these mocks; on a device they use the real paths. `tunnel_*` cases fill in the tunnel details in a copy of `enable-he-ipv6.sh`, as the installation steps tell users to.

The mocked cases cover WAN detection (gateway, PPPoE and VLAN), exact interface matching, stale-entry cleanup, idempotence, failed and empty saves, overlapping runs, tunnel creation and endpoint updates, tunnel MTU, and cron file installation. They do not run real `ip` or `ip6tables` commands, and do not substitute for testing on a device.

### Validation status

- **Mocked suite:** passes in the test image.
- **On a device:** the current scripts have not yet been tested on UniFi OS hardware. If you run them, please report your device model, UniFi OS version, and whether your WAN uses PPPoE or a VLAN in an issue or PR.

## Contributing

PRs are **VERY** welcome here. Read [AGENTS.md](AGENTS.md) before you start; it applies to human contributors too.

1. Open an [Issue](https://github.com/telnetdoogie-labs/udmp-ipv6/issues) and wait for a maintainer to agree on the approach. You can skip this for a small bug fix.
2. [Fork the repo](https://github.com/telnetdoogie-labs/udmp-ipv6/fork)
3. Make and test your change on real hardware
4. Submit a PR back to this repo, and link the Issue if you opened one.
5. Provide details on what you did, what you've tested it on, and the results of those tests.

Using AI? Follow [AGENTS.md](AGENTS.md): start your issue or PR with its `AI-assisted:` line, read everything before you submit it, and keep to one AI-assisted PR at a time. PRs that no person has read will be closed without review.

## Credits

- Original work by [@telnetdoogie](https://github.com/telnetdoogie)
- Waiting for a route to the tunnel server by [@bictorv](https://github.com/bictorv)
- Repo contributions and maintenance by [@ajmarqs](https://github.com/ajmarqs)

[udmp-ipv6-last-commit]: https://img.shields.io/github/last-commit/telnetdoogie-labs/udmp-ipv6.svg
[udmp-ipv6-issues]: https://img.shields.io/github/issues/telnetdoogie-labs/udmp-ipv6.svg
[udmp-ipv6-pulls]: https://img.shields.io/github/issues-pr-raw/telnetdoogie-labs/udmp-ipv6.svg
