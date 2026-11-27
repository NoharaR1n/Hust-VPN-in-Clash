# Clash / Mihomo integration

The container exposes SOCKS5 on `127.0.0.1:1081` by default.
Clash is only the router: it decides which destinations enter that SOCKS proxy.

## Clash Verge Rev

Use the three profile-enhancement files in this directory:

- `proxies.yaml` -> Proxies
- `groups.yaml` -> Groups
- `rules.yaml` -> Rules

In Clash Verge Rev, open the active profile's edit/extend panel and paste the
matching fragment into the Proxies, Groups, and Rules editors. Reload the
profile afterward.

Then set the `🎓 Campus` group to `EASYCONNECT`.

## Why the rule order matters

1. `vpn.hust.edu.cn` and `202.114.0.250` must be `DIRECT`.
   Routing the VPN server through the VPN itself creates a loop.
2. Port `22` must be `DIRECT` before campus CIDR rules if the goal is to keep
   ordinary SSH outside the campus VPN.
3. Only campus domains/CIDRs should use `🎓 Campus`.

## Test

Test the container directly:

```bash
curl --socks5-hostname 127.0.0.1:1081 -I https://vpn.hust.edu.cn
```

Test through Clash:

```bash
curl -x http://127.0.0.1:7897 -I https://vpn.hust.edu.cn
```

Check the active route in the Clash UI or API. If the VPN server IP changes,
update both `.env` and `rules.yaml`.

## UDP

`udp: true` is enabled in the example. If your Dante build does not support UDP
associate, set it to `false`; TCP-based access will continue to work.

## Existing HUST config compatibility

The original working config used `HUST-VPN` and `🎓 校园网` as names. This repository
uses the more generic `EASYCONNECT` and `🎓 Campus`. Either rename the labels in
these snippets, or rename the existing group/rules to match the new names.
Keep the rule order unchanged.
