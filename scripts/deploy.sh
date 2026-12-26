#!/usr/bin/env bash
# Swap the running pentagi container to ronin:<client> WITHOUT needing the
# root-owned .env. Rebuilds compose's env from the running container + pgvector,
# so compose never reads .env. Validated approach (2026-12-26).
# Usage: scripts/deploy.sh <client> [compose_dir]
set -euo pipefail

CLIENT="${1:?usage: deploy.sh <client> [compose_dir]}"
COMPOSE_DIR="${2:-/Users/seyiajibola/pentagi}"
IMAGE_REPO="${IMAGE_REPO:-ronin}"
IMAGE="$IMAGE_REPO:$CLIENT"
export DOCKER_HOST="${DOCKER_HOST:-unix:///var/run/docker.sock}"

docker image inspect "$IMAGE" >/dev/null 2>&1 || { echo "image $IMAGE not found -- run scripts/build.sh $CLIENT first"; exit 1; }

REND="$(mktemp /tmp/pentagi-render.XXXXXX.env)"; chmod 600 "$REND"
trap 'rm -f "$REND"' EXIT

# Container env (resolved API keys etc.) from the currently running pentagi
docker inspect pentagi --format '{{range .Config.Env}}{{println .}}{{end}}' > "$REND"
# DATABASE_URL is rebuilt by compose from these substitution-only vars; the real
# postgres password lives in the pgvector container, not in Config.Env.
PGPW="$(docker inspect pgvector --format '{{range .Config.Env}}{{println .}}{{end}}' | grep '^POSTGRES_PASSWORD=' | head -1 | cut -d= -f2-)"
{
  echo "PENTAGI_POSTGRES_USER=postgres"
  echo "PENTAGI_POSTGRES_DB=pentagidb"
  echo "PENTAGI_POSTGRES_PASSWORD=${PGPW}"
  echo "PENTAGI_IMAGE=${IMAGE}"
} >> "$REND"

( cd "$COMPOSE_DIR" && docker compose --env-file "$REND" up -d --force-recreate --no-deps pentagi )

echo ">> waiting for health..."; sleep 8
docker ps --filter name=^/pentagi$ --format '   {{.Names}} | {{.Image}} | {{.Status}}'
docker logs pentagi 2>&1 | tail -3
