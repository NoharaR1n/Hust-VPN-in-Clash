# Security

This project runs a VPN client with `NET_ADMIN` and a TUN device. Treat the
container as sensitive infrastructure.

## Defaults

- noVNC, VNC, and SOCKS are published only on `127.0.0.1`;
- `.env` is ignored by Git;
- the container does not expose its SOCKS port directly to the LAN.

## Required practices

- Set a non-default `VNC_PASSWORD`.
- Do not expose ports `5901`, `8080`, or `1081` to the public internet.
- Do not put real credentials in issue reports, screenshots, or logs.
- Pin the upstream image tag.
- Review upstream changes before upgrading.
- Use the setup only for resources you are authorized to access.

## Reporting a vulnerability

Open a private security advisory on GitHub, or contact the repository maintainer
through the address listed in the repository profile. Do not open a public issue
with credentials or exploit details.
