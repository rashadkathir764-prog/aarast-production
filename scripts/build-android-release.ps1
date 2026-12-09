# Builds the Google Play bundle (AAB) of Aarast, checked before and after.
#
#   cd D:\projects\aarast
#   powershell -ExecutionPolicy Bypass -File scripts\build-android-release.ps1
#
# The values come from mobile\android\.env.release (git-ignored, one
# KEY=VALUE per line), so nothing secret is typed on the command line or
# committed. The upload key is read from mobile\android\key.properties, as
# build.gradle.kts reads it. Every value below is required; a missing one
# stops the script before Gradle starts, with its name.
#
#   AARAST_API_BASE_URL                 https://aarast-api.shadowgardn.com (rk-server
#                                       under Dokploy, D191)
#   AARAST_INVITE_HOST                  aarast.shadowgardn.com
#   AARAST_PUBLIC_ORIGIN                https://aarast.shadowgardn.com (the server's
#                                       INVITE_PUBLIC_ORIGIN; its host must be
#                                       AARAST_INVITE_HOST, RA-OP-30)
#   AARAST_SUPPORT_WHATSAPP             the support team's number, +<country code><number>
#                                       (the owner's; a store build fails without a real one, RA-ST-09)
#   AARAST_FIREBASE_API_KEY             from the Firebase Android app
#   AARAST_FIREBASE_APP_ID
#   AARAST_FIREBASE_MESSAGING_SENDER_ID
#   AARAST_FIREBASE_PROJECT_ID
#   AARAST_SENTRY_DSN                   the mobile Sentry project's DSN
#   SENTRY_AUTH_TOKEN                   to upload the symbols (sentry_dart_plugin)
#   SENTRY_ORG
#   SENTRY_PROJECT
#
# Optional:
#
#   AARAST_GOOGLE_SERVER_CLIENT_ID      the Web OAuth client id (D139). Without
#                                       it the app hides «المتابعة باستخدام Google»
#                                       even when the server has Google on.
#   AARAST_MAP_TILE_URL                 the keyed tile address of the map
#                                       provider (D181, D184), with {z}/{x}/{y}
#                                       and the key inside, https only. Without
#                                       it no map is offered: places keep their
#                                       typed address and link.
#   AARAST_MAP_ATTRIBUTION              the provider's credit line, e.g.
#                                       © MapTiler © OpenStreetMap contributors
#
# Then it checks the bundle it built: who signed it (the SHA-256 that must
# match assetlinks.json, or the Play App Signing one added beside it), and
# prints the path to upload.

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$mobile = Join-Path $root 'mobile'
$valuesFile = Join-Path $mobile 'android\.env.release'
$keyProperties = Join-Path $mobile 'android\key.properties'

if (-not (Test-Path $valuesFile)) {
  throw "Missing $valuesFile (KEY=VALUE per line). See the top of this script."
}
$releaseLineNumber = 0
foreach ($line in Get-Content $valuesFile) {
  $releaseLineNumber++
  $trimmed = $line.Trim()
  if ($trimmed -eq '' -or $trimmed.StartsWith('#')) { continue }
  $at = $trimmed.IndexOf('=')
  if ($at -lt 1) { throw "Not KEY=VALUE in .env.release at line $releaseLineNumber." }
  Set-Item -Path ("env:" + $trimmed.Substring(0, $at).Trim()) -Value $trimmed.Substring($at + 1).Trim()
}

$required = @(
  'AARAST_API_BASE_URL', 'AARAST_INVITE_HOST', 'AARAST_PUBLIC_ORIGIN', 'AARAST_SUPPORT_WHATSAPP',
  'AARAST_FIREBASE_API_KEY', 'AARAST_FIREBASE_APP_ID',
  'AARAST_FIREBASE_MESSAGING_SENDER_ID', 'AARAST_FIREBASE_PROJECT_ID',
  'AARAST_SENTRY_DSN', 'SENTRY_AUTH_TOKEN', 'SENTRY_ORG', 'SENTRY_PROJECT'
)
$missing = @($required | Where-Object { -not (Get-Item -Path "env:$_" -ErrorAction SilentlyContinue).Value })
if ($missing.Count -gt 0) { throw ("Missing in .env.release: " + ($missing -join ', ')) }
if (-not $env:AARAST_API_BASE_URL.StartsWith('https://')) { throw 'AARAST_API_BASE_URL must start with https://' }
if (-not (Test-Path $keyProperties)) { throw "Missing $keyProperties (the upload key; see key.properties.example)." }

