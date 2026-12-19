$ErrorActionPreference = 'Stop'

Write-Host 'PantryPal Android + Web platform setup' -ForegroundColor Cyan
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw 'Flutter was not found. Install Flutter and add flutter\bin to PATH.'
}
if (-not (Test-Path 'pubspec.yaml')) {
  throw 'Run this script from the PantryPal project root (the folder containing pubspec.yaml).'
}

# This project archive intentionally omits generated runner folders.
# --org establishes a valid Android package ID; never enter a single letter such as c.
flutter create --platforms=android,web --org com.pantrypal .
if ($LASTEXITCODE -ne 0) { throw 'Flutter platform generation failed.' }

$manifest = 'android\app\src\main\AndroidManifest.xml'
if (Test-Path $manifest) {
  $content = Get-Content $manifest -Raw
  if ($content -notmatch 'android.permission.INTERNET') {
    $content = $content -replace '(<manifest\b[^>]*>)', ('$1' + "`r`n    <uses-permission android:name=`"android.permission.INTERNET`" />")
    Set-Content -Path $manifest -Value $content -Encoding UTF8
  }
}

# Permit plain HTTP only in debug builds for a local development API.
# Release builds should use an HTTPS API endpoint.
$debugManifest = 'android\app\src\debug\AndroidManifest.xml'
New-Item -ItemType Directory -Force -Path (Split-Path $debugManifest) | Out-Null
@'
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application android:usesCleartextTraffic="true" />
</manifest>
'@ | Set-Content -Path $debugManifest -Encoding UTF8

flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed.' }
Write-Host 'Android and Web platform folders generated.' -ForegroundColor Green
Write-Host 'Expected Android application ID: com.pantrypal.pantry_pal' -ForegroundColor Yellow
