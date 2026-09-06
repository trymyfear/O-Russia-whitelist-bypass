#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Whitelist Bypass — Reverse Tunnel Egress Test
# Run on Russian Relay to verify traffic routes through Foreign VPS.
# ==============================================================================

test_socks_port="${SOCKS_PORT:-10808}"

echo "Testing reverse tunnel egress via 127.0.0.1:$test_socks_port..."
if egress="$(curl -fsS --max-time 15 --socks5-hostname "127.0.0.1:$test_socks_port" https://api.ipify.org 2>/dev/null || curl -fsS --max-time 15 --socks5-hostname "127.0.0.1:$test_socks_port" https://ifconfig.me)"; then
  printf 'DIRECT_FOREIGN_EGRESS=%s\n' "$egress"
  echo "SUCCESS: Reverse tunnel is active and routing traffic through Foreign VPS ($egress)!"
else
  result=$?
  printf 'DIRECT_FOREIGN_CURL_FAILED=%s\n' "$result" >&2
  echo "ERROR: Unable to connect through reverse proxy. Ensure both whitelist-bypass-relay and whitelist-bypass-foreign services are running." >&2
  exit "$result"
fi
