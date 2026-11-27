# HUST example

This repository uses HUST values as a working example.

## Values

| Item | Example |
|---|---|
| VPN hostname | `vpn.hust.edu.cn` |
| VPN server IP | `202.114.0.250` |
| Campus CIDR | `202.114.0.0/16` |
| Additional campus CIDR | `222.20.0.0/16` |
| Library resources | `cnki.net`, `webofscience.com` |

## Why port 22 is direct

The HUST VPN behavior in the source setup isolates port `22`. The Clash rule
therefore puts `DST-PORT,22,DIRECT` before campus CIDRs. This keeps normal SSH
outside the VPN.

If you need SSH to a host that is only reachable through the campus VPN, remove
that rule for that specific destination and verify that the VPN actually allows
the connection.

## Custom rules

The original setup also had personal rules such as a local `10.1.16.0/24`
subnet and a private Git host. Those are not included because they are
environment-specific. Add your own rules in `clash/rules.yaml` and keep them
narrow.

## If the VPN IP changes

1. Resolve the real IP from a network where Clash fake-IP is disabled.
2. Update `VPN_IP` in `.env`.
3. Update the `IP-CIDR` rule in `clash/rules.yaml`.
4. Reload Clash and restart the container.

Do not use an address from the `198.18.0.0/15` fake-IP range.

## Disclaimer

This example is not affiliated with HUST or Sangfor. Access is subject to the
university's VPN and network policies.
