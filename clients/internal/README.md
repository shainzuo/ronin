# Client: internal (client zero)

Your own build. Currently = upstream@pin + core/patches (live-provider-refresh),
deployed as `ronin:internal` on 2026-12-26 (was `pentagi:dev`/`pentagi:internal`; image repo rebranded to `ronin`).

Provider/model config is captured (non-secret) in provider-config/:
- `agents.json`  — snapshot of providers.config id=1 (model map, limits, prices). 2026-12-26.
- `litellm.yaml` — LiteLLM routes/fallbacks; all keys are `os.environ/*` refs (no literals).

To refresh the agent map from the live stack:
  docker exec pgvector psql -U postgres -d pentagidb -tAc \
    "select config from providers where id=1;" | python3 -m json.tool > provider-config/agents.json
Then re-copy LiteLLM routes into provider-config/litellm.yaml (keys stay REDACTED / env refs).
