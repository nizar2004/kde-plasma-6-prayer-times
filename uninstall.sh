#!/usr/bin/env bash
# Uninstall the Prayer Times plasmoid from KDE Plasma 6.
# Intended to be safe to run directly from a pipe:
#   curl -fsSL https://raw.githubusercontent.com/nizar2004/kde-plasma-6-prayer-times/v1.1.1/uninstall.sh | bash

set -Eeuo pipefail

PLASMOID_ID="org.nizar.prayertimes"
DATA_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}"
INSTALL_DIR="${DATA_HOME}/plasma/plasmoids/${PLASMOID_ID}"
CONFIG_HOME="${XDG_CONFIG_HOME:-${HOME}/.config}"
PLASMA_CONFIG="${CONFIG_HOME}/plasma-org.kde.plasma.desktop-appletsrc"
PLASMOID_CONFIG="${CONFIG_HOME}/${PLASMOID_ID}.conf"
RESTART_PLASMA="${PRAYERTIMES_RESTART:-1}"
KEEP_CONFIG="${PRAYERTIMES_KEEP_CONFIG:-0}"

usage() {
    cat <<'EOF'
Prayer Times uninstaller for KDE Plasma 6

Usage:
  uninstall.sh [options]

Options:
  --no-restart     Do not restart Plasma after uninstalling
  --keep-config    Keep the widget's personal settings
  -h, --help       Show this help
EOF
}

while (($#)); do
    case "$1" in
        --no-restart)
            RESTART_PLASMA=0
            shift
            ;;
        --keep-config)
            KEEP_CONFIG=1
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

command -v python3 >/dev/null 2>&1 || die "Required command not found: python3"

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

remove_system_tray_entry() {
    python3 - "${PLASMA_CONFIG}" "${PLASMOID_ID}" <<'PY'
from pathlib import Path
import re
import shutil
import sys
from datetime import datetime

config_path = Path(sys.argv[1])
plugin_id = sys.argv[2]

if not config_path.exists():
    print("No Plasma layout file was found; nothing to unregister.")
    raise SystemExit(0)

content = config_path.read_text(encoding="utf-8").splitlines(keepends=True)
header_pattern = re.compile(r"^\s*\[(.+)\]\s*$")


def tokens_for(line):
    if not header_pattern.match(line):
        return None
    return re.findall(r"\[([^\]]+)\]", line)


def parse_sections(lines):
    sections = []
    current = None
    for index, line in enumerate(lines):
        tokens = tokens_for(line)
        if tokens is not None:
            current = {
                "header": line.rstrip("\r\n"),
                "tokens": tokens,
                "start": index,
                "body_start": index + 1,
                "end": len(lines),
            }
            sections.append(current)
        elif current is not None:
            current["end"] = index
    for position, section in enumerate(sections):
        section["body_end"] = sections[position + 1]["start"] if position + 1 < len(sections) else len(lines)
    return sections


def value_for(section, lines, key):
    pattern = re.compile(r"^\s*" + re.escape(key) + r"\s*=\s*(.*?)\s*$")
    for line in lines[section["body_start"]:section["body_end"]]:
        match = pattern.match(line)
        if match:
            return match.group(1)
    return None


def remove_plugin_from_lists(section, lines):
    for key in ("extraItems", "knownItems", "hiddenItems"):
        pattern = re.compile(r"^(\s*" + re.escape(key) + r"\s*=\s*)(.*?)(\r?\n?)$")
        for index in range(section["body_start"], section["body_end"]):
            match = pattern.match(lines[index])
            if not match:
                continue
            values = [item for item in match.group(2).split(",") if item and item != plugin_id]
            if values:
                lines[index] = match.group(1) + ",".join(values) + (match.group(3) or "\n")
            else:
                lines[index] = ""


sections = parse_sections(content)
remove_ranges = []
for index, section in enumerate(sections):
    if value_for(section, content, "plugin") != plugin_id:
        continue

    # A configured widget also has nested [Configuration] sections. Remove the
    # complete Plasma subtree, not only its top-level applet header.
    parent_tokens = tuple(section["tokens"])
    descendants = []
    for candidate in sections[index + 1:]:
        candidate_tokens = tuple(candidate["tokens"])
        if len(candidate_tokens) > len(parent_tokens) and candidate_tokens[:len(parent_tokens)] == parent_tokens:
            descendants.append(candidate)
        else:
            break

    end = descendants[-1]["body_end"] if descendants else section["body_end"]
    if end < len(content) and not content[end].strip():
        end += 1
    remove_ranges.append((section["start"], end))

if remove_ranges:
    # Merge overlapping ranges before deleting in reverse document order.
    merged_ranges = []
    for start, end in sorted(remove_ranges):
        if merged_ranges and start <= merged_ranges[-1][1]:
            merged_ranges[-1] = (merged_ranges[-1][0], max(merged_ranges[-1][1], end))
        else:
            merged_ranges.append((start, end))
    for start, end in reversed(merged_ranges):
        del content[start:end]

sections = parse_sections(content)
for section in sections:
    tokens = section["tokens"]
    if len(tokens) == 5 and tokens[0] == "Containments" and tokens[2] == "Applets" and tokens[4] == "General":
        remove_plugin_from_lists(section, content)

backup = config_path.with_name(config_path.name + ".bak-prayertimes-uninstall")
shutil.copy2(config_path, backup)
config_path.write_text("".join(content), encoding="utf-8")
print(f"Plasma layout backup: {backup}")
print("Removed Prayer Times from the Plasma layout.")
PY
}

info "Stopping Plasma while updating the widget layout"
stop_plasma

if [[ -d "${INSTALL_DIR}" ]]; then
    info "Removing ${INSTALL_DIR}"
    rm -rf -- "${INSTALL_DIR}"
    success "Plasmoid files removed"
else
    warn "The plasmoid package was not installed at ${INSTALL_DIR}"
fi

# Updates are backed up beside the active package. They are not needed after a
# complete uninstall and would otherwise be discovered as additional widgets.
shopt -s nullglob
PACKAGE_BACKUPS=("${INSTALL_DIR}".backup.*)
shopt -u nullglob
if ((${#PACKAGE_BACKUPS[@]})); then
    info "Removing ${#PACKAGE_BACKUPS[@]} installer backup(s)"
    rm -rf -- "${PACKAGE_BACKUPS[@]}"
    success "Installer backups removed"
fi

info "Removing the System Tray entry"
remove_system_tray_entry

if [[ "${KEEP_CONFIG}" != "1" ]]; then
    if [[ -f "${PLASMOID_CONFIG}" ]]; then
        rm -f -- "${PLASMOID_CONFIG}"
        success "Personal widget settings removed"
    fi
else
    warn "Personal widget settings were kept at ${PLASMOID_CONFIG}"
fi

if [[ "${RESTART_PLASMA}" == "1" ]]; then
    info "Starting Plasma"
    start_plasma
else
    warn "Plasma was not restarted. Log out and back in, or restart Plasma manually."
fi

success "Prayer Times has been uninstalled"
