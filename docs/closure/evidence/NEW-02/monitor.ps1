param([string]$outDir = 'D:\projects\aarast\scripts\walks\out', [string]$apiLog = 'D:\projects\aarast\scripts\walks\api.log', [string]$here = $PSScriptRoot)
# Watches the walk run: stamps each WALK line with the wall clock, records
# power source, user idle time, lock screen, the app's CPU, and on a stall the
# last API requests. Reads only; writes into the scratchpad.
$ErrorActionPreference = 'Continue'
Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class IdleInfo {
  [StructLayout(LayoutKind.Sequential)] struct LASTINPUTINFO { public uint cbSize; public uint dwTime; }
  [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref LASTINPUTINFO plii);
  public static uint Seconds() {
    var i = new LASTINPUTINFO(); i.cbSize = (uint)Marshal.SizeOf(i);
    GetLastInputInfo(ref i);
    return ((uint)Environment.TickCount - i.dwTime) / 1000;
  }
}
'@
$start = Get-Date
$walkFile = Join-Path $here 'walklines.txt'
$statusFile = Join-Path $here 'status.txt'
$stallFile = Join-Path $here 'stalls.txt'
$stopFile = Join-Path $here 'stop.flag'
$seen = @{}
$lastWalkLine = Get-Date
$lastStatus = [datetime]::MinValue
$lastStallShot = [datetime]::MinValue
$prevCpu = $null
$pattern = '^WALK |All tests passed|Some tests failed|Build process failed|expectingFrame|TimeoutException|timed out|Test failed|EXCEPTION CAUGHT'
"monitor start $($start.ToString('yyyy-MM-dd HH:mm:ss'))" | Add-Content $statusFile
while (-not (Test-Path $stopFile) -and ((Get-Date) - $start).TotalHours -lt 4) {
  $now = Get-Date
  foreach ($log in Get-ChildItem $outDir -Filter '*.log' -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $start }) {
    $lines = @(Get-Content $log.FullName -Encoding utf8 -ErrorAction SilentlyContinue)
    $from = if ($seen.ContainsKey($log.Name)) { $seen[$log.Name] } else { 0 }
    if ($lines.Count -gt $from) {
      for ($i = $from; $i -lt $lines.Count; $i++) {
        $l = $lines[$i]
        if ($l -match $pattern -and $l -notmatch 'DEMO_PASSWORD|dart-define') {
          $t = $l.Substring(0, [Math]::Min(220, $l.Length))
          "$($now.ToString('HH:mm:ss')) [$($log.BaseName)] $t" | Add-Content $walkFile
          if ($l -match '^WALK ') { $lastWalkLine = $now }
        }
      }
      $seen[$log.Name] = $lines.Count
    }
  }
  if (($now - $lastStatus).TotalSeconds -ge 30) {
    $lastStatus = $now
    $bat = (Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue | Select-Object -First 1)
    $power = if ($bat) { "bat=$($bat.BatteryStatus) charge=$($bat.EstimatedChargeRemaining)" } else { 'bat=none' }
    $idle = [IdleInfo]::Seconds()
    $locked = [bool](Get-Process LogonUI -ErrorAction SilentlyContinue)
    $app = Get-Process aarast_mobile -ErrorAction SilentlyContinue | Select-Object -First 1
    $cpu = if ($app) { [Math]::Round($app.TotalProcessorTime.TotalSeconds, 1) } else { $null }
    $cpuDelta = if ($null -ne $cpu -and $null -ne $prevCpu) { [Math]::Round($cpu - $prevCpu, 1) } else { '' }
    $prevCpu = $cpu
    $ws = if ($app) { [Math]::Round($app.WorkingSet64 / 1MB) } else { '' }
    $apiLines = if (Test-Path $apiLog) { (Get-Content $apiLog -ErrorAction SilentlyContinue | Measure-Object -Line).Lines } else { 0 }
    $sinceWalk = [Math]::Round(($now - $lastWalkLine).TotalSeconds)
    "$($now.ToString('HH:mm:ss')) $power idle=${idle}s locked=$locked app=$([bool]$app) cpu=$cpu dcpu30s=$cpuDelta wsMB=$ws apiLines=$apiLines sinceWalkLine=${sinceWalk}s" | Add-Content $statusFile
    if ($app -and $sinceWalk -ge 120 -and ($now - $lastStallShot).TotalSeconds -ge 300) {
      $lastStallShot = $now
      "=== STALL snapshot $($now.ToString('yyyy-MM-dd HH:mm:ss')) sinceWalkLine=${sinceWalk}s cpu=$cpu dcpu30s=$cpuDelta idle=${idle}s locked=$locked $power" | Add-Content $stallFile
      "--- last WALK lines" | Add-Content $stallFile
      Get-Content $walkFile -Tail 4 -ErrorAction SilentlyContinue | Add-Content $stallFile
      "--- api.log tail" | Add-Content $stallFile
      Get-Content $apiLog -Tail 15 -ErrorAction SilentlyContinue | ForEach-Object { $_.Substring(0, [Math]::Min(200, $_.Length)) } | Add-Content $stallFile
      "--- processes" | Add-Content $stallFile
      Get-Process aarast_mobile, flutter_tester, dart -ErrorAction SilentlyContinue | ForEach-Object { "$($_.ProcessName) pid=$($_.Id) cpu=$([Math]::Round($_.TotalProcessorTime.TotalSeconds,1)) threads=$($_.Threads.Count) resp=$($_.Responding)" } | Add-Content $stallFile
      "--- kernel-power last 5" | Add-Content $stallFile
      Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-Kernel-Power'; StartTime=$start} -MaxEvents 5 -ErrorAction SilentlyContinue | ForEach-Object { "$($_.TimeCreated.ToString('HH:mm:ss')) $($_.Id) $(($_.Message -replace '\s+',' ').Substring(0, [Math]::Min(120, ($_.Message -replace '\s+',' ').Length)))" } | Add-Content $stallFile
    }
  }
  Start-Sleep -Seconds 5
}
"monitor stop $((Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))" | Add-Content $statusFile
