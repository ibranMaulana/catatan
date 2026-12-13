#!/usr/bin/env bash
set -euo pipefail

if ! command -v keytool >/dev/null 2>&1; then
  printf 'Error: keytool was not found. Install a JDK, then try again.\n' >&2
  exit 1
fi

signing_dir="${HOME}/catatan-signing"
keystore_path="${signing_dir}/catatan-upload-key.jks"
base64_path="${signing_dir}/catatan-upload-key.base64.txt"

if [[ -e "$keystore_path" || -e "$base64_path" ]]; then
  printf 'Error: signing files already exist in %s; refusing to overwrite them.\n' \
    "$signing_dir" >&2
  exit 1
fi

install -d -m 700 "$signing_dir"
umask 077

printf 'Create a new private password when prompted.\n'
printf 'Press Enter at the key-password prompt to reuse the keystore password.\n\n'

keytool -genkeypair -v \
  -keystore "$keystore_path" \
  -storetype JKS \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias catatan \
  -dname "CN=Catatan" \
  -noprompt

base64 -w 0 "$keystore_path" > "$base64_path"

printf '\nKeystore dibuat: %s\n' "$keystore_path"
printf 'Base64 untuk ANDROID_KEYSTORE_BASE64: %s\n' "$base64_path"
printf 'Alias: catatan\n'
printf 'Simpan keystore dan password dengan aman; jangan unggah ke repository.\n'
