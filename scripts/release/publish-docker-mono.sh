#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
VERSION="${1:?usage: publish-docker-mono.sh <version> <tag>}"
TAG="${2:?usage: publish-docker-mono.sh <version> <tag>}"

fail() { echo "publish-docker-mono: $*" >&2; exit 1; }

[[ "${TAG}" == "v${VERSION}" ]] || fail "tag '${TAG}' harus sama dengan 'v${VERSION}'"
bash "${ROOT_DIR}/scripts/release/calculate-version-code.sh" "${VERSION}" >/dev/null \
  || fail "versi SemVer tidak valid: '${VERSION}'"

command -v docker >/dev/null 2>&1 || fail "docker CLI tidak ditemukan"
docker buildx version >/dev/null 2>&1 || fail "docker buildx tidak tersedia"

IFS='.' read -r MAJOR MINOR _ <<< "${VERSION}"

REPO_SLUG="${GITHUB_REPOSITORY:-rahmadwidiansyah/secpat}"
REPO_RAW="${SECPAT_IMAGE_REPO:-ghcr.io/${REPO_SLUG}}"
IMAGE_REPO="$(printf '%s' "${REPO_RAW}" | tr '[:upper:]' '[:lower:]')"

PUSH_RAW="${SECPAT_PUSH_DOCKER:-true}"
case "${PUSH_RAW}" in
  1|true|TRUE|yes) PUSH_IMAGE=true ;;
  0|false|FALSE|no) PUSH_IMAGE=false ;;
  *) fail "SECPAT_PUSH_DOCKER harus true/false (didapat '${PUSH_RAW}')" ;;
esac

VITE_API_BASE_URL="${SECPAT_VITE_API_BASE_URL:-/api/v1}"
REVISION="${GITHUB_SHA:-unknown}"
SOURCE_URL="https://github.com/${REPO_SLUG}"

TAGS=(
  "${IMAGE_REPO}:${TAG}"
  "${IMAGE_REPO}:${VERSION}"
  "${IMAGE_REPO}:${MAJOR}.${MINOR}"
  "${IMAGE_REPO}:latest"
)

ARGS=(
  buildx build
  --platform linux/amd64
  --file infra/deployment/mono/Dockerfile
  --build-arg "VITE_API_BASE_URL=${VITE_API_BASE_URL}"
  --cache-from type=gha
  --cache-to type=gha,mode=max
  --label "org.opencontainers.image.source=${SOURCE_URL}"
  --label "org.opencontainers.image.version=${VERSION}"
  --label "org.opencontainers.image.revision=${REVISION}"
)

if [[ "${PUSH_IMAGE}" == "true" ]]; then
  ARGS+=(--push)
else
  ARGS+=(--load)
fi

for image_tag in "${TAGS[@]}"; do
  ARGS+=(--tag "${image_tag}")
done

ARGS+=(.)

echo "Mono Docker build (${PUSH_IMAGE}): ${TAGS[*]}"
(
  cd "${ROOT_DIR}"
  docker "${ARGS[@]}"
)
echo "Mono Docker image siap: ${TAGS[*]}"
