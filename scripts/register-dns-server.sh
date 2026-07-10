#!/usr/bin/env bash
set -euo pipefail

HOST="${1:-}"
IP_ADDRESS="${2:-}"

FORWARD_ZONE="${FORWARD_ZONE:-/etc/coredns/zones/db.example.internal.dynamic}"
REVERSE_ZONE="${REVERSE_ZONE:-/etc/coredns/zones/db.192.0.2.rev.dynamic}"
DNS_DOMAIN="${DNS_DOMAIN:-example.internal}"
MANAGED_PREFIX="${MANAGED_PREFIX:-192.0.2}"
LOCK_FILE="${LOCK_FILE:-/run/lock/register-dns-server.lock}"

usage() {
  echo "Usage: $0 <hostname> <ipv4-address>" >&2
  exit 2
}

valid_octet() {
  local value="$1"

  [[ "${value}" =~ ^(0|[1-9][0-9]{0,2})$ ]] || return 1
  ((10#${value} <= 255))
}

valid_ipv4() {
  local address="$1"
  local first second third fourth extra

  IFS='.' read -r first second third fourth extra <<< "${address}"

  [[ -z "${extra}" ]] || return 1
  [[ -n "${first}" && -n "${second}" &&
     -n "${third}" && -n "${fourth}" ]] || return 1

  valid_octet "${first}" &&
    valid_octet "${second}" &&
    valid_octet "${third}" &&
    valid_octet "${fourth}"
}

[[ -n "${HOST}" && -n "${IP_ADDRESS}" ]] || usage

HOST="$(printf '%s' "${HOST}" | tr '[:upper:]' '[:lower:]')"

if (( ${#HOST} > 63 )) ||
   [[ ! "${HOST}" =~ ^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$ ]]; then
  echo "Invalid hostname: ${HOST}" >&2
  exit 3
fi

if ! valid_ipv4 "${IP_ADDRESS}"; then
  echo "Invalid IPv4 address: ${IP_ADDRESS}" >&2
  exit 4
fi

if ! valid_ipv4 "${MANAGED_PREFIX}.0"; then
  echo "Invalid managed prefix: ${MANAGED_PREFIX}" >&2
  exit 5
fi

IFS='.' read -r ip_first ip_second ip_third ip_fourth <<< "${IP_ADDRESS}"
IFS='.' read -r prefix_first prefix_second prefix_third <<< "${MANAGED_PREFIX}"

if (( 10#${ip_first} != 10#${prefix_first} ||
      10#${ip_second} != 10#${prefix_second} ||
      10#${ip_third} != 10#${prefix_third} )); then
  echo "IP ${IP_ADDRESS} is outside ${MANAGED_PREFIX}.0/24; refusing update" >&2
  exit 6
fi

for zone_file in "${FORWARD_ZONE}" "${REVERSE_ZONE}"; do
  if [[ ! -f "${zone_file}" ]]; then
    echo "Required zone file does not exist: ${zone_file}" >&2
    exit 7
  fi

  if [[ ! -w "${zone_file}" ]]; then
    echo "Required zone file is not writable: ${zone_file}" >&2
    exit 8
  fi
done

mkdir -p "$(dirname "${LOCK_FILE}")"
exec 9>"${LOCK_FILE}"
flock -x 9

forward_tmp="$(mktemp "${FORWARD_ZONE}.tmp.XXXXXX")"
reverse_tmp="$(mktemp "${REVERSE_ZONE}.tmp.XXXXXX")"

cleanup() {
  rm -f "${forward_tmp:-}" "${reverse_tmp:-}"
}
trap cleanup EXIT

awk -v host="${HOST}" -v address="${IP_ADDRESS}" '
  BEGIN { updated = 0 }

  $1 == host && $2 == "IN" && $3 == "A" {
    printf "%s\tIN\tA\t%s\n", host, address
    updated = 1
    next
  }

  { print }

  END {
    if (!updated) {
      printf "%s\tIN\tA\t%s\n", host, address
    }
  }
' "${FORWARD_ZONE}" > "${forward_tmp}"

ptr_target="${HOST}.${DNS_DOMAIN}."

awk -v octet="${ip_fourth}" -v target="${ptr_target}" '
  BEGIN { updated = 0 }

  $1 == octet && $2 == "IN" && $3 == "PTR" {
    printf "%s\tIN\tPTR\t%s\n", octet, target
    updated = 1
    next
  }

  { print }

  END {
    if (!updated) {
      printf "%s\tIN\tPTR\t%s\n", octet, target
    }
  }
' "${REVERSE_ZONE}" > "${reverse_tmp}"

chmod --reference="${FORWARD_ZONE}" "${forward_tmp}"
chown --reference="${FORWARD_ZONE}" "${forward_tmp}"
chmod --reference="${REVERSE_ZONE}" "${reverse_tmp}"
chown --reference="${REVERSE_ZONE}" "${reverse_tmp}"

mv "${forward_tmp}" "${FORWARD_ZONE}"
mv "${reverse_tmp}" "${REVERSE_ZONE}"

systemctl reload coredns 2>/dev/null || systemctl restart coredns

trap - EXIT

echo "register-dns-server: registration OK (${HOST} -> ${IP_ADDRESS})"
