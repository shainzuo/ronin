# Ronin MCP companion servers

Web-hacking tools exposed to the Ronin agents over MCP. The goal is one setup that behaves the same on every OS Ronin installs on (macOS, Linux, Windows), with no host Node/nvm dependency where avoidable.

## How it fits together

- Ronin's backend is an MCP **client**. It speaks the **Streamable HTTP** transport only, and its SSRF egress guard blocks private/loopback/container addresses unless `MCP_ALLOW_PRIVATE_EGRESS=true`.
- Register each server in **Settings → MCP Servers**. The preset catalogue prefills the URLs below; you only fill in any secret and save.
- Servers are persisted in the backend's store file (`/opt/pentagi/data/mcp-servers.json`); the Settings UI writes it, and it overrides the `MCP_SERVERS` env seed once it exists.

## Playwright (and other headless tools) — Docker Compose service

The portable, Node-free way: run it as a container in the stack with a restart policy.

```
docker compose -f docker-compose.yml -f docker-compose-mcp.yml up -d
```

- `restart: unless-stopped` gives reboot persistence on every OS (the Docker daemon restarts it on boot).
- The container carries its own Node + browsers — nothing on the host.
- pentagi reaches it container-to-container by name: **`http://playwright-mcp:8931/mcp`** (this is the Playwright preset's URL). That is a private address, so set `MCP_ALLOW_PRIVATE_EGRESS=true`.

## Burp Suite — host bridge (the one exception)

Burp's MCP server speaks legacy HTTP+SSE and accepts **only localhost** connections, so its bridge must look like localhost to Burp:

- **Linux:** uncomment the `burp-bridge` service in `docker-compose-mcp.yml` (it uses `network_mode: host`, so the container shares the host loopback and reaches Burp as localhost). Fully containerized, Node-free.
- **macOS / Windows:** Docker Desktop cannot reach the host's `127.0.0.1`, so run the bridge on the host with [`host-bridge/burp-bridge.sh`](host-bridge/burp-bridge.sh). It finds any installed Node (PATH → Homebrew → `/usr`/snap → newest nvm), so it does not depend on a specific nvm version.
  - **macOS** reboot persistence: install the LaunchAgent in [`host-bridge/com.ronin.mcp-bridge-burp.plist`](host-bridge/com.ronin.mcp-bridge-burp.plist) (install steps are in the file's header comment).
  - **Windows** reboot persistence: run `burp-bridge.sh` under WSL, or wrap `npx supergateway …` (see the script) in a Scheduled Task / NSSM service set to start at logon.

Either way, the bridge republishes Burp on **`http://host.docker.internal:9879/mcp`** — that is the Burp preset's URL. Needs `MCP_ALLOW_PRIVATE_EGRESS=true`, and Burp Suite must be open with its MCP extension enabled on 9876.

Optional: if your Burp MCP extension can bind all interfaces, you can skip the localhost constraint and containerize the bridge on every OS.

## OWASP ZAP / Caido

Same pattern: run the tool plus its MCP server on the host, bridge it if it speaks legacy SSE, and point the preset URL at the bridge (not the tool's own API). These are not bundled; the presets are starting points.

See [`../docs/mcp-web-tooling.md`](../docs/mcp-web-tooling.md) for the transport/egress background and verification recipes.
