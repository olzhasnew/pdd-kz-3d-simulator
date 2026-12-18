# Creates the Google Play UPLOAD key for "PDD RK 3D" and prints the 3 GitHub secrets.
# Run in PowerShell:  powershell -ExecutionPolicy Bypass -File tools\make_upload_key.ps1
# The key is saved OUTSIDE the repository, in %USERPROFILE%\pdd-kz-keys\. Back that folder up.
$ErrorActionPreference = "Stop"
$Alias = "upload"
$Dir = Join-Path $env:USERPROFILE "pdd-kz-keys"
$Keystore = Join-Path $Dir "pdd-kz-upload.keystore"

# 1. Find keytool (comes with any JDK 17+, Android Studio or the JDK Godot uses for Android export)
$kt = (Get-Command keytool -ErrorAction SilentlyContinue).Source
if (-not $kt -and $env:JAVA_HOME) { $c = Join-Path $env:JAVA_HOME "bin\keytool.exe"; if (Test-Path $c) { $kt = $c } }
if (-not $kt) {
  $kt = Get-ChildItem -Path "C:\Program Files\Android\Android Studio\jbr\bin", "C:\Program Files\Java\*\bin", "C:\Program Files\Eclipse Adoptium\*\bin", "C:\Program Files\Microsoft\jdk-*\bin" `
        -Filter keytool.exe -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $kt) { Write-Host "keytool не найден. Установите JDK 17: winget install Microsoft.OpenJDK.17 , затем запустите скрипт снова." -ForegroundColor Red; exit 1 }

if (Test-Path $Keystore) { Write-Host "Ключ уже существует: $Keystore. Не перезаписываю." -ForegroundColor Yellow; exit 1 }
New-Item -ItemType Directory -Force -Path $Dir | Out-Null

# 2. Strong random password (letters and digits only, safe for Godot and GitHub)
$chars = [char[]]"ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789"
$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
$bytes = New-Object byte[] 28; $rng.GetBytes($bytes)
$Password = -join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] })

# 3. Create the key (RSA 2048, valid ~27 years: Google Play needs validity past 2033)
& $kt -genkeypair -storetype PKCS12 -keystore $Keystore -alias $Alias -keyalg RSA -keysize 2048 -validity 10000 `
      -storepass $Password -keypass $Password -dname "CN=PDD KZ Simulators, O=PDD KZ Simulators, L=Almaty, C=KZ" | Out-Null
if (-not (Test-Path $Keystore)) { Write-Host "Не удалось создать ключ." -ForegroundColor Red; exit 1 }

$b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($Keystore))
$info = @"
PDD RK 3D - ключ загрузки Google Play (НЕ ТЕРЯЙТЕ, НЕ ПУБЛИКУЙТЕ)
Файл:    $Keystore
Alias:   $Alias
Пароль:  $Password
"@
Set-Content -Path (Join-Path $Dir "README-KEY.txt") -Value $info -Encoding UTF8
Set-Content -Path (Join-Path $Dir "ANDROID_KEYSTORE_BASE64.txt") -Value $b64 -Encoding ASCII -NoNewline

Write-Host ""
Write-Host "Готово. Ключ: $Keystore" -ForegroundColor Green
Write-Host "Добавьте 3 секрета в GitHub (Settings -> Secrets and variables -> Actions -> New repository secret):"
Write-Host "  ANDROID_KEYSTORE_USER      = $Alias"
Write-Host "  ANDROID_KEYSTORE_PASSWORD  = $Password"
Write-Host "  ANDROID_KEYSTORE_BASE64    = содержимое файла $(Join-Path $Dir 'ANDROID_KEYSTORE_BASE64.txt') (уже скопировано в буфер обмена)"
try { Set-Clipboard -Value $b64 } catch { Write-Host "(Буфер обмена недоступен: скопируйте файл вручную)" }
Write-Host ""
Write-Host "Сделайте резервную копию папки $Dir (флешка или облако). Без ключа обновления в Google Play придётся восстанавливать через поддержку." -ForegroundColor Yellow
