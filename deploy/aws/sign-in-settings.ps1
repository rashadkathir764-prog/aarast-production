# D139: puts the settings of the ways in beside the phone into SSM, where
# every release reads them (host/release-lib.sh, release_sign_in_env):
#   Google  the OAuth client IDs whose ID tokens the server accepts
#   email   the SMTP URL (a secret) and the sender
#   Apple   the bundle ID, team ID, key ID, the .p8 key and a token key
# Run by the operator from a signed-in machine (`aws login`), then go-live.ps1
# turns them on. Nothing is printed. A secret is typed into a hidden prompt
# and reaches the AWS CLI in a temporary file deleted at once, never on a
# command line. Enter alone keeps a setting as it is. Safe to run again.
param([string]$Region = 'eu-central-1')
if ($PSVersionTable.PSVersion.Major -lt 7) {
  $pwsh = Get-Command pwsh -ErrorAction SilentlyContinue
  if (-not $pwsh) { throw 'هذا السكربت يحتاج PowerShell 7: ثبّته ثم شغّله بالأمر pwsh' }
  & $pwsh.Source -NoProfile -File $PSCommandPath -Region $Region
  exit $LASTEXITCODE
}

$ErrorActionPreference = 'Stop'
$aws = 'C:\Program Files\Amazon\AWSCLIV2\aws.exe'
$prefix = '/aarast/sign-in'
# The same shapes the host checks before it starts a release.
$googleIdsShape = '^[0-9]+-[A-Za-z0-9_]+\.apps\.googleusercontent\.com(,[0-9]+-[A-Za-z0-9_]+\.apps\.googleusercontent\.com)*$'

function Test-Setting([string]$name) {
  & $aws ssm get-parameter --region $Region --name "$prefix/$name" --query Parameter.Name --output text *> $null
  return $LASTEXITCODE -eq 0
}

function Set-Setting([string]$name, [string]$value) {
  $file = New-TemporaryFile
  try {
    @{ Name = "$prefix/$name"; Value = $value; Type = 'SecureString'; Overwrite = $true } |
      ConvertTo-Json -Compress | Set-Content -LiteralPath $file -Encoding utf8NoBOM
    & $aws ssm put-parameter --region $Region --cli-input-json "file://$file" --output text *> $null
    if ($LASTEXITCODE -ne 0) { throw "لم يُحفظ $name في SSM" }
  }
  finally { Remove-Item -LiteralPath $file -Force }
}

function Read-Secret([string]$prompt) {
  $secure = Read-Host $prompt -AsSecureString
  return [System.Net.NetworkCredential]::new('', $secure).Password
}

& $aws sts get-caller-identity --query Account --output text *> $null
if ($LASTEXITCODE -ne 0) { throw 'انتهت جلسة AWS: شغّل aws login ثم أعد هذا السكربت' }

Write-Host "`nالمحفوظ الآن في SSM (الأسماء فقط):" -ForegroundColor Cyan
foreach ($name in 'google-client-ids', 'email-smtp-url', 'email-from', 'apple-client-id', 'apple-team-id',
  'apple-key-id', 'apple-private-key', 'apple-token-key') {
  Write-Host ("  {0}: {1}" -f $name, $(if (Test-Setting $name) { 'محفوظ' } else { 'غير موجود' }))
}

Write-Host "`n=== Google" -ForegroundColor Cyan
$ids = (Read-Host 'معرّفات عملاء OAuth (ويب وأندرويد وiOS) مفصولة بفاصلة، أو Enter لتركها كما هي') -replace '\s', ''
if ($ids) {
  if ($ids -notmatch $googleIdsShape) { throw 'كل معرّف ينتهي بـ .apps.googleusercontent.com، والمعرّفات مفصولة بفاصلة' }
  Set-Setting 'google-client-ids' $ids
  Write-Host 'حُفظ Google.'
}

Write-Host "`n=== البريد" -ForegroundColor Cyan
$smtp = Read-Secret 'رابط SMTP مثل smtps://user:password@host:465 (لا يظهر وأنت تكتبه)، أو Enter لتركه كما هو'
if ($smtp) {
  if ($smtp -notmatch '^smtps?://') { throw 'رابط SMTP يبدأ بـ smtps:// (أو smtp://)' }
  $from = (Read-Host 'المرسل، مثل Aarast <no-reply@example.com>').Trim()
  if ($from -notmatch '@') { throw 'المرسل يحتاج عنوان بريد' }
  Set-Setting 'email-smtp-url' $smtp
  Set-Setting 'email-from' $from
  $smtp = $null
  Write-Host 'حُفظ البريد.'
}

Write-Host "`n=== Apple" -ForegroundColor Cyan
$keyPath = (Read-Host 'مسار ملف المفتاح .p8 من Apple Developer، أو Enter لتركه (بعد تفعيل العضوية فقط)').Trim('"', ' ')
if ($keyPath) {
  if (-not (Test-Path -LiteralPath $keyPath)) { throw "الملف غير موجود: $keyPath" }
  $key = Get-Content -LiteralPath $keyPath -Raw
  if ($key -notmatch 'BEGIN PRIVATE KEY') { throw 'هذا ليس ملف مفتاح .p8' }
  $clientId = (Read-Host 'معرّف التطبيق (Bundle ID)').Trim()
  $teamId = (Read-Host 'Team ID').Trim()
  $keyId = (Read-Host 'Key ID').Trim()
  if (-not ($clientId -and $teamId -and $keyId)) { throw 'إعدادات Apple الثلاثة كلها مطلوبة' }
  Set-Setting 'apple-client-id' $clientId
  Set-Setting 'apple-team-id' $teamId
  Set-Setting 'apple-key-id' $keyId
  Set-Setting 'apple-private-key' $key.Trim()
  # The token key seals the Apple credentials kept for revocation: made once,
  # never replaced, or the ones sealed before can no longer be revoked.
  if (-not (Test-Setting 'apple-token-key')) {
    Set-Setting 'apple-token-key' ([Convert]::ToBase64String([System.Security.Cryptography.RandomNumberGenerator]::GetBytes(32)))
  }
  $key = $null
  Write-Host 'حُفظت Apple.'
}

Write-Host "`nتم. شغّل go-live.ps1 ليأخذ الخادم الإعدادات الجديدة؛ وحتى ذلك لا يتغير شيء." -ForegroundColor Green
