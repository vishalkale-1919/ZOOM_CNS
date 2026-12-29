#!/usr/bin/env bash
set -euo pipefail

# Generate internal TLS certificates for central server <-> gateway
if [ ! -f "certificates/server.key" ] || [ ! -f "certificates/ca.crt" ]; then
    echo "[*] Generating internal TLS certificates..."
    python scripts/generate_dev_certificates.py
fi

echo "[*] Starting Central TLS Control & UDP Media Server..."
python -u scripts/run_server.py \
    --tcp-host 127.0.0.1 \
    --tcp-port 8443 \
    --udp-host 127.0.0.1 \
    --udp-port 9000 &

SERVER_PID=$!
trap 'kill "${SERVER_PID}" 2>/dev/null || true' EXIT

sleep 2

echo "[*] Starting Browser WebSocket Gateway on 0.0.0.0:${PORT:-8765}..."
exec python -u server/browser_gateway.py \
    --ws-host 0.0.0.0 \
    --ws-port "${PORT:-8765}" \
    --tcp-host 127.0.0.1 \
    --tcp-port 8443 \
    --udp-host 127.0.0.1 \
    --udp-port 9000 \
    --ca-cert certificates/ca.crt
