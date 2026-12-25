#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
POLICY_FILE="${RELEASE_POLICY_FILE:-${ROOT_DIR}/release/android-update-policy.json}"
NEXT_VERSION="${1:?usage: check-release-baseline.sh <next-version>}"

command -v jq >/dev/null 2>&1 || { echo "check-release-baseline: jq wajib tersedia" >&2; exit 1; }

BASELINE_TAG="$(jq -r '.baseline.tag' "${POLICY_FILE}")"
BASELINE_COMMIT="$(jq -r '.baseline.commit' "${POLICY_FILE}")"
MIN_EXCLUSIVE="$(jq -r '.baseline.minimum_next_version_code_exclusive' "${POLICY_FILE}")"

cd "${ROOT_DIR}"

if ! git rev-parse -q --verify "refs/tags/${BASELINE_TAG}" >/dev/null; then
  echo "check-release-baseline: tag baseline '${BASELINE_TAG}' belum ada." >&2
  echo "Buat baseline hanya pada commit produksi yang sudah diverifikasi:" >&2
  echo "  git tag -a ${BASELINE_TAG} ${BASELINE_COMMIT} -m 'Baseline mobile release ${BASELINE_TAG}'" >&2
  echo "  git push origin ${BASELINE_TAG}" >&2
  echo "Lihat docs/release/android-release-process.md." >&2
  exit 1
fi

BASELINE_AT="$(git rev-list -n1 "refs/tags/${BASELINE_TAG}")"
if [[ -n "${BASELINE_COMMIT}" && "${BASELINE_AT}" != "${BASELINE_COMMIT}" ]]; then
  echo "check-release-baseline: '${BASELINE_TAG}' menunjuk ${BASELINE_AT}, bukan commit baseline ${BASELINE_COMMIT}" >&2
  exit 1
fi

NEXT_CODE="$(bash "${ROOT_DIR}/scripts/release/calculate-version-code.sh" "${NEXT_VERSION}")"
MAX_CODE=0
PREV_CODE=0
while IFS= read -r tag; do
  [[ -z "${tag}" ]] && continue
  if [[ ! "${tag}" =~ ^mobile-v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
    echo "check-release-baseline: tag mobile tidak valid: ${tag}" >&2
    exit 1
  fi
  version="${tag#mobile-v}"
  code="$(bash "${ROOT_DIR}/scripts/release/calculate-version-code.sh" "${version}")"
  if (( code <= PREV_CODE )); then
    echo "check-release-baseline: versionCode tidak monoton: ${tag} (${code}) <= ${PREV_CODE}" >&2
    exit 1
  fi
  PREV_CODE="${code}"
  if (( code > MAX_CODE )); then MAX_CODE="${code}"; fi
done < <(git tag -l 'mobile-v*' --sort=v:refname)

if (( NEXT_CODE <= MAX_CODE )); then
  echo "check-release-baseline: versionCode ${NEXT_CODE} untuk ${NEXT_VERSION} harus lebih besar dari tag mobile terakhir (${MAX_CODE})" >&2
  exit 1
fi
if (( NEXT_CODE <= MIN_EXCLUSIVE )); then
  echo "check-release-baseline: versionCode ${NEXT_CODE} harus lebih besar dari baseline produksi ${MIN_EXCLUSIVE}" >&2
  exit 1
fi

echo "Baseline OK: ${BASELINE_TAG} -> ${NEXT_VERSION} (versionCode ${NEXT_CODE}, baseline min ${MIN_EXCLUSIVE})"
