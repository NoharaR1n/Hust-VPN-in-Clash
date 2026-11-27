#!/usr/bin/env bash
set -Eeuo pipefail

log() {
  printf '[easyconnect-socks] %s\n' "$*"
}

die() {
  log "ERROR: $*"
  exit 1
}

VPN_HOST="${VPN_HOST:-vpn.hust.edu.cn}"
VPN_IP="${VPN_IP:-}"
VPN_TUN="${VPN_TUN:-tun0}"
EXT_IF="${EXT_IF:-}"
ENABLE_NOVNC="${ENABLE_NOVNC:-1}"
ROUTE_REFRESH_SECONDS="${ROUTE_REFRESH_SECONDS:-5}"

[ -n "$VPN_HOST" ] || die "VPN_HOST is required"

if [ -z "$VPN_IP" ]; then
  if command -v getent >/dev/null 2>&1; then
    VPN_IP="$(getent ahostsv4 "$VPN_HOST" 2>/dev/null | awk 'NR == 1 { print $1 }')"
  fi
  if [ -z "$VPN_IP" ] && command -v busybox >/dev/null 2>&1; then
    VPN_IP="$(busybox nslookup "$VPN_HOST" 2>/dev/null | awk '/^Address: / { ip = $2 } END { print ip }')"
  fi
fi

[ -n "$VPN_IP" ] || die "VPN_IP is required; set the real VPN server IP in .env"
case "$VPN_IP" in
  198.18.*|198.19.*)
    die "VPN_IP resolved to Clash fake-IP range ($VPN_IP); set the real VPN server IP in .env"
    ;;
esac

if [ -z "$EXT_IF" ]; then
  EXT_IF="$(ip route | awk '/^default / { for (i = 1; i <= NF; i++) if ($i == "dev") { print $(i + 1); exit } }')"
fi
[ -n "$EXT_IF" ] || die "cannot determine the default network interface"

GW="$(ip route | awk '/^default / { for (i = 1; i <= NF; i++) if ($i == "via") { print $(i + 1); exit } }')"
[ -n "$GW" ] || die "cannot determine the default gateway"

log "external interface: $EXT_IF, gateway: $GW, VPN: $VPN_HOST ($VPN_IP)"

pin_vpn_route() {
  # EasyConnect installs many split-default routes. Keep the VPN server itself
  # outside the tunnel so it can always reconnect.
  ip route replace "$VPN_IP/32" via "$GW" dev "$EXT_IF" 2>/dev/null || true
}

pin_hosts_entry() {
  # Prevent the VPN hostname from being redirected through Clash fake-IP.
  if grep -qE "[[:space:]]${VPN_HOST//./\\.}$" /etc/hosts 2>/dev/null; then
    sed -i "s#^.*[[:space:]]${VPN_HOST//./\\.}\$#${VPN_IP} ${VPN_HOST}#" /etc/hosts 2>/dev/null || true
  else
    printf '%s %s\n' "$VPN_IP" "$VPN_HOST" >> /etc/hosts 2>/dev/null || true
  fi
}

start_novnc() {
  [ "$ENABLE_NOVNC" = "1" ] || return 0
  [ -x /usr/local/bin/novnc ] || return 0

  if ! ss -tln 2>/dev/null | grep -q ':8080 '; then
    nohup /usr/local/bin/novnc > /tmp/novnc.log 2>&1 &
    log "noVNC started on :8080"
  fi
}

repin_danted() {
  local cfg=/run/danted.conf
  [ -f "$cfg" ] || return 0

  if grep -qx "external: $VPN_TUN" "$cfg" 2>/dev/null \
     && ! grep -qE '^external: (eth0|lo)$' "$cfg" 2>/dev/null \
     && ! grep -qE '^external\.rotation:' "$cfg" 2>/dev/null; then
    return 0
  fi

  cp -f "$cfg" "$cfg.bak" 2>/dev/null || true
  sed -i "s/^external: eth0$/external: ${VPN_TUN}/" "$cfg" 2>/dev/null || true
  sed -i "s/^external: lo$/external: ${VPN_TUN}/" "$cfg" 2>/dev/null || true
  sed -i '/^external\.rotation:/d' "$cfg" 2>/dev/null || true
  awk -v tun="$VPN_TUN" '!( $0 == "external: " tun && seen++)' "$cfg" > "$cfg.new" 2>/dev/null \
    && mv "$cfg.new" "$cfg" 2>/dev/null || true

  log "restarting danted with external: $VPN_TUN"
  pkill -TERM -x danted 2>/dev/null || true
  sleep 1
  nohup danted -f "$cfg" > /tmp/danted.log 2>&1 &
}

pin_vpn_route
pin_hosts_entry
start_novnc

log "starting upstream EasyConnect startup script"
/usr/local/bin/start.sh &
START_PID=$!

(
  while true; do
    sleep "$ROUTE_REFRESH_SECONDS"
    pin_vpn_route
    if ip link show "$VPN_TUN" >/dev/null 2>&1; then
      repin_danted
    fi
  done
) &
ROUTE_PID=$!

cleanup() {
  kill "$ROUTE_PID" "$START_PID" 2>/dev/null || true
  wait "$ROUTE_PID" 2>/dev/null || true
  wait "$START_PID" 2>/dev/null || true
  exit 0
}

trap cleanup TERM INT
wait "$START_PID"