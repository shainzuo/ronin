# Wiring web-hacking tools into Ronin over MCP

Ronin's agents can call external tools exposed over the Model Context Protocol (MCP). This is the supported way to put a real web-hacking tool — a browser driver, a proxy, a scanner — in the pentester agent's hands without adding engine code. The MCP client shipped in core patches 0003–0005; this page is how an operator attaches a server to it.

This is enablement, not an engine change: everything here is configuration against the client Ronin already runs.

> **Productized setup (v0.12.0+):** the recommended, cross-OS way to run the bundled companions is now [`mcp/README.md`](../mcp/README.md) — Playwright (and other headless tools) as a `restart: unless-stopped` Docker Compose service in [`docker-compose-mcp.yml`](../mcp/README.md) (no host Node/nvm), and the Burp bridge via [`mcp/host-bridge/`](../mcp/host-bridge/). The Settings → MCP Servers presets prefill the matching URLs (`http://playwright-mcp:8931/mcp`, `http://host.docker.internal:9879/mcp`). The sections below remain the transport/egress reference.

## How Ronin consumes an MCP server

1. Turn the client on: `MCP_ENABLED=true`.
2. Declare servers one of three ways (the writable store wins over the seed when it exists):
   - **Inline** — `MCP_SERVERS` holds `mcp.json`-shaped JSON (see below).
   - **File** — `MCP_SERVERS_CONFIG_PATH` points to a file of the same shape (read when `MCP_SERVERS` is empty).
   - **UI** — Settings → MCP Servers (file-backed CRUD under the data dir); add, edit and disable servers there and watch their connection status and advertised tools.
3. On connection Ronin lists each server's tools and offers them to the agents as `mcp__<server>__<tool>`. The pentester executor injects them, so a connected server's tools show up in the pentester's toolset automatically.

Config shape (`mcp.json`):

```json
{
  "mcpServers": {
    "<name>": { "url": "http://host:port/mcp", "headers": { "Authorization": "Bearer …" } },
    "<name2>": { "command": "npx", "args": ["-y", "some-mcp-server"], "env": { "KEY": "…" } }
  }
}
```

`url` ⇒ an HTTP server; `command` ⇒ a stdio subprocess. Give exactly one.

## Two rules that decide whether a server connects

These are the two things that trip up locally-run security tools, so check them first.

### 1. Transport: Streamable HTTP only

Ronin's HTTP MCP client implements **Streamable HTTP (MCP revision 2025-03-26)**: the client POSTs JSON-RPC to one `url` and reads a JSON or `text/event-stream` reply. It does **not** implement the older **HTTP+SSE dual-endpoint transport (2024-11-05)** — the kind where you `GET /` an event stream that hands back a `?sessionId=…` endpoint to POST to. A server that offers only the legacy transport is reported **failed**.

Quick test against a candidate server:

```bash
curl -i -X POST http://HOST:PORT/mcp \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  --data '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"probe","version":"1.0"}}}'
```

- A `200` whose body carries an `initialize` **result** (JSON, or `event: message` with the result inline) ⇒ Streamable HTTP ⇒ Ronin can use it directly.
- A `400 "sessionId query parameter is not provided"`, or a `GET` that returns `event: endpoint` / `data: ?sessionId=…` ⇒ legacy SSE ⇒ Ronin cannot use it directly; put a bridge in front (see Burp below).

### 2. Egress: private and loopback are refused by default

For `url` servers the client enforces an SSRF egress baseline: it refuses to dial a loopback, link-local or private address unless `MCP_ALLOW_PRIVATE_EGRESS=true`. This matters because Ronin runs in a container and a tool on the operator's host is reached as `host.docker.internal`, which resolves to a **private** address (e.g. `192.168.65.254` under Docker Desktop). So any host-local tool needs `MCP_ALLOW_PRIVATE_EGRESS=true`. Stdio (`command`) servers are not affected — they are a subprocess, not an HTTP dial.

Also note a server that binds to `127.0.0.1` on the host is **not** reachable from the container even with egress allowed, and often returns `403` to a non-local caller. Bind it to an interface the container can reach (`--host 0.0.0.0` or the Docker gateway), or run a bridge on the host (below).

