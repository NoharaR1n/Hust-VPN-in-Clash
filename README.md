# easyconnect-socks

Run **Sangfor EasyConnect** in an isolated Docker container and expose it as a
local SOCKS5 proxy for Clash / Mihomo.

This project was extracted from a working HUST VPN setup. The container prevents
EasyConnect from taking over the host's routing table, while Clash decides which
traffic is allowed to enter the campus VPN.

> This is not a VPN bypass tool. Use it only for resources you are authorized to
> access and follow your organization's network policy.

## The problem

EasyConnect often installs a large set of split-default routes. After login,
ordinary traffic can be pulled into the tunnel. In some campus deployments,
the VPN also isolates port `22`, so normal SSH to unrelated hosts breaks.

This project keeps the VPN client in a Linux container:

- the host routing table is not modified by EasyConnect;
- the container exposes only a local SOCKS5 endpoint;
- Clash routes selected campus domains/CIDRs into that SOCKS proxy;
- SSH and other traffic can stay `DIRECT`.

## Architecture

```text
Host
  Clash / Mihomo
    |-- campus domains / CIDRs ----> EASYCONNECT ----> 127.0.0.1:1081
    |                                                   |
    |                                                   v
    |                                             Docker container
    |                                               Dante :1080
    |                                                   |
    |                                                   v
    |                                                tun0
    |                                                   |
    |                                                   v
    |                                             EasyConnect VPN
    |
    |-- DST-PORT 22 --------------------------------> DIRECT
    |-- ordinary traffic ---------------------------> normal Clash policy
```

Inside the container, the wrapper also:

1. pins the VPN server IP to the Docker bridge gateway, so reconnect traffic
   never enters `tun0`;
2. rewrites Dante's `external` interface to `tun0`;
3. keeps that route and Dante configuration refreshed while EasyConnect runs.

See [docs/architecture.md](docs/architecture.md) for the details.

## Requirements

- Docker Engine or Docker Desktop with Linux containers.
- Docker Compose v2.
- `/dev/net/tun` available to Linux containers.
- `NET_ADMIN` capability.
- Windows: Docker Desktop with the WSL2 backend is the tested setup.
- Optional: Clash Verge Rev or another Mihomo-compatible client.

The base image is `hagb/docker-easyconnect:7.6.7`. The Sangfor client is not
redistributed by this repository; Docker pulls the upstream image.

## Quick start

```bash
git clone https://github.com/your-name/easyconnect-socks.git
cd easyconnect-socks
cp .env.example .env
```

Edit `.env` and set at least:

- `VPN_HOST` and `VPN_IP` for your EasyConnect server;
- `VNC_PASSWORD`;
- ports if your local Clash configuration uses different ones.

Then start the container:

```bash
docker compose up -d --build
docker compose logs -f easyconnect
```

Open the noVNC page:

```text
http://127.0.0.1:8080/vnc.html
```

Log in to EasyConnect through that browser session. Login state is kept in the
`easyconnect-data` volume. The container may show `unhealthy` until the VPN is
logged in and `tun0` exists.

Test the SOCKS endpoint:

```bash
# Linux/macOS
curl --socks5-hostname 127.0.0.1:1081 -I https://vpn.hust.edu.cn

# Windows
curl.exe --socks5-hostname 127.0.0.1:1081 -I https://vpn.hust.edu.cn
```

## Configuration

| Variable | Default | Purpose |
|---|---|---|
| `VPN_HOST` | `vpn.hust.edu.cn` | EasyConnect server hostname |
| `VPN_IP` | `202.114.0.250` | Real VPN server IP; must not be a Clash fake-IP |
| `SOCKS_HOST_PORT` | `1081` | Host-side SOCKS5 port |
| `NOVNC_HOST_PORT` | `8080` | Host-side noVNC port |
| `VNC_HOST_PORT` | `5901` | Host-side VNC port |
| `VNC_PASSWORD` | `change-me` | Password for the noVNC/VNC session |
| `ENABLE_NOVNC` | `1` | Start the noVNC bridge |
| `ROUTE_REFRESH_SECONDS` | `5` | Route/Dante refresh interval |
| `PING_ADDR` | empty | Optional host/IP keepalive target |
| `PING_ADDR_URL` | empty | Optional URL keepalive target |
| `EASYCONNECT_IMAGE` | pinned tag | Upstream base image |

All published ports are bound to `127.0.0.1` on purpose. Do not change them to
`0.0.0.0` unless you fully understand the security implications.

## Clash integration

Clash Verge Rev profile-enhancement fragments are in [clash/](clash/):

- `clash/proxies.yaml` adds the `EASYCONNECT` SOCKS5 proxy;
- `clash/groups.yaml` adds the `🎓 Campus` selector;
- `clash/rules.yaml` sends only campus resources into the proxy.

The important rule ordering is:

```text
VPN server itself -> DIRECT
port 22            -> DIRECT
campus CIDRs       -> 🎓 Campus
campus domains     -> 🎓 Campus
```

Routing the VPN server through the VPN creates a loop. See
[clash/README.md](clash/README.md) for setup and tests.

## HUST example

The example values are intentionally visible in `.env.example` and
`clash/rules.yaml`:

- `vpn.hust.edu.cn`
- `202.114.0.250`
- `202.114.0.0/16`
- `222.20.0.0/16`

These values can change. Verify them before use. See
[docs/hust-example.md](docs/hust-example.md).

This repository is not affiliated with HUST, Sangfor, or the upstream
`hagb/docker-easyconnect` project.

## Verify

```bash
docker compose ps
docker compose logs --tail=100 easyconnect
docker exec easyconnect-socks ip route get 202.114.0.250
docker exec easyconnect-socks ip -br addr show tun0
docker exec easyconnect-socks tail -n 100 /tmp/danted.log
```

The first route lookup should show the Docker bridge gateway, not `tun0`.

## Security

- Keep noVNC, VNC, and SOCKS bound to localhost.
- Set a real VNC password; never commit `.env`.
- Do not send passwords or private keys through chat or issue trackers.
- The container needs `NET_ADMIN` and a TUN device. Treat the image and base
  image as privileged infrastructure.
- Do not expose this setup to the public internet.
- Use it only for authorized campus resources.

See [SECURITY.md](SECURITY.md).

## Non-goals

- Providing anonymous internet access.
- Bypassing access controls or network policy.
- Redistributing Sangfor EasyConnect binaries.
- Replacing a normal SSH client or a general-purpose VPN.

## Credits

- [Hagb/docker-easyconnect](https://github.com/Hagb/docker-easyconnect) for the
  EasyConnect container base and noVNC/Dante plumbing.
- Clash Verge Rev and Mihomo for the proxy client ecosystem.

## License

MIT. See [LICENSE](LICENSE).
