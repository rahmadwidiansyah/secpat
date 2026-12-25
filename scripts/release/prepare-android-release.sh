#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
VERSION="${1:?usage: prepare-android-release.sh <version> <tag>}"
TAG="${2:?usage: prepare-android-release.sh <version> <tag>}"
DIST_DIR="${RELEASE_DIST_DIR:-${ROOT_DIR}/release-dist}"

rm -rf "${DIST_DIR}"
mkdir -p "${DIST_DIR}"

RELEASE_DIST_DIR="${DIST_DIR}" bash "${ROOT_DIR}/scripts/release/build-android-release.sh" "${VERSION}"
RELEASE_DIST_DIR="${DIST_DIR}" bash "${ROOT_DIR}/scripts/release/generate-update-manifest.sh" "${VERSION}" "${TAG}"

echo "Artefak release siap di ${DIST_DIR}:"
ls -lh "${DIST_DIR}"
