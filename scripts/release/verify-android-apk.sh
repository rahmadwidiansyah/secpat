#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
APK_PATH="${1:?usage: verify-android-apk.sh <apk> <expected-version> <expected-version-code>}"
EXPECTED_VERSION="${2:?expected version required}"
EXPECTED_CODE="${3:?expected versionCode required}"
POLICY_FILE="${RELEASE_POLICY_FILE:-${ROOT_DIR}/release/android-update-policy.json}"

fail() { echo "verify-android-apk: $*" >&2; exit 1; }
command -v jq >/dev/null 2>&1 || fail "jq wajib tersedia"
[[ -s "${APK_PATH}" ]] || fail "APK tidak ada atau kosong: ${APK_PATH}"

EXPECTED_APP_ID="$(jq -r '.app_id' "${POLICY_FILE}")"
APK_ASSET="$(jq -r '.apk_asset' "${POLICY_FILE}")"
POLICY_SIGNER="$(jq -r '.signer_cert_sha256 // empty' "${POLICY_FILE}" | tr 'A-F' 'a-f' | tr -d '[:space:]:')"
ENV_SIGNER="${ANDROID_SIGNING_CERT_SHA256:-}"
ENV_SIGNER="$(printf '%s' "${ENV_SIGNER}" | tr 'A-F' 'a-f' | tr -d '[:space:]:')"

EXPECTED_SIGNER="${POLICY_SIGNER}"
if [[ -n "${ENV_SIGNER}" ]]; then
  if [[ -n "${POLICY_SIGNER}" && "${ENV_SIGNER}" != "${POLICY_SIGNER}" ]]; then
    fail "ANDROID_SIGNING_CERT_SHA256 (${ENV_SIGNER}) berbeda dari policy (${POLICY_SIGNER})"
  fi
  EXPECTED_SIGNER="${ENV_SIGNER}"
fi
[[ -n "${EXPECTED_SIGNER}" ]] || fail "fingerprint sertifikat produksi belum dikonfigurasi"
[[ "${EXPECTED_SIGNER}" =~ ^[0-9a-f]{64}$ ]] || fail "fingerprint sertifikat harus 64 hex"

CALCULATED_CODE="$(bash "${ROOT_DIR}/scripts/release/calculate-version-code.sh" "${EXPECTED_VERSION}")"
[[ "${CALCULATED_CODE}" == "${EXPECTED_CODE}" ]] || fail "versionCode argumen ${EXPECTED_CODE} != hasil kalkulasi ${CALCULATED_CODE}"

SDK_DIR=""
for candidate in "${ANDROID_SDK_ROOT:-}" "${ANDROID_HOME:-}" "${HOME}/Android/Sdk" "/usr/local/lib/android/sdk"; do
  if [[ -n "${candidate}" && -d "${candidate}/build-tools" ]]; then SDK_DIR="${candidate}"; break; fi
done
[[ -n "${SDK_DIR}" ]] || fail "Android SDK build-tools tidak ditemukan"

BUILD_TOOLS="$(find "${SDK_DIR}/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -n 1)"
[[ -n "${BUILD_TOOLS}" ]] || fail "build-tools kosong"
APKSIGNER="${BUILD_TOOLS}/apksigner"
AAPT2="${BUILD_TOOLS}/aapt2"
[[ -x "${APKSIGNER}" ]] || fail "apksigner tidak ditemukan di ${BUILD_TOOLS}"
[[ -x "${AAPT2}" ]] || fail "aapt2 tidak ditemukan di ${BUILD_TOOLS}"