Push-Location $mobile
try {
  $releaseSha = (git rev-parse --short HEAD).Trim()
  if ((git status --porcelain).Length -gt 0) { throw 'Uncommitted changes: build a release from a clean main only.' }
  # Review 2026-12-09: the message said «main only» and nothing checked it;
  # a bundle built from a branch, or from a main behind GitHub's, went to
  # the store as if it were the release.
  $branch = (git rev-parse --abbrev-ref HEAD).Trim()
  if ($branch -ne 'main') { throw "On branch '$branch': build a release from main only." }
  git fetch --quiet origin main
  if ($LASTEXITCODE -ne 0) { throw 'Could not read origin/main: build a release once GitHub answers.' }
  $head = (git rev-parse HEAD).Trim()
  $remote = (git rev-parse origin/main).Trim()
  if ($head -ne $remote) { throw "main is $head and origin/main is ${remote}: build the main GitHub holds (pull or push first)." }
  $versionMatch = [regex]::Match((Get-Content pubspec.yaml -Raw), '(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)\s*$')
  if (-not $versionMatch.Success) { throw 'Invalid pubspec version.' }
  $buildName = $versionMatch.Groups[1].Value
  $buildNumber = $versionMatch.Groups[2].Value
  $releaseId = "aarast-mobile@$buildName+$buildNumber-$releaseSha"
  $env:SENTRY_RELEASE = $releaseId
  Write-Host "Building $releaseId for $($env:AARAST_API_BASE_URL)"
  $optionalDefines = @()
  if ($env:AARAST_GOOGLE_SERVER_CLIENT_ID) {
    $optionalDefines += "--dart-define=AARAST_GOOGLE_SERVER_CLIENT_ID=$($env:AARAST_GOOGLE_SERVER_CLIENT_ID)"
  } else {
    Write-Host 'No AARAST_GOOGLE_SERVER_CLIENT_ID: this build hides sign-in with Google.'
  }
  if ($env:AARAST_MAP_TILE_URL) {
    $optionalDefines += "--dart-define=AARAST_MAP_TILE_URL=$($env:AARAST_MAP_TILE_URL)"
    if ($env:AARAST_MAP_ATTRIBUTION) {
      $optionalDefines += "--dart-define=AARAST_MAP_ATTRIBUTION=$($env:AARAST_MAP_ATTRIBUTION)"
    }
  } else {
    Write-Host 'No AARAST_MAP_TILE_URL: this build offers no map; places keep their typed address.'
  }

  # Smaller download: the Dart debug data leaves the bundle for a folder
  # beside it, and names are obfuscated. That folder is what Sentry reads
  # a crash with, so it is uploaded right after the build.
  $symbols = Join-Path $mobile "build\app\outputs\symbols\$buildName+$buildNumber"
  # The obfuscation map turns the obfuscated Dart names of a crash back into
  # the code's own; without it Sentry shows the obfuscated ones.
  $obfuscationMap = Join-Path $symbols 'obfuscation-map.json'
  New-Item -ItemType Directory -Force -Path $symbols | Out-Null
  flutter build appbundle --release @optionalDefines `
    --obfuscate `
    "--split-debug-info=$symbols" `
    "--extra-gen-snapshot-options=--save-obfuscation-map=$obfuscationMap" `
    --build-name=$buildName `
    --build-number=$buildNumber `
    "--dart-define=AARAST_API_BASE_URL=$($env:AARAST_API_BASE_URL)" `
    "--dart-define=AARAST_INVITE_HOST=$($env:AARAST_INVITE_HOST)" `
    "--dart-define=AARAST_PUBLIC_ORIGIN=$($env:AARAST_PUBLIC_ORIGIN)" `
    "--dart-define=AARAST_SUPPORT_WHATSAPP=$($env:AARAST_SUPPORT_WHATSAPP)" `
    "--dart-define=AARAST_FIREBASE_API_KEY=$($env:AARAST_FIREBASE_API_KEY)" `
    "--dart-define=AARAST_FIREBASE_APP_ID=$($env:AARAST_FIREBASE_APP_ID)" `
    "--dart-define=AARAST_FIREBASE_MESSAGING_SENDER_ID=$($env:AARAST_FIREBASE_MESSAGING_SENDER_ID)" `
    "--dart-define=AARAST_FIREBASE_PROJECT_ID=$($env:AARAST_FIREBASE_PROJECT_ID)" `
    "--dart-define=AARAST_SENTRY_DSN=$($env:AARAST_SENTRY_DSN)" `
    '--dart-define=AARAST_ENVIRONMENT=production' `
    '--dart-define=AARAST_SENTRY_TRACES_SAMPLE_RATE=0.1' `
    "--dart-define=SENTRY_RELEASE=$releaseId" `
    "--dart-define=AARAST_BUILD_COMMIT=$releaseSha"
  if ($LASTEXITCODE -ne 0) { throw "flutter build appbundle failed ($LASTEXITCODE)." }
  if (-not (Test-Path $obfuscationMap)) { throw "No obfuscation map at ${obfuscationMap}: crashes of this build would be unreadable." }
  dart run sentry_dart_plugin "--sentry-define=symbols_path=$symbols" "--sentry-define=dart_symbol_map_path=$obfuscationMap"
  if ($LASTEXITCODE -ne 0) { throw "Sentry symbols upload failed ($LASTEXITCODE): crashes of this build would be unreadable." }

  $bundle = Join-Path $mobile 'build\app\outputs\bundle\release\app-release.aab'
  if (-not (Test-Path $bundle)) { throw "No bundle at $bundle" }
  Write-Host ''
  Write-Host 'Signed by (its SHA-256 must be in deploy\public-site\.well-known\assetlinks.json):'
  keytool -printcert -jarfile $bundle | Select-String 'SHA256'
  Write-Host ''
  Write-Host "Upload to Play Console (Closed testing): $bundle"
  Write-Host "Version $buildName ($buildNumber), commit $releaseSha"
  # The bundle's own fingerprint: what was uploaded is told from any other
  # file by it, and it is kept with the release's notes.
  Write-Host "Bundle SHA-256: $((Get-FileHash -Algorithm SHA256 $bundle).Hash.ToLowerInvariant())"
} finally {
  Pop-Location
}
