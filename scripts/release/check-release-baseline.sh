#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
POLICY_FILE="${RELEASE_POLICY_FILE:-${ROOT_DIR}/release/android-update-policy.json}"
NEXT_VERSION="${1:?usage: check-release-baseline.sh <next-version>}"

command -v jq >/dev/null 2>&1 || { echo "check-release-baseline: jq wajib tersedia" >&2; exit 1; }
[[ -f "${POLICY_FILE}" ]] || { echo "check-release-baseline: policy tidak ditemukan: ${POLICY_FILE}" >&2; exit 1; }

PRIMARY_PREFIX="$(jq -r '.tag_prefix // "v"' "${POLICY_FILE}")"
BASELINE_TAG="$(jq -r '.baseline.tag // empty' "${POLICY_FILE}")"
BASELINE_VERSION="$(jq -r '.baseline.version // empty' "${POLICY_FILE}")"
BASELINE_COMMIT="$(jq -r '.baseline.commit // empty' "${POLICY_FILE}")"
MIN_EXCLUSIVE="$(jq -r '.baseline.minimum_next_version_code_exclusive // empty' "${POLICY_FILE}")"

[[ -n "${PRIMARY_PREFIX}" ]] || { echo "check-release-baseline: tag_prefix policy kosong" >&2; exit 1; }
[[ -n "${BASELINE_TAG}" ]] || { echo "check-release-baseline: baseline.tag policy kosong" >&2; exit 1; }
[[ "${BASELINE_TAG}" == "${PRIMARY_PREFIX}${BASELINE_VERSION}" ]] || {
  echo "check-release-baseline: baseline.tag '${BASELINE_TAG}' tidak cocok dengan ${PRIMARY_PREFIX}${BASELINE_VERSION}" >&2
  exit 1
}
[[ "${MIN_EXCLUSIVE}" =~ ^[0-9]+$ ]] || {
  echo "check-release-baseline: minimum_next_version_code_exclusive tidak valid: '${MIN_EXCLUSIVE}'" >&2
  exit 1
}

cd "${ROOT_DIR}"

if ! git rev-parse -q --verify "refs/tags/${BASELINE_TAG}" >/dev/null; then
  echo "check-release-baseline: tag baseline '${BASELINE_TAG}' belum ada." >&2
  echo "Buat baseline hanya pada commit produksi yang sudah diverifikasi:" >&2
  echo "  git tag -a ${BASELINE_TAG} ${BASELINE_COMMIT} -m 'Baseline monorepo release ${BASELINE_TAG}'" >&2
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

mapfile -t TAG_PREFIXES < <(jq -r '([.tag_prefix // "v"] + (.legacy_tag_prefixes // []))[]' "${POLICY_FILE}")

for prefix in "${TAG_PREFIXES[@]}"; do
  [[ -n "${prefix}" ]] || continue
  PREV_CODE=0
  while IFS= read -r tag; do
    [[ -z "${tag}" ]] && continue
    version="${tag#"${prefix}"}"
    if [[ ! "${version}" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
      echo "check-release-baseline: tag '${tag}' tidak valid untuk prefix '${prefix}'" >&2
      exit 1
    fi
    code="$(bash "${ROOT_DIR}/scripts/release/calculate-version-code.sh" "${version}")"
    if (( code <= PREV_CODE )); then
      echo "check-release-baseline: versionCode tidak monoton pada prefix '${prefix}': ${tag} (${code}) <= ${PREV_CODE}" >&2
      exit 1
    fi
    PREV_CODE="${code}"
    if (( code > MAX_CODE )); then MAX_CODE="${code}"; fi
  done < <(git tag -l "${prefix}*" --sort=v:refname)
done

if (( NEXT_CODE <= MAX_CODE )); then
  echo "check-release-baseline: versionCode ${NEXT_CODE} untuk ${NEXT_VERSION} harus lebih besar dari seluruh tag rilis (${MAX_CODE})" >&2
  exit 1
fi
if (( NEXT_CODE <= MIN_EXCLUSIVE )); then
  echo "check-release-baseline: versionCode ${NEXT_CODE} harus lebih besar dari baseline produksi ${MIN_EXCLUSIVE}" >&2
  exit 1
fi

echo "Baseline OK: ${BASELINE_TAG} -> ${NEXT_VERSION} (versionCode ${NEXT_CODE}, baseline min ${MIN_EXCLUSIVE})"
