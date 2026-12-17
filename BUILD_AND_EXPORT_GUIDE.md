# Руководство по сборке и публикации v8.0.1: Windows (Автошколы РК) и Android (Google Play • API 36)

В корне проекта настроен актуальный файл `export_presets.cfg` с иконками (`assets/icons/`), версией **8.0.1** (`version/code = 801`) и поддержкой **Android 16 (API 36)**:
1. **`Windows Desktop (Автошколы РК)`** → `builds/windows/PDD_KZ_Almaty_Simulator.exe`
2. **`Android APK (Тестирование на смартфоне • API 36)`** → `builds/android/PDD_KZ_Almaty_Simulator_v8_0_1.apk`
3. **`Android AAB (Google Play Release • API 36)`** → `builds/android/PDD_KZ_Almaty_Simulator_v8_0_1.aab`

---

## Часть 1. Сборка `.exe` под Windows для учебных классов автошкол РК

### Шаг 1. Установка шаблонов экспорта Godot 4.3+
1. Откройте проект в **Godot 4.3+** (Standard версия).
2. В верхнем меню выберите **Editor → Manage Export Templates…** → **Download and Install**.

### Шаг 2. Экспорт автономного `.exe`
1. Откройте **Project → Export…** → выберите **`Windows Desktop (Автошколы РК)`**.
2. Проверьте, что включено `Embed PCK = On` и иконка `res://assets/icons/icon.ico`.
3. Нажмите **Export Project…**, снимите галочку *Export With Debug* и сохраните `PDD_KZ_Almaty_Simulator.exe`.
4. Для дистрибуции в автошколы упакуйте `.exe` в установщик через **Inno Setup** и (для массового B2C) подпишите сертификатом Code Signing.

### Шаг 3. Настройка игровых рулей Logitech G29 / G923 в классе
1. В **Logitech G HUB** создайте профиль для `PDD_KZ_Almaty_Simulator.exe`:
   - **Угол поворота (Operating Range):** `540°` (или `900°`);
   - **Combined Pedals:** **ВЫКЛ** (раздельные оси газа, тормоза и сцепления);
   - **Centering Spring:** `35%–45%`.

---

## Часть 2. Сборка `.apk` и `.aab` под Android 16 (API 36) и Google Play

### Шаг 1. Подготовка SDK (требование Google Play 2026+)
1. Установите **OpenJDK 17** (Eclipse Temurin JDK 17).
2. Установите **Android Studio** → *SDK Manager* и скачайте:
   - `Android SDK Platform 36` (Android 16 — обязательно для новых релизов в Google Play с 31 августа 2026 г.);
   - `Android SDK Build-Tools 36.x`;
   - `Android SDK Platform-Tools` и `Command-line Tools`;
   - `NDK (Side by side)` r28+ (для выравнивания 16 KB Page Size).
3. В Godot откройте **Editor → Editor Settings → Export → Android** и укажите пути к `Java SDK Path` и `Android SDK Path`.

### Шаг 2. Генерация релизного ключа и сборка
1. Создайте релизный ключ (храните резервную копию в надежном месте!):
   ```bash
   keytool -v -genkey -keystore pdd_kz_release.keystore -alias pddkz -keyalg RSA -keysize 2048 -validity 10000
   ```
2. Для быстрого теста на смартфоне выберите **`Android APK (Тестирование на смартфоне • API 36)`** → **Export Project…** (без Debug).
3. Для публикации в Google Play выберите **`Android AAB (Google Play Release • API 36)`**:
   - Выполните **Project → Install Android Build Template…**;
   - В разделе `Keystore` укажите `pdd_kz_release.keystore`, алиас `pddkz` и пароли;
   - Экспортируйте `PDD_KZ_Almaty_Simulator_v8_0_1.aab`.
4. Проверка выравнивания 16 KB (для `.apk`):
   ```bash
   zipalign -v -c -P 16 4 builds/android/PDD_KZ_Almaty_Simulator_v8_0_1.apk
   ```

### Шаг 3. Публикация в Google Play Console
- **Личный аккаунт разработчика:** пройдите 14-дневное закрытое тестирование минимум с 12 реальными тестировщиками перед подачей в Production.
- **Аккаунт организации (ТОО / ИП с D-U-N-S):** доступен прямой выход в Production без 14-дневного закрытого теста.
- Приложение работает оффлайн (`permissions/internet=false`), возрастной рейтинг IARC: **3+**.
