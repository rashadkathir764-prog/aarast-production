# RA-OP-02 (D162): read-only checks of the old staging bundle on rk-server, by
# the operator from a signed-in machine. The old server stays exactly as it is
# (D162): nothing here starts, stops, deletes, changes or copies anything, on
# rk-server or on AWS. It answers three questions:
#   1. does a container on rk-server hold a secret that production also holds?
#   2. does any other container share a secret, a network or a mounted folder
#      with the OpenWA containers that carry production's sign-in codes, or
#      mount the Docker socket (control of the whole host)?
#   3. which containers publish a port on every address?
# Setting values never leave their host: each value of 16 characters or more
# is reduced there to the first 16 hex digits of its SHA-256 (the two .sh files
# beside this script), and only setting names are printed.
# Requires `aws login` and the `rk-server` SSH alias.
# Exit 0: nothing found. 3: findings, listed. Anything else (a stop exits 1):
# the check did not run, and nothing is concluded.
# Offline: -ProductionRows and -HostRows read rows saved from an earlier run.
param(
  [string]$Region = 'eu-central-1',
  [string]$Stack = 'aarast-host',
  [string]$Server = 'rk-server',
  [string]$ProductionRows,
  [string]$HostRows
)
if ($PSVersionTable.PSVersion.Major -lt 7) {
  $pwsh = Get-Command pwsh -ErrorAction SilentlyContinue
  if (-not $pwsh) { throw 'هذا السكربت يحتاج PowerShell 7: ثبّته ثم شغّله بالأمر pwsh' }
  $forward = @()
  foreach ($name in $PSBoundParameters.Keys) { $forward += "-$name"; $forward += $PSBoundParameters[$name] }
  & $pwsh.Source -NoProfile -File $PSCommandPath @forward
  exit $LASTEXITCODE
}

$ErrorActionPreference = 'Stop'
$aws = 'C:\Program Files\Amazon\AWSCLIV2\aws.exe'

function Read-Script([string]$name) {
  (Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot $name)) -replace "`r", ''
}

function Get-ProductionRows {
  & $aws sts get-caller-identity --query Account --output text | Out-Null
  if ($LASTEXITCODE -ne 0) { throw 'انتهت جلسة AWS: شغّل aws login ثم أعد هذا السكربت' }
  $outputs = & $aws cloudformation describe-stacks --region $Region --stack-name $Stack `
    --query 'Stacks[0].Outputs' --output json | ConvertFrom-Json
  $instance = ($outputs | Where-Object OutputKey -eq 'InstanceId').OutputValue
  if (-not $instance) { throw "لم أجد خادم الإنتاج في المكدس $Stack" }
  $params = @{ commands = @(Read-Script 'old-bundle-env-fingerprints.sh'); executionTimeout = @('120') } | ConvertTo-Json -Compress
  $paramFile = New-TemporaryFile
  Set-Content -LiteralPath $paramFile -Value $params -Encoding utf8NoBOM
  $id = & $aws ssm send-command --region $Region --instance-ids $instance --document-name AWS-RunShellScript `
    --parameters "file://$paramFile" --query Command.CommandId --output text
  Remove-Item $paramFile
  do {
    Start-Sleep -Seconds 3
    $status = & $aws ssm get-command-invocation --region $Region --command-id $id --instance-id $instance --query Status --output text 2>$null
  } while ($status -in @('Pending', 'InProgress', 'Delayed', $null, ''))
  $result = & $aws ssm get-command-invocation --region $Region --command-id $id --instance-id $instance --output json | ConvertFrom-Json
  if ($result.Status -ne 'Success') { throw "قراءة بصمات الإنتاج انتهت بالحالة $($result.Status)" }
  $result.StandardOutputContent -split "`n"
}

function Get-HostRows {
  $rows = Read-Script 'old-bundle-host-inventory.sh' | ssh -o BatchMode=yes -o ConnectTimeout=15 $Server 'sudo -n sh -s'
  if ($LASTEXITCODE -ne 0) { throw "لم تكتمل قراءة الحاويات على $Server" }
  $rows
}

function Test-PublicPorts([string]$ports) {
  foreach ($binding in ($ports -split '[;,]')) {
    if ($binding -notmatch '(^|=)(?<ip>[^=]*):\d+$') { continue }
    if ($Matches.ip -in @('', '0.0.0.0', '::', '[::]')) { return $true }
  }
  $false
}

$prodLines = if ($ProductionRows) { Get-Content -LiteralPath $ProductionRows } else { Get-ProductionRows }
$hostLines = if ($HostRows) { Get-Content -LiteralPath $HostRows } else { Get-HostRows }

$prod = @{}
foreach ($line in $prodLines) {
  $f = $line.TrimEnd("`r") -split "`t"
  if ($f[0] -ne 'P' -or $f.Count -ne 3) { continue }
  if (-not $prod.ContainsKey($f[2])) { $prod[$f[2]] = [System.Collections.Generic.List[string]]::new() }
  $prod[$f[2]].Add($f[1])
}
if (-not $prod.Count) { throw 'لم تُقرأ أي قيمة من إعداد الإنتاج: لا مقارنة' }