## Recipes

### Playwright MCP — browser automation (verified)

Playwright MCP speaks Streamable HTTP natively and connects to Ronin's client cleanly — verified against this build: Ronin's `pkg/mcp` client connected and enumerated all 25 tools (`browser_navigate`, `browser_click`, `browser_evaluate`, `browser_snapshot`, `browser_network_requests`, `browser_fill_form`, …). This gives the pentester authenticated, stateful, JS-capable browsing — the gap the read-only `browser` scrape tool leaves.

Run it where the container can reach it, then point Ronin at it:

```bash
# on the host (bind 0.0.0.0 so the container can reach it; --headless for no UI)
npx -y @playwright/mcp@latest --port 8931 --host 0.0.0.0 --headless
```

```json
{ "mcpServers": { "playwright": { "url": "http://host.docker.internal:8931/mcp" } } }
```

with `MCP_ENABLED=true` and `MCP_ALLOW_PRIVATE_EGRESS=true` (host.docker.internal is private). The browser launches only when a navigation tool is first called, so the tool list is available before any browser download.

### Burp Suite MCP (PortSwigger) — needs a host-side bridge (verified)

The PortSwigger Burp MCP server (default host `:9876`) does **not** connect to Ronin directly, for two reasons confirmed against a live instance:

- it speaks the **legacy HTTP+SSE transport** (`GET /` → `event: endpoint` / `data: ?sessionId=…`), which Ronin's Streamable-HTTP client rejects; and
- it is **local-only**: `GET /` from the host returns `200`, but from the Ronin container it returns `403` — so the container cannot reach it even with egress allowed, with or without a transport bridge run inside the container.

The working shape is a **bridge on the host** that talks to Burp as a local client over SSE and re-exposes Streamable HTTP on an interface the container can reach — e.g. `mcp-proxy` fronting `http://127.0.0.1:9876` and listening on `0.0.0.0:<port>`. Ronin then uses:

```json
{ "mcpServers": { "burp": { "url": "http://host.docker.internal:<bridge-port>/mcp" } } }
```

with `MCP_ALLOW_PRIVATE_EGRESS=true`. Exact bridge flags depend on the proxy you choose; confirm the bridge answers the `initialize` probe above as Streamable HTTP before pointing Ronin at it. (The bridge-fronted path has not been run end to end here — the two blockers above are what is verified.)

Burp's toolset over MCP includes `send_http1_request`/`send_http2_request`, `create_repeater_tab`, `send_to_intruder`, `get_proxy_http_history`, `get_scanner_issues`, `set_proxy_intercept_state` and `generate_collaborator_payload` — i.e. repeater/intruder/proxy/scanner/collaborator driving.

### OWASP ZAP MCP — same pattern as Burp

ZAP's MCP add-on is the same shape as Burp: a locally-run security tool, typically SSE-based and localhost-bound. Treat it like Burp — put a Streamable-HTTP bridge on the host and allow private egress — and verify its transport with the `initialize` probe for your ZAP/add-on version before relying on it. (Not independently verified here.)

## Security notes

- **Untrusted boundary.** MCP tool output is third-party content entering the agent. When guardrails (`GUARDRAILS_ENABLED`) are on, they screen MCP tool arguments outbound and results inbound for injection and secret-leak patterns, exactly as for the web/search tools.
- **Egress.** Leave `MCP_ALLOW_PRIVATE_EGRESS` off unless you need a host-local or LAN tool; it widens where Ronin's own HTTP client may connect.
- **Stdio trust.** A `command` server runs as a subprocess on the backend host, outside the agent's Docker sandbox. Add only servers you trust; it is operator-only configuration.
- **Timeout.** `MCP_CALL_TIMEOUT` (seconds) bounds each call.

## What was verified (2026-12-29)

- Playwright MCP ⇄ Ronin's `pkg/mcp` client over Streamable HTTP: connected, 25 tools enumerated.
- Burp MCP: legacy SSE transport and local-only access both confirmed against a live instance; direct connection from Ronin not possible; host-side bridge is the path.
- Container → host reachability (`host.docker.internal`) and the private-egress requirement confirmed on the running deployment.
