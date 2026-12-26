#!/usr/bin/env bash
# Scaffold a new client from the template. Usage: scripts/new-client.sh <name>
set -euo pipefail
NAME="${1:?usage: new-client.sh <name>}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
[ -e "clients/$NAME" ] && { echo "clients/$NAME already exists"; exit 1; }
cp -R clients/_template "clients/$NAME"
echo ">> created clients/$NAME"
echo "   1. edit clients/$NAME/client.env   (image tag, branding, feature flags -- NO secrets)"
echo "   2. add any client-only patches to clients/$NAME/patches/"
echo "   3. scripts/build.sh $NAME  &&  scripts/deploy.sh $NAME"
