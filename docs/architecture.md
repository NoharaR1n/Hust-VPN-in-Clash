# Architecture

## The failure mode

EasyConnect may install hundreds of routes such as `0.0.0.0/1` and
`128.0.0.0/1` broken into smaller prefixes. Those routes can also capture the
VPN server's own public IP.

If the VPN server is captured by `tun0`, a dropped tunnel cannot reconnect:
the client has no route back to the server. On HUST, the VPN also isolates port
`22`, which makes ordinary SSH fail if the VPN takes over the host.

## Isolation model

```text
Host routing table
  |
  +-- Docker bridge
        |
        +-- easyconnect-socks container
              |
              +-- EasyConnect GUI -> tun0 -> campus VPN
              +-- Dante :1080 -> tun0
```

The host does not install EasyConnect routes. Only traffic explicitly sent to
the container's SOCKS5 port enters the VPN.

## Route pin

At startup, the wrapper derives the Docker default interface and gateway:

```bash
ip route replace 202.114.0.250/32 via 172.17.0.1 dev eth0
```

The exact values are discovered at runtime. This `/32` route is more specific
than any split-default route EasyConnect installs, so reconnect traffic always
leaves through the Docker bridge.

The route is refreshed every `ROUTE_REFRESH_SECONDS` because EasyConnect may
reinstall its routes.

## Dante repin

The upstream `start.sh` creates `/etc/danted.conf` with multiple external
interfaces and `external.rotation: route`. The wrapper waits for
`/run/danted.conf` and rewrites it to:

```text
external: tun0
```

It removes `external.rotation` and restarts Dante. This ensures SOCKS
connections leave through the VPN instead of `eth0` or `lo`.

## Clash decision flow

Clash is the policy layer:

```text
destination + port
      |
      +-- VPN server IP/hostname -> DIRECT
      +-- port 22 or other direct-only ports -> DIRECT
      +-- campus CIDR/domain -> 🎓 Campus -> EASYCONNECT
      +-- everything else -> existing Clash policy
```

The `EASYCONNECT` proxy is a SOCKS5 endpoint:

```text
127.0.0.1:1081 -> container :1080 -> Dante -> tun0
```

## Why not a transparent VPN?

A transparent VPN would put the whole host behind the campus network again and
reintroduce the SSH and route-capture problems. A SOCKS proxy gives Clash an
explicit, auditable boundary.

## Known limitations

- Requires a TUN device and `NET_ADMIN`.
- Requires an interactive login unless the upstream client can persist one.
- The VPN server IP must be updated when the organization changes it.
- DNS inside the container may depend on the EasyConnect client.
- This is infrastructure that handles credentials; review the security model
  before deploying it on a shared machine.
