#!/usr/bin/env bash
# Install the Prayer Times plasmoid for KDE Plasma 6.
# Intended to be safe to run directly from a pipe:
#   curl -fsSL https://raw.githubusercontent.com/nizar2004/kde-plasma-6-prayer-times/v1.0.0/install.sh | bash

set -Eeuo pipefail

PLASMOID_ID="org.nizar.prayertimes"
REPO="${PRAYERTIMES_REPO:-nizar2004/kde-plasma-6-prayer-times}"
VERSION="${PRAYERTIMES_VERSION:-v1.0.0}"
RESTART_PLASMA="${PRAYERTIMES_RESTART:-1}"
REGISTER_TRAY="${PRAYERTIMES_REGISTER:-1}"
DATA_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}"
INSTALL_DIR="${DATA_HOME}/plasma/plasmoids/${PLASMOID_ID}"
RELEASE_BASE_URL="${PRAYERTIMES_RELEASE_BASE_URL:-https://github.com/${REPO}/releases/download/${VERSION}}"
ASSET_URL="${PRAYERTIMES_ASSET_URL:-${RELEASE_BASE_URL}/org.nizar.prayertimes.tar.gz}"
CHECKSUM_URL="${PRAYERTIMES_CHECKSUM_URL:-${RELEASE_BASE_URL}/SHA256SUMS}"

usage() {
    cat <<'EOF'
Prayer Times installer for KDE Plasma 6

Usage:
  install.sh [options]

Options:
  --version VERSION   Release tag to install (default: v1.0.0)
  --repo OWNER/NAME   GitHub repository (default: nizar2004/kde-plasma-6-prayer-times)
  --no-register       Install files without adding the widget to the System Tray
  --no-restart        Do not restart Plasma after installation
  -h, --help          Show this help

Environment overrides:
  PRAYERTIMES_VERSION, PRAYERTIMES_REPO, PRAYERTIMES_RESTART,
  PRAYERTIMES_REGISTER, PRAYERTIMES_RELEASE_BASE_URL
EOF
}

while (($#)); do
    case "$1" in
        --version)
            VERSION="${2:?--version requires a value}"
            shift 2
            ;;
        --repo)
            REPO="${2:?--repo requires OWNER/NAME}"
            shift 2
            ;;
        --no-register)
            REGISTER_TRAY=0
            shift
            ;;
        --no-restart)
            RESTART_PLASMA=0
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            printf 'Unknown option: %s\n\n' "$1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

info() { printf '\033[1;38;5;179m==> %s\033[0m\n' "$*"; }
success() { printf '\033[1;38;5;108m✓ %s\033[0m\n' "$*"; }
warn() { printf '\033[1;38;5;214m! %s\033[0m\n' "$*" >&2; }
die() { printf '\033[1;38;5;203m✗ %s\033[0m\n' "$*" >&2; exit 1; }

for command_name in curl tar sha256sum python3; do
    command -v "${command_name}" >/dev/null 2>&1 || die "Required command not found: ${command_name}"
done

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/prayertimes-install.XXXXXX")"
cleanup() { rm -rf "${TMP_DIR}"; }
trap cleanup EXIT INT TERM

