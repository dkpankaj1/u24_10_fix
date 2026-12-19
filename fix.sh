#!/usr/bin/env bash
#
# Repair APT repositories on Ubuntu 24.10 (Oracular Oriole), which is EOL.
# Redirects the standard Ubuntu archive/security URLs to old-releases.
#
# Usage:
#   chmod +x install.sh
#   sudo ./install.sh
#
set -Eeuo pipefail

readonly EXPECTED_CODENAME="oracular"
readonly ARCHIVE_URL="http://old-releases.ubuntu.com/ubuntu"

log() {
    printf '\n[%s] %s\n' "$(date '+%H:%M:%S')" "$*"
}

die() {
    printf '\nERROR: %s\n' "$*" >&2
    exit 1
}

if [[ "${EUID}" -ne 0 ]]; then
    die "Run this script with sudo: sudo $0"
fi

if [[ ! -r /etc/os-release ]]; then
    die "Cannot read /etc/os-release. This script is intended for Ubuntu."
fi

# shellcheck disable=SC1091
source /etc/os-release

if [[ "${ID:-}" != "ubuntu" ]]; then
    die "This script supports Ubuntu only (detected: ${ID:-unknown})."
fi

if [[ "${VERSION_CODENAME:-}" != "${EXPECTED_CODENAME}" ]]; then
    die "Expected Ubuntu 24.10 (oracular), detected ${PRETTY_NAME:-${VERSION_CODENAME:-unknown}}. No changes made."
fi

log "Detected Ubuntu 24.10 (Oracular Oriole)."

# Back up APT source configuration before editing it.
backup_dir="/root/apt-sources-backup-$(date '+%Y%m%d-%H%M%S')"
mkdir -p "${backup_dir}"

if [[ -f /etc/apt/sources.list ]]; then
    cp -a /etc/apt/sources.list "${backup_dir}/"
fi

if [[ -d /etc/apt/sources.list.d ]]; then
    cp -a /etc/apt/sources.list.d "${backup_dir}/"
fi

log "APT source backup saved to ${backup_dir}"

# Rewrite standard Ubuntu archive and security hosts in legacy .list files
# and modern deb822 .sources files. Keep suites/components unchanged.
mapfile -t source_files < <(
    find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -print
)

changed=0
for file in "${source_files[@]}"; do
    if grep -Eq 'https?://(archive|security)\.ubuntu\.com/ubuntu' "${file}"; then
        sed -i \
            -e "s|https\?://archive\.ubuntu\.com/ubuntu|${ARCHIVE_URL}|g" \
            -e "s|https\?://security\.ubuntu\.com/ubuntu|${ARCHIVE_URL}|g" \
            "${file}"
        log "Updated ${file}"
        ((changed += 1))
    fi
done

if [[ "${changed}" -eq 0 ]]; then
    log "No standard archive.ubuntu.com/security.ubuntu.com URLs found."
    log "Current source configuration will still be refreshed."
fi

log "Clearing cached package indexes..."
apt-get clean
rm -rf /var/lib/apt/lists/*

log "Refreshing package indexes from old-releases.ubuntu.com..."
if ! apt-get update; then
    die "apt-get update failed. Check network/DNS and inspect files under /etc/apt/sources.list.d/. Backup: ${backup_dir}"
fi

log "APT repository repair completed."
printf '\nYou can now install packages, for example:\n'
printf '  sudo apt install openssh-server\n\n'
printf 'IMPORTANT: Ubuntu 24.10 is end-of-life and no longer receives security updates.\n'
printf 'Use this only as a temporary repair; migrate to a supported Ubuntu LTS release.\n'
