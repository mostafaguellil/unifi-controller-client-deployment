#!/usr/bin/env bash
# UniFi OS Server 6.0.24 - macOS installer helper
# Usage: bash ./scripts/install-unifi-mac.sh
# Run as the logged-in user; do NOT use sudo.

set -euo pipefail

SERVER_VERSION="6.0.24"
WEB_PORT="11143"
INFORM_PORT="8080"
BASE_URL="https://fw-download.ubnt.com/data/unifi-os-server"

info() { printf '\033[32m[+]\033[0m %s\n' "$*"; }
die()  { printf '\033[31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

listening() {
  nc -z 127.0.0.1 "$1" >/dev/null 2>&1
}

# Pre-flight checks
[[ "$(uname -s)" == "Darwin" ]] || die "This script is for macOS."
[[ "$EUID" -ne 0 ]] || die "Run as your normal logged-in user, without sudo."

VERSION="$(sw_vers -productVersion)"
IFS='.' read -r MAJOR MINOR _ <<< "$VERSION"
(( MAJOR > 13 || (MAJOR == 13 && MINOR >= 1) )) ||
  die "macOS 13.1 or later is required. Detected: $VERSION"

ARCH="$(uname -m)"
case "$ARCH" in
  arm64)
    INSTALLER_URL="$BASE_URL/fdbe-macOS-dmg-arm64-6.0.24-594c9a80-7822-5d06-b9cb-d1daf3b97721.dmg"
    ;;
  x86_64)
    INSTALLER_URL="$BASE_URL/72d9-macOS-dmg-amd64-6.0.24-2d03150a-8079-5745-82b6-379d78c4c677.dmg"
    ;;
  *)
    die "Unsupported Mac architecture: $ARCH. Use Intel (x86_64) or Apple Silicon (arm64)."
    ;;
esac

if ! listening "$WEB_PORT"; then
  listening "$INFORM_PORT" &&
    die "TCP port $INFORM_PORT is already in use. Identify the application before continuing."

  FREE_GB="$(df -g / | awk 'NR==2 {print $4}')"
  [[ "$FREE_GB" =~ ^[0-9]+$ ]] || die "Could not determine free disk space."
  (( FREE_GB >= 20 )) || die "At least 20 GB free space is recommended. Found $FREE_GB GB."

  mkdir -p "$HOME/Downloads"
  DMG="$HOME/Downloads/unifi-os-server-$SERVER_VERSION.dmg"

  info "Downloading UniFi OS Server $SERVER_VERSION for $ARCH..."
  curl --fail --location --progress-bar --output "$DMG" "$INSTALLER_URL" ||
    die "Download failed. Check connectivity and the official Ubiquiti download page."

  hdiutil verify -quiet "$DMG" || die "DMG integrity verification failed. Do not open the file."

  info "Opening the installer. Follow the macOS installation instructions."
  info "If Gatekeeper displays a warning, verify the app's publisher before allowing it."
  open "$DMG"
  read -r -p "Press Enter after UniFi OS Server has been installed and launched... "
else
  info "TCP $WEB_PORT is already listening; skipping installer download."
fi

# Report
info "Checking the local web interface..."
WEB_STATUS="not responding yet"
for _ in $(seq 1 90); do
  if listening "$WEB_PORT"; then
    WEB_STATUS="listening"
    break
  fi
  sleep 5
done

INTERFACE="$(route -n get default 2>/dev/null | awk '/interface:/{print $2; exit}')"
IP="unknown"
if [[ -n "$INTERFACE" ]]; then
  IP="$(ipconfig getifaddr "$INTERFACE" 2>/dev/null || echo "unknown")"
fi

cat <<INFO

========== UniFi OS Server ==========
 Web interface : https://${IP}:${WEB_PORT}
 Inform URL    : http://${IP}:${INFORM_PORT}/inform
 Host / IP     : $(hostname) / ${IP} (${INTERFACE:-unknown})
 Web UI status : ${WEB_STATUS}

Next: complete the setup wizard, reserve the server IP in DHCP, and test adoption.
For devices on other VLANs, review docs/firewall-and-ports.md.
Keep the Mac awake and connected to power while it hosts the controller.
If macOS asks to allow incoming connections, review the prompt and allow the app if expected.
INFO
