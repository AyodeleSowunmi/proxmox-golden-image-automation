#!/usr/bin/env bash
set -euo pipefail

DNS_SERVER="${DNS_SERVER:-192.0.2.53}"
REGISTRATION_USER="${REGISTRATION_USER:-dnsreg}"
REGISTRATION_KEY="${REGISTRATION_KEY:-/root/.ssh/id_ed25519_dnsreg}"
KNOWN_HOSTS="${KNOWN_HOSTS:-/root/.ssh/known_hosts}"

DEFAULT_INTERFACE=""

for _ in {1..30}; do
  DEFAULT_INTERFACE="$(
    ip -o -4 route show to default 2>/dev/null \
      | awk '{print $5}' \
      | head -n1 || true
  )"

  [[ -n "${DEFAULT_INTERFACE}" ]] && break
  sleep 1
done

if [[ -z "${DEFAULT_INTERFACE}" ]]; then
  echo "register-dns-client: no default route after waiting; skipping"
  exit 0
fi

IPV4_ADDRESS="$(
  ip -o -4 addr show dev "${DEFAULT_INTERFACE}" 2>/dev/null \
    | awk '{print $4}' \
    | head -n1 \
    | cut -d/ -f1 || true
)"

if [[ -z "${IPV4_ADDRESS}" ]]; then
  echo "register-dns-client: no IPv4 address on ${DEFAULT_INTERFACE}; skipping"
  exit 0
fi

HOSTNAME_SHORT="$(hostname -s 2>/dev/null || hostname)"
HOSTNAME_SHORT="$(printf '%s' "${HOSTNAME_SHORT}" | tr '[:upper:]' '[:lower:]')"

if (( ${#HOSTNAME_SHORT} > 63 )) ||
   [[ ! "${HOSTNAME_SHORT}" =~ ^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$ ]]; then
  echo "register-dns-client: invalid hostname '${HOSTNAME_SHORT}'; skipping"
  exit 0
fi

mkdir -p "$(dirname "${KNOWN_HOSTS}")"
touch "${KNOWN_HOSTS}"
chmod 600 "${KNOWN_HOSTS}"

ssh-keygen -f "${KNOWN_HOSTS}" -R "${DNS_SERVER}" >/dev/null 2>&1 || true
ssh-keyscan -H "${DNS_SERVER}" >> "${KNOWN_HOSTS}" 2>/dev/null || true

printf -v HOSTNAME_QUOTED '%q' "${HOSTNAME_SHORT}"
printf -v IPV4_QUOTED '%q' "${IPV4_ADDRESS}"

REMOTE_COMMAND="sudo /usr/local/sbin/register-dns-server.sh ${HOSTNAME_QUOTED} ${IPV4_QUOTED}"

if ssh \
  -o BatchMode=yes \
  -o ConnectTimeout=8 \
  -i "${REGISTRATION_KEY}" \
  "${REGISTRATION_USER}@${DNS_SERVER}" \
  "${REMOTE_COMMAND}"
then
  echo "register-dns-client: registration OK (${HOSTNAME_SHORT} -> ${IPV4_ADDRESS})"
else
  rc=$?
  echo "register-dns-client: registration failed (rc=${rc}) but continuing"
  exit 0
fi
