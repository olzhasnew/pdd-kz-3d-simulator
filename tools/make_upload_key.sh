#!/usr/bin/env bash
# Creates the Google Play UPLOAD key for "PDD RK 3D" and prints the 3 GitHub secrets.
# Run:  bash tools/make_upload_key.sh
# The key is saved OUTSIDE the repository, in ~/pdd-kz-keys/. Back that folder up.
set -euo pipefail
ALIAS=upload
DIR="${PDD_KEY_DIR:-$HOME/pdd-kz-keys}"
KS="$DIR/pdd-kz-upload.keystore"
command -v keytool >/dev/null || { echo "keytool не найден: установите JDK 17 (например, openjdk-17-jdk)"; exit 1; }
[ -e "$KS" ] && { echo "Ключ уже существует: $KS. Не перезаписываю."; exit 1; }
mkdir -p "$DIR"; chmod 700 "$DIR"
PASS="$(set +o pipefail; LC_ALL=C tr -dc 'A-HJ-NP-Za-km-z2-9' </dev/urandom | head -c 28)"
keytool -genkeypair -storetype PKCS12 -keystore "$KS" -alias "$ALIAS" -keyalg RSA -keysize 2048 -validity 10000 \
  -storepass "$PASS" -keypass "$PASS" -dname "CN=PDD KZ Simulators, O=PDD KZ Simulators, L=Almaty, C=KZ" >/dev/null 2>&1
base64 < "$KS" | tr -d '\n' > "$DIR/ANDROID_KEYSTORE_BASE64.txt"
printf 'PDD RK 3D - ключ загрузки Google Play (НЕ ТЕРЯЙТЕ, НЕ ПУБЛИКУЙТЕ)\nФайл:    %s\nAlias:   %s\nПароль:  %s\n' "$KS" "$ALIAS" "$PASS" > "$DIR/README-KEY.txt"
chmod 600 "$DIR"/*
echo
echo "Готово. Ключ: $KS"
echo "Добавьте 3 секрета в GitHub (Settings -> Secrets and variables -> Actions -> New repository secret):"
echo "  ANDROID_KEYSTORE_USER      = $ALIAS"
echo "  ANDROID_KEYSTORE_PASSWORD  = $PASS"
echo "  ANDROID_KEYSTORE_BASE64    = содержимое файла $DIR/ANDROID_KEYSTORE_BASE64.txt"
echo
echo "Сделайте резервную копию папки $DIR. Без ключа обновления в Google Play придётся восстанавливать через поддержку."
