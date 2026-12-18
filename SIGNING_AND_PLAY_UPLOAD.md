# Ключ подписи и первая загрузка в Google Play

Google Play использует **Play App Signing**: приложение для пользователей подписывает Google своим ключом, а вы подписываете сборки только **ключом загрузки (upload key)**. Если ключ загрузки потеряется, его можно сбросить через поддержку Google Play, но лучше этого не допускать.

## 1. Создать ключ (1 команда)

Windows (PowerShell, из папки репозитория):

```
powershell -ExecutionPolicy Bypass -File tools\make_upload_key.ps1
```

Linux / macOS:

```
bash tools/make_upload_key.sh
```

Скрипт:
- создаёт ключ `pdd-kz-upload.keystore` (RSA 2048, действует до 2054 года) **вне репозитория**: `%USERPROFILE%\pdd-kz-keys\` или `~/pdd-kz-keys/`;
- сам придумывает надёжный пароль и сохраняет его в `README-KEY.txt` рядом с ключом;
- выводит значения трёх секретов GitHub, а в Windows ещё и копирует base64 ключа в буфер обмена.

Сразу сделайте резервную копию папки `pdd-kz-keys` (флешка или облачный диск). Никогда не коммитьте её в Git: `.gitignore` уже исключает `*.keystore` и `*.jks`.

Нужен `keytool` из JDK 17. Если его нет: `winget install Microsoft.OpenJDK.17` (Windows) или `sudo apt install openjdk-17-jdk` (Linux).

## 2. Добавить 3 секрета в GitHub

Settings → Secrets and variables → Actions → **New repository secret**:

| Name | Value |
|---|---|
| `ANDROID_KEYSTORE_USER` | `upload` |
| `ANDROID_KEYSTORE_PASSWORD` | пароль из `README-KEY.txt` |
| `ANDROID_KEYSTORE_BASE64` | содержимое `ANDROID_KEYSTORE_BASE64.txt` |

## 3. Собрать подписанный AAB

Actions → **Build Windows EXE, Android APK & Google Play AAB** → **Run workflow** (ветка `main`, галочку выгрузки не ставить).
Когда сборка закончится, скачайте артефакт `PDD_KZ_Almaty_Simulator_Android_AAB` внизу страницы запуска.

## 4. Первая загрузка в Play Console (вручную, один раз)

1. Play Console → **Создать приложение**: название «ПДД РК 3D: Алматы и СпецЦОН», язык по умолчанию русский, «Приложение», «Бесплатное».
2. **Тестирование → Внутреннее тестирование → Создать выпуск** → загрузите `.aab`. Play App Signing включится автоматически.
3. Заполните карточку и анкеты по `store/google-play/LISTING.md`, а в поле политики конфиденциальности укажите `https://olzhasnew.github.io/pdd-kz-3d-simulator/`.

Первую загрузку Google принимает только через браузер. Позже CI сможет выгружать AAB сам, если добавить секрет `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`.

> Новый личный аккаунт разработчика Google Play должен провести **закрытое тестирование** (не меньше 12 тестировщиков в течение 14 дней), прежде чем сможет запросить публикацию в Production.
