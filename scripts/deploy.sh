#!/usr/bin/env bash
# Swap the running pentagi container to ronin:<client> WITHOUT needing the
# root-owned .env. Rebuilds compose's env from the running container + pgvector,
# so compose never reads .env. Validated approach (2026-12-26).
# Usage:
#   scripts/deploy.sh <client> [compose_dir]        # deploy ronin:<client>  (rolling)
#   scripts/deploy.sh --version 0.1.0 [compose_dir] # deploy ronin:0.1.0     (release)
#   scripts/deploy.sh --image ronin:0.1.0 [compose_dir]  # deploy an explicit image ref
# --version/--image are self-documenting ways to pin a release without abusing the
# client arg as a tag. IMAGE_REPO (default ronin) sets the repo for --version.
set -euo pipefail

IMAGE_REPO="${IMAGE_REPO:-ronin}"
CLIENT=""; VERSION=""; IMAGE=""; COMPOSE_DIR=""
while [ $# -gt 0 ]; do
  case "$1" in
    --version|-v) VERSION="${2:?--version needs a value}"; shift 2 ;;
    --image|-i)   IMAGE="${2:?--image needs a value}"; shift 2 ;;
    --client|-c)  CLIENT="${2:?--client needs a value}"; shift 2 ;;
    --compose-dir) COMPOSE_DIR="${2:?--compose-dir needs a value}"; shift 2 ;;
    -h|--help) grep '^#' "$0" | grep -v '^#!' | sed 's/^# \{0,1\}//'; exit 0 ;;
    --*) echo "unknown flag: $1"; exit 1 ;;
    *)  # positional: first = client (if not already set by a flag), second = compose_dir
        if [ -z "$CLIENT" ] && [ -z "$VERSION" ] && [ -z "$IMAGE" ]; then CLIENT="$1";
        elif [ -z "$COMPOSE_DIR" ]; then COMPOSE_DIR="$1";
        else echo "unexpected argument: $1"; exit 1; fi
        shift ;;
  esac
done
COMPOSE_DIR="${COMPOSE_DIR:-/Users/seyiajibola/pentagi}"

# Resolve the image to deploy (precedence: --image > --version > client)
if [ -n "$IMAGE" ]; then :
elif [ -n "$VERSION" ]; then IMAGE="$IMAGE_REPO:${VERSION#v}"
elif [ -n "$CLIENT" ]; then IMAGE="$IMAGE_REPO:$CLIENT"
else echo "usage: deploy.sh <client> | --version <v> | --image <ref> [compose_dir]"; exit 1; fi

export DOCKER_HOST="${DOCKER_HOST:-unix:///var/run/docker.sock}"

docker image inspect "$IMAGE" >/dev/null 2>&1 || { echo "image $IMAGE not found -- build it first (scripts/build.sh <client>)"; exit 1; }
echo ">> deploying $IMAGE  (compose: $COMPOSE_DIR)"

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
  # Optional: swap the terminal/pentest sandbox to the Ronin-owned toolbox image.
  # Set TOOLBOX_IMAGE=ronin-toolbox:latest (or any ref) to enable.
  if [ -n "${TOOLBOX_IMAGE:-}" ]; then
    docker image inspect "$TOOLBOX_IMAGE" >/dev/null 2>&1 || { echo "toolbox image $TOOLBOX_IMAGE not found -- build it first (scripts/build-toolbox.sh)"; exit 1; }
    echo "DOCKER_DEFAULT_IMAGE_FOR_PENTEST=${TOOLBOX_IMAGE}"
    echo "DOCKER_IMAGE_SELECTION_MODE=fixed"
  fi
} >> "$REND"

# COMPOSE_IGNORE_ORPHANS: this deploy loads only the base docker-compose.yml, so any
# service from an overlay file (docker-compose-mcp.yml, observability, ...) looks like an
# orphan to compose. Silence the warning without deleting those containers -- NOT
# --remove-orphans, which would tear them down on every deploy.
( cd "$COMPOSE_DIR" && COMPOSE_IGNORE_ORPHANS=true docker compose --env-file "$REND" up -d --force-recreate --no-deps pentagi )

echo ">> waiting for health..."; sleep 8
docker ps --filter name=^/pentagi$ --format '   {{.Names}} | {{.Image}} | {{.Status}}'
docker logs pentagi 2>&1 | tail -3
