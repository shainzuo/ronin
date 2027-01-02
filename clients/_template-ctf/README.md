# Client: <name> (CTF)

A Ronin client layer scaffolded for capture-the-flag play. Derived from
`clients/_template/` with CTF-specific defaults: the `ctf-methodology` skill
pack and CTF-safe feature flags.

- `client.env` — non-secret build/deploy params (copy from client.env.example).
- `patches/` — patches that apply ONLY to this client, on top of core/patches.
- `provider-config/` — this client's agent->model map, LiteLLM routes (no secrets/keys).
- `skills/` — CTF skill packs (e.g. `ctf-methodology`) loaded on demand by the
  agent when `AGENT_SKILLS_ENABLED=true`.

## CTF rules (read before use)

- Only run against targets the CTF organizers explicitly authorize.
- Do not scan/probe the scoreboard, organizers' infrastructure, or other teams.
- Do not attack other players' instances or flags.
- CTF techniques are for authorized challenge targets only — do not reuse them
  against real/pentest targets without re-validating scope.

## Build & deploy

```bash
scripts/build.sh <name>     # upstream@pin + core patches + <name> patches
scripts/deploy.sh <name>    # swap running container to ronin:<name>
```

Migration safety (before deploy): the live DB goose level must equal
`MIGRATION_LEVEL` in `UPSTREAM` (currently `20260723`):

```bash
docker exec pgvector psql -U postgres -d pentagidb -tAc \
  'select max(version_id) from goose_db_version;'
```

## Scaffolding a new CTF client

```bash
cp -R clients/_template-ctf clients/<name>
# edit clients/<name>/client.env  (image tag, branding, feature flags -- NO secrets)
scripts/build.sh <name> && scripts/deploy.sh <name>
```
