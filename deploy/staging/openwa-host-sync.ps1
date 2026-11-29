#Requires -Version 7.2
<#
  يعيد واتساب (OpenWA) على rk-server ويحميه من حذف صوره، بأمر واحد من جهاز رشاد:

    pwsh -File D:\projects\aarast\deploy\staging\openwa-host-sync.ps1

  ما يفعله بالترتيب:
  1. يرفع ملفات الخادم المراجَعة من المستودع (بنهايات أسطر Linux) ويركّبها.
  2. يفتح القرص المشفّر إن كان مقفولًا، بأداة الفتح المحفوظة على هذا الجهاز.
  3. يكمل من هذا الجهاز كل صورة ثابتة يفتقدها Docker على الخادم.
  4. يكتب نسخة احتياطية للصور لا يمسّها إلا root، يعيدها الخادم وحده قبل كل تشغيل.
     السبب: تنظيف Dokploy اليومي يحذف كل صورة لا تعمل، فضاعت صور واتساب
     لما توقف بعد إعادة تشغيل الخادم (2026-11-29).
  5. يشغّل الخدمة وينتظرها سليمة، ثم يطابق مفاتيحها كما في دليل الاستعادة.
  6. ينتظر حتى يقول الخادم على AWS إن واتساب يعمل (/ready = 200).

  آمن للتكرار: كل خطوة تتحقق قبل أن تكتب.
#>
param(
  [string]$Server = 'rk-server',
  [string]$ApiUrl = 'https://api.3-121-198-183.sslip.io'
)
$ErrorActionPreference = 'Stop'
$bash = 'C:\Program Files\Git\bin\bash.exe'
$unlock = Join-Path $env:LOCALAPPDATA 'Aarast\OpenWaRecovery-20261026\unlock-storage.ps1'
$files = 'openwa-host-sync.sh', 'openwa_storage_check.py', 'openwa_image_guard.py',
  'aarast-openwa.service', 'docker-compose.openwa.host.yml'
$ssh = '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15'

function Step([string]$text) { Write-Host "`n=== $text" -ForegroundColor Cyan }

# One step of openwa-host-sync.sh as root on the server; its lines are shown,
# and the result is its exit code alone.
function Invoke-HostStep([string]$action) {
  ssh @ssh $Server "sudo -n sh $remote/openwa-host-sync.sh $action" | Out-Host
  return $LASTEXITCODE
}

function Get-MissingImages {
  $lines = @(ssh @ssh $Server "sudo -n sh $remote/openwa-host-sync.sh missing")
  if ($LASTEXITCODE -ne 0) { throw 'لم نتمكن من قراءة صور واتساب على الخادم' }
  return @($lines | Where-Object { $_.Trim() })
}

Step 'رفع ملفات الخادم'
$local = New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) "aarast-openwa-$(Get-Random)")
foreach ($name in $files) {
  # The Windows checkout writes CRLF; systemd and the shell on Linux need LF.
  $text = [IO.File]::ReadAllText((Join-Path $PSScriptRoot $name))
  [IO.File]::WriteAllText((Join-Path $local $name), $text.Replace("`r`n", "`n"), [Text.UTF8Encoding]::new($false))
}
$remote = "$(ssh @ssh $Server 'mktemp -d /tmp/aarast-openwa-sync.XXXXXX')".Trim()
if ($LASTEXITCODE -ne 0 -or -not $remote) { throw "لم نتمكن من الوصول إلى $Server عبر ssh" }
scp -q @ssh ($files | ForEach-Object { Join-Path $local $_ }) "${Server}:$remote/"
$uploaded = $LASTEXITCODE
Remove-Item -Recurse -Force $local
if ($uploaded -ne 0) { throw 'لم تُرفع ملفات الخادم' }

try {
  Step 'تركيب حارسَي التشغيل'
  if ((Invoke-HostStep install) -ne 0) { throw 'لم تُركَّب ملفات الخادم' }

  Step 'القرص المشفّر'
  if ((Invoke-HostStep storage) -ne 0) {
    if (-not (Test-Path $unlock)) {
      throw "القرص المشفّر مقفول، وأداة فتحه ليست في $unlock على هذا الجهاز"
    }
    & pwsh -NoProfile -File $unlock
    if ($LASTEXITCODE -ne 0 -or (Invoke-HostStep storage) -ne 0) { throw 'لم يُفتح القرص المشفّر' }
  }

  Step 'صور واتساب'
  foreach ($reference in Get-MissingImages) {
    docker image inspect $reference *> $null
    if ($LASTEXITCODE -ne 0) { throw "الصورة $reference ليست على الخادم ولا على هذا الجهاز" }
    # The pinned tag of openwa_image_guard.pin_tag: the same bytes, named in
    # their own repository, so the digest reference resolves after the load.
    $name, $digest = $reference.Split('@', 2)
    if ($name.Split('/')[-1].Contains(':')) { $name = $name.Substring(0, $name.LastIndexOf(':')) }
    $tag = "${name}:pin-$($digest.Split(':')[1].Substring(0, 12))"
    docker tag $reference $tag
    if ($LASTEXITCODE -ne 0) { throw "لم نتمكن من تسمية $reference" }
    Write-Host "ننقل $reference ..."
    & $bash -c "docker save '$tag' | gzip -1 | ssh -o BatchMode=yes $Server 'gunzip | sudo -n docker load'"
    if ($LASTEXITCODE -ne 0) { throw "لم تُنقل الصورة $reference" }
  }
  $still = Get-MissingImages
  if ($still.Count -gt 0) { throw "ما زالت ناقصة على الخادم: $($still -join ', ')" }
  Write-Host 'كل صور واتساب موجودة على الخادم.'

  Step 'النسخة الاحتياطية للصور'
  if ((Invoke-HostStep archive) -ne 0) { throw 'لم تُكتب النسخة الاحتياطية للصور' }

  Step 'تشغيل واتساب'
  if ((Invoke-HostStep start) -ne 0) {
    Invoke-HostStep log | Out-Null
    throw 'لم يعمل واتساب على الخادم: السطور أعلاه تقول السبب'
  }

  Step 'مطابقة مفاتيح واتساب'
  if ((Invoke-HostStep reconcile) -ne 0) { throw 'لم تكتمل مطابقة مفاتيح واتساب' }

  Step 'الفحص من الإنترنت'
  $ready = $null
  foreach ($attempt in 1..18) {
    $ready = Invoke-WebRequest -Uri "$ApiUrl/ready" -SkipHttpErrorCheck -TimeoutSec 15
    if ($ready.StatusCode -eq 200) { break }
    Start-Sleep -Seconds 10
  }
  "/ready -> $($ready.StatusCode) $($ready.Content)"
  if ($ready.StatusCode -ne 200) {
    Write-Host 'واتساب يعمل على rk-server، والخادم على AWS لا يراه بعد. إن بقي هكذا فجلسة واتساب تحتاج مسح QR: deploy/staging/OPENWA_HOST_RECOVERY.md'
    exit 1
  }
  Write-Host "`nتم: واتساب يعمل، وصوره محفوظة في نسخة احتياطية يستعيدها الخادم وحده." -ForegroundColor Green
}
finally {
  ssh @ssh $Server "rm -rf $remote" | Out-Null
}