$containers = @{}
$envRows = [System.Collections.Generic.List[object]]::new()
$mountRows = [System.Collections.Generic.List[object]]::new()
foreach ($line in $hostLines) {
  $f = $line.TrimEnd("`r") -split "`t"
  switch ($f[0]) {
    'C' {
      $name = $f[1].TrimStart('/')
      $project = if ($f[2] -and $f[2] -ne '<no value>') { $f[2] } else { "بلا مشروع: $name" }
      $containers[$name] = [pscustomobject]@{
        Name = $name; Project = $project; Image = $f[3]; State = $f[4]
        Networks = @($f[5] -split ' ' | Where-Object { $_ }); NetworkMode = $f[6]; Ports = $f[7]
      }
    }
    'E' { $envRows.Add([pscustomobject]@{ Name = $f[1].TrimStart('/'); Key = $f[2]; Fp = $f[3] }) }
    'M' { $mountRows.Add([pscustomobject]@{ Name = $f[1].TrimStart('/'); Source = $f[2] }) }
  }
}
if (-not $containers.Count) { throw "لم تُقرأ أي حاوية من $Server" }
$openWaProjects = @($containers.Values | Where-Object { $_.Image -match 'openwa' -or $_.Project -match 'openwa' } |
  ForEach-Object Project | Sort-Object -Unique)
if (-not $openWaProjects) { throw "لم أجد حاويات OpenWA على $Server، فلا حكم على العزل" }
function Test-OpenWa([string]$name) { $containers[$name].Project -in $openWaProjects }

$findings = [System.Collections.Generic.List[string]]::new()
$notes = [System.Collections.Generic.List[string]]::new()

# 1 and 2: the same value on both sides
$openWaValues = @{}
foreach ($e in $envRows) { if (Test-OpenWa $e.Name) { $openWaValues[$e.Fp] = $e.Key } }
foreach ($e in $envRows) {
  $inOpenWa = Test-OpenWa $e.Name
  if ($prod.ContainsKey($e.Fp)) {
    $text = "$($e.Name): قيمة $($e.Key) هي قيمة $($prod[$e.Fp] -join '، ') في الإنتاج"
    if ($inOpenWa) { $notes.Add("$text (حاوية OpenWA؛ متوقع إن كانت مفتاح OpenWA الذي يرسل به الإنتاج)") }
    else { $findings.Add("سر مشترك مع الإنتاج: $text") }
  }
  if (-not $inOpenWa -and $openWaValues.ContainsKey($e.Fp)) {
    $findings.Add("سر مشترك مع OpenWA: $($e.Name): قيمة $($e.Key) هي قيمة $($openWaValues[$e.Fp]) في حاويات OpenWA")
  }
}

# 2: networks, mounted folders and the Docker socket
$byNetwork = @{}
foreach ($c in $containers.Values) {
  $nets = if ($c.NetworkMode -eq 'host') { @('host') } else { $c.Networks }
  foreach ($n in $nets) {
    if (-not $byNetwork.ContainsKey($n)) { $byNetwork[$n] = [System.Collections.Generic.List[object]]::new() }
    $byNetwork[$n].Add($c)
  }
}
foreach ($n in $byNetwork.Keys) {
  $openWa = @($byNetwork[$n] | Where-Object { $_.Project -in $openWaProjects } | ForEach-Object Name)
  $others = @($byNetwork[$n] | Where-Object { $_.Project -notin $openWaProjects } | ForEach-Object Name)
  if ($openWa -and $others) { $findings.Add("شبكة مشتركة مع OpenWA: الشبكة $n تجمع $($openWa -join '، ') مع $($others -join '، ')") }
  elseif ($n -eq 'host' -and $others) { $findings.Add("شبكة المضيف: $($others -join '، ') تعمل على شبكة المضيف نفسها، فتصل كل منفذ مفتوح عليه ومنه OpenWA") }
}
$openWaSources = @{}
foreach ($m in $mountRows) { if (Test-OpenWa $m.Name) { $openWaSources[$m.Source] = $m.Name } }
foreach ($m in $mountRows) {
  if (Test-OpenWa $m.Name) { continue }
  if ($openWaSources.ContainsKey($m.Source)) { $findings.Add("مجلد مشترك مع OpenWA: $($m.Name) و$($openWaSources[$m.Source]) يركّبان $($m.Source)") }
  if ($m.Source -match 'docker\.sock$') { $findings.Add("مقبس Docker: $($m.Name) يركّب $($m.Source)، فيتحكم في كل حاويات المضيف ومنها OpenWA") }
}

# 3: ports on every address
foreach ($c in $containers.Values) {
  if (-not (Test-PublicPorts $c.Ports)) { continue }
  if ($c.Project -in $openWaProjects) { $findings.Add("منفذ OpenWA مفتوح لكل العناوين: $($c.Name) ($($c.Ports))") }
  else { $notes.Add("منفذ مفتوح لكل العناوين: $($c.Name) [$($c.State)] ($($c.Ports))") }
}

Write-Host "`n=== RA-OP-02: الحزمة القديمة على $Server (قراءة فقط)" -ForegroundColor Cyan
Write-Host "قورنت $($prod.Count) قيمة من إعداد الإنتاج و$($envRows.Count) قيمة من $($containers.Count) حاوية. مشاريع OpenWA: $($openWaProjects -join '، ')."
Write-Host 'لا تُقارن هنا القيم المحفوظة في ملفات داخل الحاويات، ولا القيم الأقصر من 16 حرفًا.'
foreach ($n in $notes) { Write-Host "- $n" }
if ($findings.Count) {
  Write-Host "`nما وُجد ($($findings.Count)):" -ForegroundColor Yellow
  foreach ($f in $findings) { Write-Host "- $f" -ForegroundColor Yellow }
  exit 3
}
Write-Host "`nلا سر مشترك مع الإنتاج ولا مع OpenWA، ولا شبكة ولا مجلد مشترك معه." -ForegroundColor Green
exit 0
