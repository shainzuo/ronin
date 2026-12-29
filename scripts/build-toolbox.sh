#!/usr/bin/env bash
# Build the Ronin terminal-sandbox image (core/docker/Dockerfile.toolbox).
# The image is what PentAGI launches for agent terminal tool calls; it is
# independent of the ronin:<client> backend image built by scripts/build.sh.
# Usage: scripts/build-toolbox.sh [tag]      (default tag: ronin-toolbox:latest)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
TAG="${1:-ronin-toolbox:latest}"
KALI_IMAGE="${KALI_IMAGE:-vxcontrol/kali-linux:latest}"
REPO_SHA="$(git rev-parse --short HEAD 2>/dev/null || echo nogit)"
BUILD_DATE="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo ">> building $TAG  (base $KALI_IMAGE)"
# BuildKit is required for the cache mounts in Dockerfile.toolbox (they keep
# the Go module/build cache across failed attempts). Docker Desktop defaults
# to BuildKit; force it for older CLI setups.
DOCKER_BUILDKIT=1 \
DOCKER_HOST="${DOCKER_HOST:-unix:///var/run/docker.sock}" \
docker build \
  -f "$ROOT/core/docker/Dockerfile.toolbox" \
  --build-arg KALI_IMAGE="$KALI_IMAGE" \
  --build-arg REPO_SHA="$REPO_SHA" \
  --build-arg BUILD_DATE="$BUILD_DATE" \
  -t "$TAG" \
  "$ROOT/core/docker"
echo ">> built $TAG"
docker image inspect "$TAG" --format '   size: {{.Size}}  labels: {{json .Config.Labels}}' 2>/dev/null || true
echo ">> next: set DOCKER_DEFAULT_IMAGE_FOR_PENTEST=$TAG and DOCKER_IMAGE_SELECTION_MODE=fixed in the pentagi env, then restart pentagi"
