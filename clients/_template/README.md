# Client: <name>

- `client.env` — non-secret build/deploy params (copy from client.env.example).
- `patches/` — patches that apply ONLY to this client, on top of core/patches.
- `provider-config/` — this client's agent->model map, LiteLLM routes (no secrets/keys).

Build & deploy: `scripts/build.sh <name>` then `scripts/deploy.sh <name>`.
