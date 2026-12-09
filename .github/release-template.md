### Updating

Download `udmp-ipv6.tar.gz` below, copy the files under `data/` to the same paths in `/data` on your device, and keep your existing `REMOTE_ENDPOINT` and `LOCAL_IPV6` values in `/data/ipv6/enable-he-ipv6.sh`. Then run:

```bash
/data/on_boot.d/99-add-cronjobs.sh
/data/ipv6/enable-he-ipv6.sh
```

New here? Follow the [README](https://github.com/{{ repo }}/blob/{{ tag }}/README.md) first.

{{ changelog }}
