#!/usr/bin/env bash
# Revert the running pentagi container back to the stock upstream base image.
# Usage: scripts/revert.sh [compose_dir]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
set -a; . ./UPSTREAM; set +a
COMPOSE_DIR="${1:-/Users/seyiajibola/pentagi}"
export DOCKER_HOST="${DOCKER_HOST:-unix:///var/run/docker.sock}"

REND="$(mktemp /tmp/pentagi-render.XXXXXX.env)"; chmod 600 "$REND"
trap 'rm -f "$REND"' EXIT
docker inspect pentagi --format '{{range .Config.Env}}{{println .}}{{end}}' > "$REND"
PGPW="$(docker inspect pgvector --format '{{range .Config.Env}}{{println .}}{{end}}' | grep '^POSTGRES_PASSWORD=' | head -1 | cut -d= -f2-)"
{ echo "PENTAGI_POSTGRES_USER=postgres"; echo "PENTAGI_POSTGRES_DB=pentagidb"; echo "PENTAGI_POSTGRES_PASSWORD=${PGPW}"; echo "PENTAGI_IMAGE=${BASE_IMAGE}"; } >> "$REND"
( cd "$COMPOSE_DIR" && docker compose --env-file "$REND" up -d --force-recreate --no-deps pentagi )
echo ">> reverted to $BASE_IMAGE"; sleep 6
docker ps --filter name=^/pentagi$ --format '   {{.Names}} | {{.Image}} | {{.Status}}'
