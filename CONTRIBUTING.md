# Contributing

Issues and pull requests are welcome.

Please:

1. Keep the default configuration bound to `127.0.0.1`.
2. Do not add real credentials, private hostnames, or subscription URLs.
3. Add a short explanation for route, iptables, or DNS changes.
4. Run `docker compose config` before submitting.
5. Test the noVNC and SOCKS paths when changing the entrypoint.

For bug reports, include `docker compose ps`, a redacted `docker compose logs`
tail, and the output of `ip route get <vpn-ip>`.
