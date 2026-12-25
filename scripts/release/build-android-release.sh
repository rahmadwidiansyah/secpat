#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
VERSION="${1:?usage: build-android-release.sh <version>}"
POLICY_FILE="${RELEASE_POLICY_FILE:-${ROOT_DIR}/release/android-update-policy.json}"
DIST_DIR="${RELEASE_DIST_DIR:-${ROOT_DIR}/release-dist}"

fail() { echo "build-android-release: $*" >&2; exit 1; }

VERSION_CODE="$(bash "${ROOT_DIR}/scripts/release/calculate-version-code.sh" "${VERSION}")"
APK_ASSET="$(jq -r '.apk_asset' "${POLICY_FILE}")"
POLICY_SIGNER="$(jq -r '.signer_cert_sha256 // empty' "${POLICY_FILE}" | tr 'A-F' 'a-f' | tr -d '[:space:]:')"
ENV_SIGNER="${ANDROID_SIGNING_CERT_SHA256:-}"
ENV_SIGNER="$(printf '%s' "${ENV_SIGNER}" | tr 'A-F' 'a-f' | tr -d '[:space:]:')"

EXPECTED_SIGNER="${POLICY_SIGNER}"
if [[ -n "${ENV_SIGNER}" ]]; then
  if [[ -n "${POLICY_SIGNER}" && "${ENV_SIGNER}" != "${POLICY_SIGNER}" ]]; then
    fail "ANDROID_SIGNING_CERT_SHA256 tidak cocok dengan policy produksi"
  fi
  EXPECTED_SIGNER="${ENV_SIGNER}"
fi
[[ -n "${EXPECTED_SIGNER}" ]] || fail "fingerprint sertifikat produksi belum dikonfigurasi"

STORE_PASSWORD="${ANDROID_STORE_PASSWORD:-${ANDROID_KEYSTORE_PASSWORD:-}}"
KEY_ALIAS="${ANDROID_KEY_ALIAS:-}"
KEY_PASSWORD="${ANDROID_KEY_PASSWORD:-}"
KEYSTORE_BASE64="${ANDROID_KEYSTORE_BASE64:-}"
[[ -n "${KEYSTORE_BASE64}" ]] || fail "ANDROID_KEYSTORE_BASE64 belum diset"
[[ -n "${STORE_PASSWORD}" ]] || fail "ANDROID_STORE_PASSWORD / ANDROID_KEYSTORE_PASSWORD belum diset"
[[ -n "${KEY_ALIAS}" ]] || fail "ANDROID_KEY_ALIAS belum diset"
[[ -n "${KEY_PASSWORD}" ]] || fail "ANDROID_KEY_PASSWORD belum diset"

bash "${ROOT_DIR}/scripts/release/check-release-baseline.sh" "${VERSION}"

ANDROID_DIR="${ROOT_DIR}/apps/mobile/android"
KEYSTORE_PATH="${ANDROID_DIR}/app/release-keystore.jks"
KEY_PROPERTIES="${ANDROID_DIR}/key.properties"

cleanup() {
  rm -f "${KEYSTORE_PATH}" "${KEY_PROPERTIES}"
}
trap cleanup EXIT

umask 077
mkdir -p "${ANDROID_DIR}/app"
printf '%s' "${KEYSTORE_BASE64}" | tr -d '\r\n' | base64 --decode > "${KEYSTORE_PATH}"
[[ -s "${KEYSTORE_PATH}" ]] || fail "hasil decode keystore kosong"
chmod 600 "${KEYSTORE_PATH}"
cat > "${KEY_PROPERTIES}" <<EOF
storePassword=${STORE_PASSWORD}
keyPassword=${KEY_PASSWORD}
keyAlias=${KEY_ALIAS}
storeFile=app/release-keystore.jks
EOF
chmod 600 "${KEY_PROPERTIES}"

API_URL="${SECPAT_API_BASE_URL:-https://patroli.widify.web.id}"
API_URL="${API_URL%/}"

DEFINES=(
  "--dart-define=SECPAT_API_BASE_URL=${API_URL}"
  "--dart-define=SECPAT_ANDROID_SIGNER_SHA256=${EXPECTED_SIGNER}"
)

FCM_API_KEY="${SECPAT_FCM_API_KEY:-}"
FCM_APP_ID="${SECPAT_FCM_APP_ID:-}"
FCM_SENDER_ID="${SECPAT_FCM_SENDER_ID:-}"
FCM_PROJECT_ID="${SECPAT_FCM_PROJECT_ID:-}"
FCM_STORAGE_BUCKET="${SECPAT_FCM_STORAGE_BUCKET:-}"

