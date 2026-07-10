#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="${ROOT_DIR}/scripts/register-dns-server.sh"

for command in bash flock awk mktemp grep; do
  command -v "${command}" >/dev/null 2>&1 || {
    echo "SKIP: required command not found: ${command}"
    exit 0
  }
done

TEST_DIR="$(mktemp -d)"
trap 'rm -rf "${TEST_DIR}"' EXIT

FORWARD_ZONE="${TEST_DIR}/db.example.internal.dynamic"
REVERSE_ZONE="${TEST_DIR}/db.192.0.2.rev.dynamic"
LOCK_FILE="${TEST_DIR}/register-dns.lock"
BIN_DIR="${TEST_DIR}/bin"

mkdir -p "${BIN_DIR}"

cat > "${BIN_DIR}/systemctl" <<'SYSTEMCTL'
#!/usr/bin/env bash
exit 0
SYSTEMCTL
chmod +x "${BIN_DIR}/systemctl"

cat > "${FORWARD_ZONE}" <<'FORWARD'
; dynamic forward records
vm-01	IN	A	192.0.2.101
FORWARD

cat > "${REVERSE_ZONE}" <<'REVERSE'
; dynamic reverse records
101	IN	PTR	vm-01.example.internal.
REVERSE

run_registration() {
  PATH="${BIN_DIR}:${PATH}" \
  FORWARD_ZONE="${FORWARD_ZONE}" \
  REVERSE_ZONE="${REVERSE_ZONE}" \
  LOCK_FILE="${LOCK_FILE}" \
  DNS_DOMAIN="example.internal" \
  MANAGED_PREFIX="192.0.2" \
  "${SCRIPT}" "$@"
}

run_registration VM-01 192.0.2.102

grep -Eq '^vm-01[[:space:]]+IN[[:space:]]+A[[:space:]]+192\.0\.2\.102$' \
  "${FORWARD_ZONE}"

grep -Eq '^102[[:space:]]+IN[[:space:]]+PTR[[:space:]]+vm-01\.example\.internal\.$' \
  "${REVERSE_ZONE}"

grep -Eq '^101[[:space:]]+IN[[:space:]]+PTR[[:space:]]+vm-01\.example\.internal\.$' \
  "${REVERSE_ZONE}"

if run_registration vm-01 192.0.2.999 >/dev/null 2>&1; then
  echo "FAIL: invalid IPv4 address was accepted"
  exit 1
fi

if run_registration "-invalid" 192.0.2.103 >/dev/null 2>&1; then
  echo "FAIL: invalid hostname was accepted"
  exit 1
fi

if run_registration vm-02 198.51.100.20 >/dev/null 2>&1; then
  echo "FAIL: address outside the managed subnet was accepted"
  exit 1
fi

echo "PASS: register-dns-server.sh"
