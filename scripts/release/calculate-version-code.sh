#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-}"
if [[ ! "${VERSION}" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
  echo "calculate-version-code: versi SemVer tidak valid: '${VERSION}'" >&2
  exit 1
fi

IFS='.' read -r major minor patch <<< "${VERSION}"

if (( minor > 999 || patch > 999 )); then
  echo "calculate-version-code: minor dan patch harus 0..999 (didapat ${VERSION})" >&2
  exit 1
fi

code=$(( major * 1000000 + minor * 1000 + patch ))

if (( code <= 0 || code > 2100000000 )); then
  echo "calculate-version-code: versionCode di luar batas Android: ${code}" >&2
  exit 1
fi

echo "${code}"
