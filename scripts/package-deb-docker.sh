#!/usr/bin/env bash
# Build the Debian package in a clean Debian container and copy it to dist/.
#
#   scripts/package-deb-docker.sh
# This avoids a NixOS-built binary that links to /nix/store.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if ! command -v docker >/dev/null 2>&1; then
    echo "docker is required; see docs/RELEASE.md for the manual build" >&2
    exit 1
fi

docker build -f packaging/Dockerfile.release -t viberadio-release .
mkdir -p dist
docker run --rm --user "$(id -u):$(id -g)" \
    -v "$ROOT/dist:/out" viberadio-release \
    sh -c 'cp -a /src/dist/*.deb /out/'
echo "package copied to dist/"
