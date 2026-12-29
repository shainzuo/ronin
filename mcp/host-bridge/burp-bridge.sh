#!/bin/sh
# Ronin — Burp Suite MCP host bridge.
#
# Burp's MCP server speaks the legacy HTTP+SSE transport and accepts only
# localhost connections. Ronin's MCP client speaks Streamable HTTP. This bridge
# (supergateway) connects to Burp as localhost and republishes it as Streamable
# HTTP on 127.0.0.1:9879, so the pentagi container can consume it via
# host.docker.internal. --cors allowlists only the container's own origin, so
# the MCP DNS-rebinding check stays on for everything else.
#
# This must run on the HOST (on macOS/Windows a container cannot reach the
# host's 127.0.0.1 to look like localhost to Burp). On Linux, prefer the
# host-network container in docker-compose-mcp.yml instead of this script.
#
# Node is located generically (no pinned version) because init systems start
# this with a minimal PATH. Requires Node (any recent LTS) + network for `npx`.

find_node() {
  if command -v node >/dev/null 2>&1; then command -v node; return 0; fi
  for p in /opt/homebrew/bin/node /usr/local/bin/node /usr/bin/node /snap/bin/node; do
    [ -x "$p" ] && { echo "$p"; return 0; }
  done
  newest=$(ls -d "$HOME"/.nvm/versions/node/*/bin/node 2>/dev/null | sort -V | tail -1)
  [ -n "$newest" ] && [ -x "$newest" ] && { echo "$newest"; return 0; }
  return 1
}

NODE="$(find_node)"
if [ -z "$NODE" ]; then
  echo "burp-bridge: no Node runtime found (looked on PATH, Homebrew, /usr, snap, nvm)" >&2
  exit 127
fi
export PATH="$(dirname "$NODE"):$PATH"

BURP_URL="${BURP_MCP_URL:-http://127.0.0.1:9876/}"   # Burp's own MCP endpoint
BRIDGE_PORT="${BURP_BRIDGE_PORT:-9879}"              # port the container connects to

exec npx -y supergateway \
  --sse "$BURP_URL" \
  --outputTransport streamableHttp \
  --host 127.0.0.1 \
  --port "$BRIDGE_PORT" \
  --streamableHttpPath /mcp \
  --cors "http://host.docker.internal:${BRIDGE_PORT}" \
  --logLevel info