BADGING="$("${AAPT2}" dump badging "${APK_PATH}" 2>/dev/null)" || fail "gagal membaca badging APK"
PACKAGE_LINE="$(printf '%s\n' "${BADGING}" | grep -m1 '^package: ')"
APP_ID="$(printf '%s\n' "${PACKAGE_LINE}" | sed -n "s/^package: name='\([^']*\)'.*/\1/p")"
VERSION_CODE="$(printf '%s\n' "${PACKAGE_LINE}" | sed -n "s/^package: name='[^']*' versionCode='\([^']*\)'.*/\1/p")"
VERSION_NAME="$(printf '%s\n' "${PACKAGE_LINE}" | sed -n "s/^package: name='[^']*' versionCode='[^']*' versionName='\([^']*\)'.*/\1/p")"
[[ -n "${APP_ID}" && -n "${VERSION_CODE}" && -n "${VERSION_NAME}" ]] || fail "gagal mem-parsing package/version dari badging APK"

[[ "${APP_ID}" == "${EXPECTED_APP_ID}" ]] || fail "applicationId '${APP_ID}' != '${EXPECTED_APP_ID}'"
[[ "${VERSION_NAME}" == "${EXPECTED_VERSION}" ]] || fail "versionName '${VERSION_NAME}' != '${EXPECTED_VERSION}'"
[[ "${VERSION_CODE}" == "${EXPECTED_CODE}" ]] || fail "versionCode '${VERSION_CODE}' != '${EXPECTED_CODE}'"

if printf '%s\n' "${BADGING}" | grep -q "^application-label:'TVRI Security'"; then
  :
else
  fail "application label bukan 'TVRI Security'"
fi

# Universal APK harus memuat native library utama (bukan split per ABI).
if command -v unzip >/dev/null 2>&1; then
  LISTING="$(unzip -Z1 "${APK_PATH}")"
  printf '%s\n' "${LISTING}" | grep -q '^lib/arm64-v8a/libflutter\.so$' || fail "native lib arm64-v8a tidak ada (bukan universal APK?)"
  printf '%s\n' "${LISTING}" | grep -q '^lib/armeabi-v7a/libflutter\.so$' || fail "native lib armeabi-v7a tidak ada (bukan universal APK?)"
fi

SIGN_OUT="$("${APKSIGNER}" verify --verbose --print-certs "${APK_PATH}" 2>&1)" || fail "apksigner verify gagal: ${SIGN_OUT}"
printf '%s\n' "${SIGN_OUT}" | grep -qx 'Verifies' || fail "APK tidak terverifikasi"
printf '%s\n' "${SIGN_OUT}" | grep -q '^Number of signers: 1$' || fail "APK harus ditandatangani tepat satu signer"
printf '%s\n' "${SIGN_OUT}" | grep -q '^Verified using v2 scheme (APK Signature Scheme v2): true$' || fail "APK tidak memakai skema signature v2"
# Format apksigner berbeda antar build-tools: `Signer #1 certificate ...`
# (lama) vs `V2 Signer: certificate ...` (baru). Ambil digest sertifikat
# pertama dari format mana pun; jumlah signer sudah dipastikan 1 di atas.
FINGERPRINT="$(printf '%s\n' "${SIGN_OUT}" \
  | sed -e 's/\x1b\[[0-9;]*m//g' -e 's/\r$//' \
  | awk '/certificate SHA-256 digest:/ { print $NF; exit }' \
  | tr 'A-F' 'a-f' | tr -d '[:space:]')"
if [[ -z "${FINGERPRINT}" ]]; then
  echo "--- apksigner verify output ---" >&2
  printf '%s\n' "${SIGN_OUT}" >&2
  echo "--- end apksigner output ---" >&2
  fail "fingerprint signer tidak terbaca"
fi
[[ "${FINGERPRINT}" == "${EXPECTED_SIGNER}" ]] || fail "fingerprint signer ${FINGERPRINT} != produksi ${EXPECTED_SIGNER}"

if [[ "$(basename "${APK_PATH}")" != "${APK_ASSET}" ]]; then
  fail "nama asset APK harus '${APK_ASSET}'"
fi

echo "APK OK: app=${APP_ID} version=${VERSION_NAME} versionCode=${VERSION_CODE} signer=${FINGERPRINT}"
