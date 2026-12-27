#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
VERSION="${1:?usage: prepare-monorepo-release.sh <version> <tag>}"
TAG="${2:?usage: prepare-monorepo-release.sh <version> <tag>}"
DIST_DIR="${RELEASE_DIST_DIR:-${ROOT_DIR}/release-dist}"

fail() { echo "prepare-monorepo-release: $*" >&2; exit 1; }

[[ "${TAG}" == "v${VERSION}" ]] || fail "tag '${TAG}' harus sama dengan 'v${VERSION}'"

rm -rf "${DIST_DIR}"
mkdir -p "${DIST_DIR}"

echo "== Validasi baseline & monotonisitas versionCode =="
bash "${ROOT_DIR}/scripts/release/check-release-baseline.sh" "${VERSION}"

VERSION_CODE="$(bash "${ROOT_DIR}/scripts/release/calculate-version-code.sh" "${VERSION}")"

echo "== Sinkronisasi versi monorepo =="
node "${ROOT_DIR}/scripts/release/bump-monorepo-versions.mjs" \
  "${VERSION}" "${VERSION_CODE}" "${TAG}" "${ROOT_DIR}"

echo "== Build & verifikasi Android APK =="
RELEASE_DIST_DIR="${DIST_DIR}" \
  bash "${ROOT_DIR}/scripts/release/build-android-release.sh" "${VERSION}"

echo "== Generate manifest & checksum =="
RELEASE_DIST_DIR="${DIST_DIR}" \
  bash "${ROOT_DIR}/scripts/release/generate-update-manifest.sh" "${VERSION}" "${TAG}"

echo "== Build & push mono Docker image =="
bash "${ROOT_DIR}/scripts/release/publish-docker-mono.sh" "${VERSION}" "${TAG}"

echo "Artefak rilis siap di ${DIST_DIR}:"
ls -lh "${DIST_DIR}"
