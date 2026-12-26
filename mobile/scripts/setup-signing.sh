#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MOBILE_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
REPO_ROOT="$(cd "${MOBILE_DIR}/.." && pwd)"
KEY_PROPS_FILE="${MOBILE_DIR}/android/key.properties"

DEFAULT_KEYSTORE_DIR="${HOME}/moodtone-signing"
DEFAULT_KEYSTORE_PATH="${DEFAULT_KEYSTORE_DIR}/moodtone-upload.jks"
DEFAULT_ALIAS="upload"

echo "=== Moodtone Android Release Signing Setup ==="
echo "This script creates a local PKCS12 upload keystore OUTSIDE this repository"
echo "and writes mobile/android/key.properties (gitignored)."
echo

if ! command -v keytool >/dev/null 2>&1; then
  echo "Error: 'keytool' not found on PATH. Install OpenJDK 17+ and try again." >&2
  exit 1
fi

read -r -p "Keystore output path [${DEFAULT_KEYSTORE_PATH}]: " KEYSTORE_PATH
KEYSTORE_PATH="${KEYSTORE_PATH:-${DEFAULT_KEYSTORE_PATH}}"
KEYSTORE_PATH="${KEYSTORE_PATH/#\~/${HOME}}"

KEYSTORE_DIR="$(dirname "${KEYSTORE_PATH}")"
mkdir -p "${KEYSTORE_DIR}"
ABS_KEYSTORE_PATH="$(cd "${KEYSTORE_DIR}" && pwd)/$(basename "${KEYSTORE_PATH}")"
ABS_REPO_ROOT="$(cd "${REPO_ROOT}" && pwd)"

case "${ABS_KEYSTORE_PATH}" in
  "${ABS_REPO_ROOT}"|"${ABS_REPO_ROOT}/"*)
    echo "Error: Refusing to store keystore inside the Git repository (${ABS_REPO_ROOT})." >&2
    echo "Choose a directory outside the repo, e.g. ${DEFAULT_KEYSTORE_PATH}." >&2
    exit 1
    ;;
esac

if [[ -e "${ABS_KEYSTORE_PATH}" ]]; then
  read -r -p "Keystore already exists at ${ABS_KEYSTORE_PATH}. Overwrite? [y/N]: " OVERWRITE
  if [[ ! "${OVERWRITE}" =~ ^[Yy]$ ]]; then
    echo "Aborted without modifying existing keystore."
    exit 0
  fi
  rm -f "${ABS_KEYSTORE_PATH}"
fi

read -r -p "Key alias [${DEFAULT_ALIAS}]: " KEY_ALIAS
KEY_ALIAS="${KEY_ALIAS:-${DEFAULT_ALIAS}}"

read -r -s -p "Store password (min 6 chars): " STORE_PASSWORD
echo
if [[ ${#STORE_PASSWORD} -lt 6 ]]; then
  echo "Error: Store password must be at least 6 characters." >&2
  exit 1
fi

read -r -s -p "Confirm store password: " STORE_PASSWORD_CONFIRM
echo
if [[ "${STORE_PASSWORD}" != "${STORE_PASSWORD_CONFIRM}" ]]; then
  echo "Error: Passwords do not match." >&2
  exit 1
fi

read -r -s -p "Key password (leave blank to reuse store password): " KEY_PASSWORD
echo
KEY_PASSWORD="${KEY_PASSWORD:-${STORE_PASSWORD}}"

read -r -p "Distinguished Name [CN=Moodtone, O=BRUSAN, C=AR]: " DNAME
DNAME="${DNAME:-CN=Moodtone, O=BRUSAN, C=AR}"

keytool -genkeypair \
  -v \
  -keystore "${ABS_KEYSTORE_PATH}" \
  -storetype PKCS12 \
  -alias "${KEY_ALIAS}" \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -storepass "${STORE_PASSWORD}" \
  -keypass "${KEY_PASSWORD}" \
  -dname "${DNAME}"

chmod 600 "${ABS_KEYSTORE_PATH}"

cat > "${KEY_PROPS_FILE}" <<EOF
storePassword=${STORE_PASSWORD}
keyPassword=${KEY_PASSWORD}
keyAlias=${KEY_ALIAS}
storeFile=${ABS_KEYSTORE_PATH}
EOF

chmod 600 "${KEY_PROPS_FILE}"

unset STORE_PASSWORD STORE_PASSWORD_CONFIRM KEY_PASSWORD

echo
echo "Done:"
echo "  - Keystore saved to: ${ABS_KEYSTORE_PATH} (chmod 600)"
echo "  - Gradle properties: ${KEY_PROPS_FILE} (chmod 600)"
echo
echo "IMPORTANT:"
echo "  - Never commit key.properties or *.jks/*.keystore files."
echo "  - Back up ${ABS_KEYSTORE_PATH} and passwords in a password manager."
