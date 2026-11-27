# Troubleshooting

## `tun0` does not exist

Check the noVNC page and complete the EasyConnect login:

```text
http://127.0.0.1:8080/vnc.html
```

Then inspect:

```bash
docker compose logs --tail=200 easyconnect
docker exec easyconnect-socks ip -br addr show tun0
```

## Container is `unhealthy`

The healthcheck requires both `tun0` and Dante on port `1080`. Before login it
will be unhealthy. After login:

```bash
docker compose ps
docker exec easyconnect-socks ss -lnt
```

## noVNC page does not load

Check that the port is published only on localhost:

```bash
docker compose port easyconnect 8080
```

Check the bridge process:

```bash
docker exec easyconnect-socks tail -n 100 /tmp/novnc.log
docker exec easyconnect-socks ss -lnt | grep 8080
```

## SOCKS connects but campus sites fail

Test the SOCKS path directly:

```bash
curl --socks5-hostname 127.0.0.1:1081 -I https://vpn.hust.edu.cn
```

Check Dante:

```bash
docker exec easyconnect-socks tail -n 200 /tmp/danted.log
docker exec easyconnect-socks cat /run/danted.conf
```

`/run/danted.conf` should contain `external: tun0` and should not contain
`external.rotation`.

## Clash works for normal traffic but not campus traffic

Verify:

1. `EASYCONNECT` is defined in the active Clash config;
2. `🎓 Campus` selects `EASYCONNECT`;
3. `vpn.hust.edu.cn` and the VPN server IP are `DIRECT`;
4. the campus CIDRs appear before the final catch-all rule;
5. the SOCKS port matches `SOCKS_HOST_PORT`.

Test through Clash's mixed port:

```bash
curl -x http://127.0.0.1:7897 -I https://vpn.hust.edu.cn
```

## VPN reconnect loop

This usually means the VPN server itself is being routed into `tun0` or through
the proxy. Check inside the container:

```bash
docker exec easyconnect-socks ip route get 202.114.0.250
```

It should show the Docker bridge gateway and `eth0`, not `tun0`.

Also keep this Clash rule before all campus rules:

```text
IP-CIDR,202.114.0.250/32,DIRECT,no-resolve
```

## Docker Desktop on Windows

Use Linux containers with the WSL2 backend. The container needs:

- `cap_add: [NET_ADMIN]`
- `/dev/net/tun`
- Docker Desktop with TUN support

If `/dev/net/tun` is unavailable, the EasyConnect client cannot create its TUN
interface.

## Stale VPN IP

If the organization changes the VPN server address, update both `VPN_IP` in
`.env` and the matching `IP-CIDR` rule in `clash/rules.yaml`.

## I still have global routing problems

Stop any host-installed EasyConnect client before starting the container. The
whole point of this repository is to avoid installing those routes on the host.

## Collect a useful issue report

Redact secrets before posting:

```bash
docker compose ps
docker compose logs --tail=100 easyconnect
docker exec easyconnect-socks ip route
docker exec easyconnect-socks ip -br addr
docker exec easyconnect-socks tail -n 100 /tmp/danted.log
```

Never post VNC passwords, EasyConnect credentials, tokens, or private keys.
