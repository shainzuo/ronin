# Client: internal (client zero)

Your own build. Currently = upstream@pin + core/patches (live-provider-refresh),
deployed as `pentagi:dev` on 2026-12-26 (rename to `pentagi:internal` on next build).

To snapshot the live provider/model config into provider-config/ (non-secret):
  docker exec pgvector psql -U postgres -d pentagidb -tAc \
    "select config from providers where id=1;" > provider-config/agents.json
Then redact and copy LiteLLM routes into provider-config/litellm.yaml.
