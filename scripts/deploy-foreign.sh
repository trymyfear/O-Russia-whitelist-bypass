#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Whitelist Bypass — Foreign Exit (Reverse Bridge) Deployment Script
# Run this script directly on the Foreign VPS (or via SSH as root).
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"

echo "=== [1/5] Installing Xray-core for Foreign Exit ==="
bash "$SCRIPT_DIR/install-xray-core.sh" foreign

XRAY_BIN="/opt/whitelist-bypass/foreign/bin/xray"
CONFIG_DIR="/opt/whitelist-bypass/foreign/config"
CONFIG_FILE="$CONFIG_DIR/config.json"
SERVICE_FILE="/etc/systemd/system/whitelist-bypass-foreign.service"

mkdir -p "$CONFIG_DIR"

echo "=== [2/5] Checking Russian Relay Connection Settings ==="
RUSSIAN_IP="${RUSSIAN_IP:-}"
RELAY_REALITY_PUBLIC_KEY="${RELAY_REALITY_PUBLIC_KEY:-}"
RELAY_SHORT_ID="${RELAY_SHORT_ID:-}"
HOP_UUID="${HOP_UUID:-}"
RELAY_SNI="${RELAY_SNI:-ya.ru}"

if [[ -z "$RUSSIAN_IP" || -z "$RELAY_REALITY_PUBLIC_KEY" || -z "$RELAY_SHORT_ID" || -z "$HOP_UUID" ]]; then
  echo "Error: The following environment variables are required from Russian Relay:" >&2
  echo "  RUSSIAN_IP, RELAY_REALITY_PUBLIC_KEY, RELAY_SHORT_ID, HOP_UUID" >&2
  echo "Run deploy-relay.sh on your Russian Relay first, then copy the output values here." >&2
  exit 1
fi

echo "=== [3/5] Generating config.json from template ==="
TEMPLATE_FILE="$REPO_ROOT/config/templates/foreign.json.tmpl"
if [[ ! -f "$TEMPLATE_FILE" ]]; then
  TEMPLATE_FILE="$SCRIPT_DIR/../config/templates/foreign.json.tmpl"
fi

sed \
  -e "s|__RELAY_IP__|$RUSSIAN_IP|g" \
  -e "s|__HOP_UUID__|$HOP_UUID|g" \
  -e "s|__RELAY_SNI__|$RELAY_SNI|g" \
  -e "s|__RELAY_PUBLIC_KEY__|$RELAY_REALITY_PUBLIC_KEY|g" \
  -e "s|__RELAY_SHORT_ID__|$RELAY_SHORT_ID|g" \
  "$TEMPLATE_FILE" > "$CONFIG_FILE"

chown -R root:whitelist-bypass "/opt/whitelist-bypass/foreign"
chmod 0640 "$CONFIG_FILE"

echo "Validating Xray configuration..."
"$XRAY_BIN" run -test -config "$CONFIG_FILE"

echo "=== [4/5] Installing and starting systemd service ==="
cp "$REPO_ROOT/systemd/whitelist-bypass-foreign.service" "$SERVICE_FILE"
systemctl daemon-reload
systemctl enable whitelist-bypass-foreign.service
systemctl restart whitelist-bypass-foreign.service
systemctl is-active --quiet whitelist-bypass-foreign.service

echo "=== [5/5] Foreign Exit Deployment Complete! ==="
echo "Reverse bridge is connected to Russian Relay ($RUSSIAN_IP)."