download_file() {
    local url="$1"
    local destination="$2"
    local curl_args=(
        --fail
        --location
        --silent
        --show-error
        --retry 3
        --retry-delay 2
        --output "${destination}"
    )

    if [[ "${url}" == file://* ]]; then
        curl_args+=(--proto '=file')
    else
        curl_args+=(--proto '=https' --tlsv1.2)
    fi

    curl "${curl_args[@]}" "${url}"
}

info "Downloading Prayer Times ${VERSION}"
download_file "${ASSET_URL}" "${TMP_DIR}/org.nizar.prayertimes.tar.gz" \
    || die "Could not download ${ASSET_URL}"

download_file "${CHECKSUM_URL}" "${TMP_DIR}/SHA256SUMS" \
    || die "Could not download the release checksum: ${CHECKSUM_URL}"

EXPECTED_CHECKSUM="$(awk '$2 == "org.nizar.prayertimes.tar.gz" || $2 == "*org.nizar.prayertimes.tar.gz" { print $1; exit }' "${TMP_DIR}/SHA256SUMS")"
ACTUAL_CHECKSUM="$(sha256sum "${TMP_DIR}/org.nizar.prayertimes.tar.gz" | awk '{ print $1 }')"
[[ -n "${EXPECTED_CHECKSUM}" ]] || die "The release checksum file does not contain org.nizar.prayertimes.tar.gz"
[[ "${EXPECTED_CHECKSUM}" == "${ACTUAL_CHECKSUM}" ]] || die "Package checksum mismatch (expected ${EXPECTED_CHECKSUM}, got ${ACTUAL_CHECKSUM})"
success "Verified package checksum"

tar -xzf "${TMP_DIR}/org.nizar.prayertimes.tar.gz" -C "${TMP_DIR}"
SOURCE_DIR="${TMP_DIR}/${PLASMOID_ID}"
[[ -f "${SOURCE_DIR}/metadata.json" ]] || die "Downloaded archive is not a valid Plasma applet package"

info "Installing to ${INSTALL_DIR}"
mkdir -p "$(dirname "${INSTALL_DIR}")"
if [[ -d "${INSTALL_DIR}" ]]; then
    BACKUP_DIR="${INSTALL_DIR}.backup.$(date +%Y%m%d%H%M%S)"
    mv "${INSTALL_DIR}" "${BACKUP_DIR}"
    info "Existing installation backed up to ${BACKUP_DIR}"
fi
cp -a "${SOURCE_DIR}" "${INSTALL_DIR}"
success "Plasmoid files installed"

stop_plasma() {
    if systemctl --user list-unit-files plasma-plasmashell.service >/dev/null 2>&1; then
        systemctl --user stop plasma-plasmashell.service >/dev/null 2>&1 || true
    else
        kquitapp6 plasmashell >/dev/null 2>&1 || kquitapp5 plasmashell >/dev/null 2>&1 || true
    fi

    for _ in {1..40}; do
        pgrep -x plasmashell >/dev/null 2>&1 || return 0
        sleep 0.25
    done
}

start_plasma() {
    if systemctl --user list-unit-files plasma-plasmashell.service >/dev/null 2>&1; then
        systemctl --user start plasma-plasmashell.service >/dev/null 2>&1
    else
        kstart6 plasmashell >/dev/null 2>&1 || kstart plasmashell >/dev/null 2>&1 || plasmashell >/dev/null 2>&1 &
    fi
}

PLASMA_CONFIG="${XDG_CONFIG_HOME:-${HOME}/.config}/plasma-org.kde.plasma.desktop-appletsrc"

register_system_tray() {
    python3 - "${PLASMA_CONFIG}" "${PLASMOID_ID}" <<'PY'
from pathlib import Path
import re
import shutil
import sys
from datetime import datetime

config_path = Path(sys.argv[1])
plugin_id = sys.argv[2]

if not config_path.exists():
    print("No Plasma layout file was found; add the widget from Add Widgets manually.")
    raise SystemExit(0)

text = config_path.read_text(encoding="utf-8")
lines = text.splitlines(keepends=True)
header_pattern = re.compile(r"^\s*\[(.+)\]\s*$")


def section_tokens(line):
    if not header_pattern.match(line):
        return None
    return re.findall(r"\[([^\]]+)\]", line)


def parse_sections(content):
    sections = []
    current = None
    for index, line in enumerate(content):
        tokens = section_tokens(line)
        if tokens is not None:
            current = {
                "header": line.rstrip("\r\n"),
                "tokens": tokens,
                "start": index,
                "body_start": index + 1,
                "end": len(content),
            }
            sections.append(current)
        elif current is not None:
            current["end"] = index
    for position, section in enumerate(sections):
        section["body_end"] = sections[position + 1]["start"] if position + 1 < len(sections) else len(content)
    return sections


def section_body(section, content):
    return "".join(content[section["body_start"]:section["body_end"]])


def section_value(section, content, key):
    pattern = re.compile(r"^\s*" + re.escape(key) + r"\s*=\s*(.*?)\s*$")
    for line in content[section["body_start"]:section["body_end"]]:
        match = pattern.match(line)
        if match:
            return match.group(1)
    return None


def update_list_value(content, section, key, value):
    start = section["body_start"]
    end = section["body_end"]
    pattern = re.compile(r"^(\s*" + re.escape(key) + r"\s*=\s*)(.*?)(\r?\n?)$")
    for index in range(start, end):
        match = pattern.match(content[index])
        if not match:
            continue
        values = [item for item in match.group(2).split(",") if item]
        if value not in values:
            values.append(value)
        content[index] = match.group(1) + ",".join(values) + (match.group(3) or "\n")
        return True
    content.insert(end, f"{key}={value}\n")
    section["body_end"] += 1
    return False


content = lines
sections = parse_sections(content)
tray_bases = []
for section in sections:
    tokens = section["tokens"]
    if len(tokens) == 4 and tokens[0] == "Containments" and tokens[2] == "Applets":
        if section_value(section, content, "plugin") == "org.kde.plasma.systemtray":
            tray_bases.append(tuple(tokens))
    elif len(tokens) == 5 and tokens[0] == "Containments" and tokens[2] == "Applets" and tokens[4] == "General":
        # Older/custom layouts may store the plugin in the General subsection.
        if section_value(section, content, "plugin") == "org.kde.plasma.systemtray":
            tray_bases.append(tuple(tokens[:4]))

if not tray_bases:
    print("No System Tray containment was found; add the widget from Add Widgets manually.")
    raise SystemExit(0)

for base in tray_bases:
    item_tokens = base + ("Applets",)
    existing = []
    numeric_ids = []
    for section in sections:
        tokens = section["tokens"]
        if len(tokens) == 6 and tuple(tokens[:5]) == item_tokens:
            numeric = re.fullmatch(r"\d+", tokens[5])
            if numeric:
                numeric_ids.append(int(numeric.group(0)))
            if section_value(section, content, "plugin") == plugin_id:
                existing.append(section)
    if existing:
        print("Prayer Times is already registered in the System Tray.")
        break

    next_id = max(numeric_ids, default=0) + 1
    new_tokens = base + ("Applets", str(next_id))
    new_header = "[" + "][".join(new_tokens) + "]"
    if content and not content[-1].endswith(("\n", "\r")):
        content[-1] += "\n"
    content.extend(["", new_header + "\n", "immutability=1\n", f"plugin={plugin_id}\n", "\n"])

    sections = parse_sections(content)
    for section in sections:
        tokens = section["tokens"]
        if len(tokens) == 5 and tuple(tokens[:4]) == base and tokens[4] == "General":
            update_list_value(content, section, "extraItems", plugin_id)
            update_list_value(content, section, "knownItems", plugin_id)
    print(f"Registered Prayer Times in the System Tray.")
    break

backup = config_path.with_name(config_path.name + ".bak-prayertimes")
shutil.copy2(config_path, backup)
config_path.write_text("".join(content), encoding="utf-8")
print(f"Plasma layout backup: {backup}")
PY
}

if [[ "${REGISTER_TRAY}" == "1" ]]; then
    info "Registering the widget in the Plasma System Tray"
    stop_plasma
    register_system_tray
else
    info "Skipping System Tray registration"
fi

if [[ "${RESTART_PLASMA}" == "1" ]]; then
    info "Starting Plasma"
    start_plasma
else
    warn "Plasma was not restarted. Log out and back in, or restart Plasma manually."
fi

success "Prayer Times ${VERSION} is installed"
cat <<EOF

Open the System Tray overflow menu if the widget is hidden, then click its icon.
To change the city, calculation method, offsets, or alerts, use the widget's
configuration dialog.

Uninstall whenever you want:
  curl -fsSL https://raw.githubusercontent.com/${REPO}/${VERSION}/uninstall.sh | bash
EOF
