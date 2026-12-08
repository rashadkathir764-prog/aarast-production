param([string[]]$walks)
#Requires -Version 7.2
# Runs real-app walks on the Windows build against the isolated API:
#   pwsh -File scripts/walks/walks.ps1 -walks groom,route_sweep
# or from pwsh: & .\scripts\walks\walks.ps1 -walks @('groom','route_sweep')
# PowerShell 7.2+ only: Windows PowerShell 5.1 turns a native tool's
# redirected stderr into errors that stop the script under 'Stop', so a
# Flutter or Docker warning ended the run at random.
# A walk whose name starts with "offline_groom" is launched against a closed
# port (the server out of reach) and keeps the local copy the previous walk
# left on this machine; run offline_prime before it to record the money shown.
# Screens and logs land in scripts/walks/out/<walk>/ (git-ignored).
$ErrorActionPreference = 'Stop'
$S = $PSScriptRoot
$repo = Resolve-Path (Join-Path $S '..\..')
$mobile = Join-Path $repo 'mobile'

# The Windows build cannot link flutter_secure_storage_windows; drop it from
# the generated plugin files for the run. flutter_local_notifications_windows
# goes with it (2026-11-27): it needs Visual Studio's ATL headers
# ('atlbase.h'), which this machine does not have, and the app shows system
# notifications on Android only, so the walk never calls it. Since the push
# work added it (04529ca8f) every walk stopped at «Build process failed».
# A Flutter build can also regenerate
# the Linux plugin files. Only these files are snapshotted and put back at the
# end, byte for byte, so any other work in mobile/windows or mobile/linux stays.
$generated = @(
  'windows\flutter\generated_plugins.cmake',
  'windows\flutter\generated_plugin_registrant.cc',
  'windows\flutter\generated_plugin_registrant.h',
  'linux\flutter\generated_plugins.cmake',
  'linux\flutter\generated_plugin_registrant.cc',
  'linux\flutter\generated_plugin_registrant.h'
)
# A run that was killed (not stopped) never reaches `finally`, so the two
# Windows files stay stripped, and the next run's snapshot kept them stripped
# for good (2026-11-28). A file already stripped is taken back from git
# before the snapshot, so the run ends with the files as committed.
foreach ($f in 'windows\flutter\generated_plugins.cmake', 'windows\flutter\generated_plugin_registrant.cc') {
  $path = Join-Path $mobile $f
  if ((Test-Path $path) -and -not (Select-String -Path $path -Pattern 'flutter_secure_storage_windows' -SimpleMatch -Quiet)) {
    "restoring $f, left stripped by a run that did not finish"
    git -C $mobile checkout -- ($f -replace '\\', '/')
  }
}
$snapshot = @{}
foreach ($f in $generated) {
  $path = Join-Path $mobile $f
  if (Test-Path $path) { $snapshot[$path] = [IO.File]::ReadAllBytes($path) }
}
foreach ($f in 'windows\flutter\generated_plugins.cmake', 'windows\flutter\generated_plugin_registrant.cc') {
  $path = Join-Path $mobile $f
  $kept = Get-Content $path | Where-Object { $_ -notmatch 'flutter_secure_storage_windows|FlutterSecureStorageWindows|flutter_local_notifications_windows' }
  [IO.File]::WriteAllLines($path, $kept)
}

try {
  # A different project may also run src/main.ts. Stop only this checkout's
  # absolute entry, and only when it owns the isolated walk API port. An
  # unknown listener is left for walks-clean's occupied-port error.
  $walkApiPort = 3116
  $walkApiEntry = [IO.Path]::GetFullPath((Join-Path $repo 'backend/src/main.ts')).Replace('\', '/')
  $walkApiEntryPattern = '(?:^|\s|")' + [regex]::Escape($walkApiEntry) + '(?:"|\s|$)'
  $walkApiOwners = @(Get-NetTCPConnection -State Listen -LocalPort $walkApiPort -ErrorAction SilentlyContinue | ForEach-Object OwningProcess)
  Get-CimInstance Win32_Process -Filter "Name='node.exe'" | Where-Object {
    # Another user's or an elevated process shows no command line; it is not
    # this checkout's, and walks-clean says the port is taken.
    $walkApiOwners -contains $_.ProcessId -and $_.CommandLine -and
      $_.CommandLine.Replace('\', '/') -match $walkApiEntryPattern
  } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction Stop }
  & (Join-Path $S 'walks-clean.ps1') -port $walkApiPort 2>&1 | Where-Object { "$_" -match 'api pid|api up|successfully|keys|Docker' } | ForEach-Object { "$_".Substring(0, [Math]::Min(100, "$_".Length)) }
  $pass = (Get-Content (Join-Path $S 'walk-pass.txt') -Raw).Trim()
  $ids = [IO.File]::ReadAllText((Join-Path $S 'sweep-ids.txt'))
  $brideIds = [IO.File]::ReadAllText((Join-Path $S 'sweep-ids-bride.txt'))
  $dir = Join-Path $S 'out'
  New-Item -ItemType Directory -Force $dir | Out-Null
  # The Windows walk build needs a JDK 17. Keep a JAVA_HOME already set;
  # otherwise use the one Gradle provisioned on this machine.
  if (-not $env:JAVA_HOME -or -not (Test-Path $env:JAVA_HOME)) {
    $gradleJdk = Get-ChildItem (Join-Path $HOME '.gradle\jdks') -Directory -Filter '*-17-*' -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $gradleJdk) { throw 'JAVA_HOME is not set and no Gradle JDK 17 was found.' }
    $env:JAVA_HOME = $gradleJdk.FullName
  }
  Set-Location $mobile
  $failedWalks = @()
  foreach ($walk in $walks) {
    "=== $walk $(Get-Date -Format HH:mm:ss)"
    $out = Join-Path $dir "$walk.log"
    $base = if ($walk -like 'offline_groom*') { 'http://127.0.0.1:9' } else { "http://127.0.0.1:$walkApiPort" }
    flutter test --no-pub "integration_test/journeys/${walk}_walk_test.dart" -d windows `
      "--dart-define=AARAST_API_BASE_URL=$base" `
      "--dart-define=DEMO_PASSWORD=$pass" `
      "--dart-define=AARAST_WALKS_DIR=$dir" `
      "--dart-define=AARAST_SWEEP_IDS=$ids" `
      "--dart-define=AARAST_SWEEP_IDS_BRIDE=$brideIds" `
      "--dart-define=AARAST_WALK_WIDTH=$env:AARAST_WALK_WIDTH" `
      "--dart-define=AARAST_WALK_TEXT_SCALE=$env:AARAST_WALK_TEXT_SCALE" *> $out
    $walkExit = $LASTEXITCODE
    if ($walkExit -ne 0) { $failedWalks += "$walk (exit $walkExit)" }
    (Get-Content $out -Encoding utf8 | Select-String -Pattern 'All tests passed|Some tests failed|Build process failed|Error:' | Select-Object -Last 2 | ForEach-Object { $_.Line.Substring(0, [Math]::Min(120, $_.Line.Length)) })
  }
  "=== done $(Get-Date -Format HH:mm:ss)"
  if ($failedWalks.Count -gt 0) { throw "Failed walks: $($failedWalks -join ', ')" }
} finally {
  foreach ($path in $snapshot.Keys) { [IO.File]::WriteAllBytes($path, $snapshot[$path]) }
}