# CI menyuplai kredensial lewat secret GOOGLE_SERVICES_JSON. Untuk build lokal,
# izinkan membaca google-services.json yang tidak di-commit bila secret tidak
# diset.
if [[ -z "${GOOGLE_SERVICES_JSON:-}" && -f "${ANDROID_DIR}/app/google-services.json" ]]; then
  GOOGLE_SERVICES_JSON="$(cat "${ANDROID_DIR}/app/google-services.json")"
fi

if [[ -n "${GOOGLE_SERVICES_JSON:-}" ]]; then
  GS_FILE="$(mktemp)"
  trap 'rm -f "${GS_FILE}"; cleanup' EXIT
  if [[ "${GOOGLE_SERVICES_JSON}" =~ ^[[:space:]]*\{ ]]; then
    printf '%s' "${GOOGLE_SERVICES_JSON}" > "${GS_FILE}"
  else
    printf '%s' "${GOOGLE_SERVICES_JSON}" | tr -d '\r\n' | base64 --decode > "${GS_FILE}"
  fi
  if ! jq -e '.client | length > 0' "${GS_FILE}" >/dev/null 2>&1; then
    fail "GOOGLE_SERVICES_JSON tidak berisi client Firebase yang valid"
  fi
  GS_FCM_API_KEY="$(jq -r '([.client[] | select(.client_info.android_client_info.package_name == "com.tvri.security")][0] // .client[0]) | .api_key[0].current_key // empty' "${GS_FILE}")"
  GS_FCM_APP_ID="$(jq -r '([.client[] | select(.client_info.android_client_info.package_name == "com.tvri.security")][0] // .client[0]) | .client_info.mobilesdk_app_id // empty' "${GS_FILE}")"
  GS_FCM_SENDER_ID="$(jq -r '.project_info.project_number // empty' "${GS_FILE}")"
  GS_FCM_PROJECT_ID="$(jq -r '.project_info.project_id // empty' "${GS_FILE}")"
  GS_FCM_STORAGE_BUCKET="$(jq -r '.project_info.storage_bucket // empty' "${GS_FILE}")"
  rm -f "${GS_FILE}"
  FCM_API_KEY="${FCM_API_KEY:-${GS_FCM_API_KEY}}"
  FCM_APP_ID="${FCM_APP_ID:-${GS_FCM_APP_ID}}"
  FCM_SENDER_ID="${FCM_SENDER_ID:-${GS_FCM_SENDER_ID}}"
  FCM_PROJECT_ID="${FCM_PROJECT_ID:-${GS_FCM_PROJECT_ID}}"
  FCM_STORAGE_BUCKET="${FCM_STORAGE_BUCKET:-${GS_FCM_STORAGE_BUCKET}}"
fi

[[ -n "${FCM_API_KEY}" ]] && DEFINES+=("--dart-define=SECPAT_FCM_API_KEY=${FCM_API_KEY}")
[[ -n "${FCM_APP_ID}" ]] && DEFINES+=("--dart-define=SECPAT_FCM_APP_ID=${FCM_APP_ID}")
[[ -n "${FCM_SENDER_ID}" ]] && DEFINES+=("--dart-define=SECPAT_FCM_SENDER_ID=${FCM_SENDER_ID}")
[[ -n "${FCM_PROJECT_ID}" ]] && DEFINES+=("--dart-define=SECPAT_FCM_PROJECT_ID=${FCM_PROJECT_ID}")
[[ -n "${FCM_STORAGE_BUCKET}" ]] && DEFINES+=("--dart-define=SECPAT_FCM_STORAGE_BUCKET=${FCM_STORAGE_BUCKET}")
[[ -n "${API_CERT_SHA256:-}" ]] && DEFINES+=("--dart-define=API_CERT_SHA256=${API_CERT_SHA256}")
[[ -n "${SECPAT_EMERGENCY_NUMBER:-}" ]] && DEFINES+=("--dart-define=SECPAT_EMERGENCY_NUMBER=${SECPAT_EMERGENCY_NUMBER}")

echo "Building TVRI Security ${VERSION} (versionCode ${VERSION_CODE})"
(
  cd "${ROOT_DIR}/apps/mobile"
  flutter pub get
  flutter build apk --release \
    --build-name="${VERSION}" \
    --build-number="${VERSION_CODE}" \
    "${DEFINES[@]}"
)

BUILT_APK="${ROOT_DIR}/apps/mobile/build/app/outputs/flutter-apk/app-release.apk"
[[ -s "${BUILT_APK}" ]] || fail "APK release tidak dihasilkan"

mkdir -p "${DIST_DIR}"
TARGET_APK="${DIST_DIR}/${APK_ASSET}"
cp "${BUILT_APK}" "${TARGET_APK}"

ANDROID_SIGNING_CERT_SHA256="${EXPECTED_SIGNER}" \
  bash "${ROOT_DIR}/scripts/release/verify-android-apk.sh" "${TARGET_APK}" "${VERSION}" "${VERSION_CODE}"

echo "Release APK siap: ${TARGET_APK}"
