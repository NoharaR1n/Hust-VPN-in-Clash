#!/bin/sh
set -eu

ip link show "${VPN_TUN:-tun0}" >/dev/null 2>&1 || exit 1
ss -lnt 2>/dev/null | grep -q ':1080 ' || exit 1

exit 0
