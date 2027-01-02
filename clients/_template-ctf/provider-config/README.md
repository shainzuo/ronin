# provider-config

Non-secret, reproducible config for this CTF client:
- `agents.json`    — PentAGI providers.config agent->model map (DB id=1).
- `litellm.yaml`   — LiteLLM routes/fallbacks with keys/master_key REDACTED.

Export agent map from a running stack:
  docker exec pgvector psql -U postgres -d pentagidb -tAc \
    "select config from providers where id=1;" > agents.json
