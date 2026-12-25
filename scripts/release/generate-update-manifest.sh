#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
VERSION="${1:?usage: generate-update-manifest.sh <version> <tag>}"
TAG="${2:?usage: generate-update-manifest.sh <version> <tag>}"
POLICY_FILE="${RELEASE_POLICY_FILE:-${ROOT_DIR}/release/android-update-policy.json}"
DIST_DIR="${RELEASE_DIST_DIR:-${ROOT_DIR}/release-dist}"
REPOSITORY="${GITHUB_REPOSITORY:-rahmadwidiansyah/secpat}"

command -v jq >/dev/null 2>&1 || { echo "generate-update-manifest: jq wajib tersedia" >&2; exit 1; }

APP_ID="$(jq -r '.app_id' "${POLICY_FILE}")"
PLATFORM="$(jq -r '.platform' "${POLICY_FILE}")"
CHANNEL="$(jq -r '.channel' "${POLICY_FILE}")"
APK_ASSET="$(jq -r '.apk_asset' "${POLICY_FILE}")"
MANIFEST_ASSET="$(jq -r '.manifest_asset' "${POLICY_FILE}")"
CHECKSUMS_ASSET="$(jq -r '.checksums_asset' "${POLICY_FILE}")"
MIN_SUPPORTED="$(jq -r '.minimum_supported_version_code' "${POLICY_FILE}")"
MANDATORY="$(jq -r '.mandatory_update' "${POLICY_FILE}")"
SIGNER="$(jq -r '.signer_cert_sha256 // empty' "${POLICY_FILE}" | tr 'A-F' 'a-f')"
TAG_PREFIX="$(jq -r '.tag_prefix' "${POLICY_FILE}")"

[[ "${TAG}" == "${TAG_PREFIX}${VERSION}" ]] || { echo "generate-update-manifest: tag '${TAG}' tidak cocok dengan versi '${VERSION}'" >&2; exit 1; }
[[ -n "${SIGNER}" && "${SIGNER}" =~ ^[0-9a-f]{64}$ ]] || { echo "generate-update-manifest: signer_cert_sha256 policy tidak valid" >&2; exit 1; }
[[ "${REPOSITORY}" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || { echo "generate-update-manifest: GITHUB_REPOSITORY tidak valid: ${REPOSITORY}" >&2; exit 1; }

APK_PATH="${DIST_DIR}/${APK_ASSET}"
[[ -s "${APK_PATH}" ]] || { echo "generate-update-manifest: APK tidak ditemukan: ${APK_PATH}" >&2; exit 1; }

VERSION_CODE="$(bash "${ROOT_DIR}/scripts/release/calculate-version-code.sh" "${VERSION}")"
SHA256="$(sha256sum "${APK_PATH}" | awk '{print $1}')"
FILE_SIZE="$(stat -c%s "${APK_PATH}")"
DOWNLOAD_URL="https://github.com/${REPOSITORY}/releases/download/${TAG}/${APK_ASSET}"

MANIFEST_PATH="${DIST_DIR}/${MANIFEST_ASSET}"
jq -n \
  --arg app_id "${APP_ID}" \
  --arg platform "${PLATFORM}" \
  --arg channel "${CHANNEL}" \
  --arg version "${VERSION}" \
  --argjson version_code "${VERSION_CODE}" \
  --argjson minimum_supported_version_code "${MIN_SUPPORTED}" \
  --argjson mandatory_update "$([[ "${MANDATORY}" == "true" ]] && echo true || echo false)" \
  --arg apk_asset "${APK_ASSET}" \
  --arg download_url "${DOWNLOAD_URL}" \
  --arg sha256 "${SHA256}" \
  --argjson file_size "${FILE_SIZE}" \
  --arg signer_cert_sha256 "${SIGNER}" \
  '{
    schema_version: 1,
    app_id: $app_id,
    platform: $platform,
    channel: $channel,
    version: $version,
    version_code: $version_code,
    minimum_supported_version_code: $minimum_supported_version_code,
    mandatory_update: $mandatory_update,
    apk_asset: $apk_asset,
    download_url: $download_url,
    sha256: $sha256,
    file_size: $file_size,
    signer_cert_sha256: $signer_cert_sha256
  }' > "${MANIFEST_PATH}"

( cd "${DIST_DIR}" && sha256sum "${APK_ASSET}" "${MANIFEST_ASSET}" > "${CHECKSUMS_ASSET}" )

echo "Manifest OK: ${MANIFEST_PATH}"
