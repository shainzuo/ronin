#!/usr/bin/env bash
# Build a client image: upstream@pin + core patches + client patches -> ronin:<client>
# Usage: scripts/build.sh <client>        (e.g. scripts/build.sh internal)
set -euo pipefail

CLIENT="${1:?usage: build.sh <client>}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

[ -d "clients/$CLIENT" ] || { echo "No such client: clients/$CLIENT (run scripts/new-client.sh $CLIENT)"; exit 1; }

# Load pinned upstream coordinates
set -a; . ./UPSTREAM; set +a

WORK="$ROOT/.upstream"        # gitignored working checkout of upstream
IMAGE_REPO="${IMAGE_REPO:-ronin}"   # product brand; override via env if needed
IMAGE="$IMAGE_REPO:$CLIENT"
REPO_SHA="$(git rev-parse --short HEAD 2>/dev/null || echo nogit)"
BUILD_DATE="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
# Version from the nearest git tag (strip leading 'v'); -dirty/-N-g<sha> if ahead
# of the tag or with uncommitted changes. Empty only if git/describe unavailable.
VERSION="$(git describe --tags --always --dirty 2>/dev/null | sed 's/^v//')"

echo ">> upstream $UPSTREAM_COMMIT  base $BASE_IMAGE  client $CLIENT  repo $REPO_SHA"

# 1. Fetch upstream at the exact pin (shallow, reused if already present)
if [ ! -d "$WORK/.git" ]; then
  rm -rf "$WORK"; git clone "$UPSTREAM_REPO" "$WORK"
fi
git -C "$WORK" fetch --depth 1 origin "$UPSTREAM_COMMIT" 2>/dev/null || git -C "$WORK" fetch origin
git -C "$WORK" checkout -q -f "$UPSTREAM_COMMIT"
git -C "$WORK" clean -fdq
git -C "$WORK" reset -q --hard "$UPSTREAM_COMMIT"

# 2. Apply core patches, then this client's patches (numeric order)
apply_patches() {
  local dir="$1"
  [ -d "$dir" ] || return 0
  for p in $(ls "$dir"/*.patch 2>/dev/null | sort); do
    echo ">> applying $(basename "$p")"
    git -C "$WORK" apply --check "$p" || { echo "!! patch does not apply cleanly: $p"; echo "   (upstream likely moved -- re-roll this patch against $UPSTREAM_COMMIT)"; exit 2; }
    git -C "$WORK" apply "$p"
  done
}
apply_patches "$ROOT/core/patches"
apply_patches "$ROOT/clients/$CLIENT/patches"

# 2b. Stage the skill library into the build context: core skills first, then the
# client's skills on top (same skill name replaces the core one whole).
SKILLS_STAGE="$WORK/.ronin-skills"
rm -rf "$SKILLS_STAGE"
mkdir -p "$SKILLS_STAGE"
for src in "$ROOT/core/skills" "$ROOT/clients/$CLIENT/skills"; do
  [ -d "$src" ] || continue
  for d in "$src"/*/; do
    [ -f "$d/SKILL.md" ] || continue
    name="$(basename "$d")"
    rm -rf "$SKILLS_STAGE/$name"
    cp -R "$d" "$SKILLS_STAGE/$name"
  done
done

# 3. Build the overlay image (only the patched binary is compiled)
DOCKER_HOST="${DOCKER_HOST:-unix:///var/run/docker.sock}" \
docker build \
  -f "$ROOT/core/docker/Dockerfile.overlay" \
  --build-arg GO_IMAGE="$GO_IMAGE" \
  --build-arg BASE_IMAGE="$BASE_IMAGE" \
  --build-arg UPSTREAM_COMMIT="$UPSTREAM_COMMIT" \
  --build-arg REPO_SHA="$REPO_SHA" \
  --build-arg CLIENT="$CLIENT" \
  --build-arg BUILD_DATE="$BUILD_DATE" \
  --build-arg VERSION="${VERSION:-0.0.0}" \
  -t "$IMAGE" \
  "$WORK"

echo ">> built $IMAGE"

# Also apply an immutable version tag from git describe, e.g. ronin:0.1.0.
# NOTE: this tag is NOT client-scoped -- building a different client at the same
# version would move it. Set VERSION_TAG_SCOPE=client for ronin:<version>-<client>.
if [ -n "$VERSION" ]; then
  if [ "${VERSION_TAG_SCOPE:-}" = "client" ]; then
    VIMAGE="$IMAGE_REPO:$VERSION-$CLIENT"
  else
    VIMAGE="$IMAGE_REPO:$VERSION"
  fi
  docker tag "$IMAGE" "$VIMAGE"
  echo ">> also tagged $VIMAGE  (from git describe)"
else
  echo ">> (no git describe version available; skipped version tag)"
fi

docker image inspect "$IMAGE" --format '   labels: {{json .Config.Labels}}' 2>/dev/null || true
echo ">> next: scripts/deploy.sh $CLIENT   (and confirm live DB goose level == $MIGRATION_LEVEL first)"
