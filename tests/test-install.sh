#!/usr/bin/env bash
set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/prayertimes-install-test.XXXXXX")"
cleanup() { rm -rf "${TEST_ROOT}"; }
trap cleanup EXIT INT TERM

mkdir -p "${TEST_ROOT}/release" "${TEST_ROOT}/home/.config"
tar -czf "${TEST_ROOT}/release/org.nizar.prayertimes.tar.gz" \
    -C "${REPO_ROOT}" org.nizar.prayertimes
(
    cd "${TEST_ROOT}/release"
    sha256sum org.nizar.prayertimes.tar.gz > SHA256SUMS
)

cat > "${TEST_ROOT}/home/.config/plasma-org.kde.plasma.desktop-appletsrc" <<'EOF'
[Containments][1][Applets][2]
immutability=1
plugin=org.kde.plasma.systemtray

[Containments][1][Applets][2][General]
extraItems=org.kde.plasma.volume,org.kde.plasma.battery
hiddenItems=org.example.hidden
knownItems=org.kde.plasma.volume,org.kde.plasma.battery

[Containments][1][Applets][2][Applets][5]
immutability=1
plugin=org.kde.plasma.example

[Containments][1][General]
formfactor=3
plugin=org.kde.panel
EOF

export HOME="${TEST_ROOT}/home"
export XDG_CONFIG_HOME="${TEST_ROOT}/home/.config"
export XDG_DATA_HOME="${TEST_ROOT}/home/.local/share"
export PRAYERTIMES_ASSET_URL="file://${TEST_ROOT}/release/org.nizar.prayertimes.tar.gz"
export PRAYERTIMES_CHECKSUM_URL="file://${TEST_ROOT}/release/SHA256SUMS"
export PRAYERTIMES_RESTART=0

"${REPO_ROOT}/install.sh" > "${TEST_ROOT}/install.log" 2>&1

INSTALLED="${XDG_DATA_HOME}/plasma/plasmoids/org.nizar.prayertimes"
PLASMA_CONFIG="${XDG_CONFIG_HOME}/plasma-org.kde.plasma.desktop-appletsrc"
test -f "${INSTALLED}/metadata.json"
test -f "${INSTALLED}/contents/icons/logo.svg"
grep -q 'plugin=org.nizar.prayertimes' "${PLASMA_CONFIG}"
grep -q 'extraItems=.*org.nizar.prayertimes' "${PLASMA_CONFIG}"
test "$(grep -c 'plugin=org.nizar.prayertimes' "${PLASMA_CONFIG}")" -eq 1

# Plasma stores a configured widget's data in nested sections. The next id is
# deterministic in this fixture, so simulate opening and saving its settings.
cat >> "${PLASMA_CONFIG}" <<'EOF'

[Containments][1][Applets][2][Applets][6][Configuration][General]
city=Nanchang
EOF

# A second installation must remain idempotent and must not add a duplicate.
"${REPO_ROOT}/install.sh" > "${TEST_ROOT}/install-second.log" 2>&1
test "$(grep -c 'plugin=org.nizar.prayertimes' "${PLASMA_CONFIG}")" -eq 1

shopt -s nullglob
PACKAGE_BACKUPS=("${INSTALLED}".backup.*)
shopt -u nullglob
test "${#PACKAGE_BACKUPS[@]}" -ge 1

"${REPO_ROOT}/uninstall.sh" > "${TEST_ROOT}/uninstall.log" 2>&1
test ! -e "${INSTALLED}"
shopt -s nullglob
PACKAGE_BACKUPS=("${INSTALLED}".backup.*)
shopt -u nullglob
test "${#PACKAGE_BACKUPS[@]}" -eq 0
if grep -q 'org.nizar.prayertimes' "${PLASMA_CONFIG}"; then
    printf 'Uninstaller left the Plasma registration behind.\n' >&2
    exit 1
fi
if grep -q 'city=Nanchang' "${PLASMA_CONFIG}"; then
    printf 'Uninstaller left nested widget configuration behind.\n' >&2
    exit 1
fi

printf 'Installer and uninstaller tests passed.\n'
