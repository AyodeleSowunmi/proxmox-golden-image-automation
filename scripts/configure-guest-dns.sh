#!/usr/bin/env bash
set -euo pipefail

DNS_SERVERS="${DNS_SERVERS:-192.0.2.53 1.1.1.1}"
DNS_SEARCH_DOMAIN="${DNS_SEARCH_DOMAIN:-example.internal}"

if ! command -v nmcli >/dev/null 2>&1; then
  echo "configure-guest-dns: NetworkManager is not available; skipping"
  exit 0
fi

DEFAULT_INTERFACE="$(
  ip -o -4 route show to default 2>/dev/null \
    | awk '{print $5}' \
    | head -n1 || true
)"

if [[ -z "${DEFAULT_INTERFACE}" ]]; then
  echo "configure-guest-dns: no default-route interface found; skipping"
  exit 0
fi

ACTIVE_CONNECTION="$(
  nmcli -g GENERAL.CONNECTION device show "${DEFAULT_INTERFACE}" 2>/dev/null \
    | head -n1 || true
)"

if [[ -z "${ACTIVE_CONNECTION}" || "${ACTIVE_CONNECTION}" == "--" ]]; then
  echo "configure-guest-dns: no NetworkManager connection for ${DEFAULT_INTERFACE}; skipping"
  exit 0
fi

nmcli connection modify "${ACTIVE_CONNECTION}" ipv4.ignore-auto-dns yes
nmcli connection modify "${ACTIVE_CONNECTION}" ipv4.dns "${DNS_SERVERS}"
nmcli connection modify "${ACTIVE_CONNECTION}" ipv4.dns-search "${DNS_SEARCH_DOMAIN}"

nmcli connection up "${ACTIVE_CONNECTION}" || true

echo "configure-guest-dns: applied DNS settings to '${ACTIVE_CONNECTION}'"
