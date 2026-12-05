# Reseeds the isolated walk database and starts its API on -port (3116).
# Called by walks.ps1; safe to run alone. Needs Docker Desktop (container
# aarast-db) and scripts/walks/walk-pass.txt (the demo password, git-ignored).
# PowerShell 7.2+ only, as walks.ps1 says why.
param([int]$port = 3116)
#Requires -Version 7.2
$S = $PSScriptRoot
$dbName = 'aarast_walks_20261101'
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..\..\backend')

# Docker holds the database; say so instead of failing three steps later.
docker info 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Docker Desktop مطفأ: شغّله وانتظر حتى يصير aarast-db صحيًا، ثم أعد التشغيل' }

# A port of its own: nothing else in this machine answers for this API.
$taken = Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue
if ($taken) { throw "port $port is taken" }

# A database of its own: the owner's local demo data stays as it is. The
# drop is forced because the last API may still hold a connection.
$line = (Get-Content .env | Select-String '^DATABASE_URL=').Line
$url = ($line -replace '^DATABASE_URL=', '').Trim('"')
$uri = [Uri]$url
$user = $uri.UserInfo.Split(':')[0]
docker exec aarast-db psql -U $user -d postgres -c "DROP DATABASE IF EXISTS $dbName WITH (FORCE)" 2>&1 | Out-Null
docker exec aarast-db psql -U $user -d postgres -c "CREATE DATABASE $dbName" 2>&1 | Select-Object -Last 1
$env:DATABASE_URL = $url.Replace($uri.AbsolutePath, "/$dbName")

# The seed and the walks both count today in Sana'a (D11), whatever zone
# this machine is set to (owner_walk.dart mahrRestDay).
$env:DEMO_SEED_TODAY = [DateTime]::UtcNow.AddHours(3).ToString('yyyy-MM-dd')
$env:DEMO_PASSWORD = (Get-Content (Join-Path $S 'walk-pass.txt') -Raw).Trim()
npx prisma migrate deploy 2>&1 | Select-Object -Last 1
if ($LASTEXITCODE -ne 0) { throw 'Walk database migration failed.' }
npx ts-node prisma/demo-seed.ts 2>&1 | Select-Object -Last 1
if ($LASTEXITCODE -ne 0) { throw 'Walk database seed failed.' }
$env:AUTH_OTP_MODE = 'dev'
$env:AUTH_DEV_OTP_CODE = '123456'
$env:NODE_ENV = 'development'
# Exercise reminder links on every run, independently of the hourly cron.
# Use the notification owner's real service against this isolated fixture DB.
@'
const db = new URL(process.env.DATABASE_URL);
if (!['localhost', '127.0.0.1'].includes(db.hostname) ||
    db.pathname !== '/aarast_walks_20261101') {
  throw new Error('Reminder setup requires the isolated local walk database');
}
const { NestFactory } = require('@nestjs/core');
const { AppModule } = require('./src/app.module');
const { NotificationsService } = require('./src/notifications/notifications.service');
(async () => {
  const app = await NestFactory.createApplicationContext(AppModule, { logger: false });
  try {
    const count = await app.get(NotificationsService).generateDueNotifications();
    if (count == null) throw new Error('Reminder generation did not acquire its lock');
    console.log('Walk reminders generated: ' + count);
  } finally {
    await app.close();
  }
})().catch((error) => { console.error('Walk reminder setup failed: ' + (error && error.name ? error.name : 'unknown')); process.exitCode = 1; });
'@ | node --env-file=.env -r ts-node/register -r tsconfig-paths/register -
if ($LASTEXITCODE -ne 0) { throw 'Walk reminder setup failed.' }
$ids = (node (Join-Path $S 'sweep-ids.cjs') 2>&1 | Select-Object -Last 1).ToString()
if ($LASTEXITCODE -ne 0) { throw 'Walk route fixture lookup failed.' }
[IO.File]::WriteAllText((Join-Path $S 'sweep-ids.txt'), $ids)
"ids keys: " + (($ids -split ',' | ForEach-Object { ($_ -split '=')[0] }) -join ' ')
# The bride's sweep walks the same routes in her plan. A seed that lacks
# one of her ids fails only her sweep (it says so), not the other walks.
$brideIds = (node (Join-Path $S 'sweep-ids.cjs') 777000102 2>&1 | Select-Object -Last 1).ToString()
if ($LASTEXITCODE -ne 0) { "bride ids missing: $brideIds"; $brideIds = '' }
[IO.File]::WriteAllText((Join-Path $S 'sweep-ids-bride.txt'), $brideIds)

$env:PORT = "$port"
$env:AUTH_OTP_MODE = 'dev'
$env:AUTH_DEV_OTP_CODE = '123456'
$env:NODE_ENV = 'development'
$apiEntry = (Resolve-Path 'src/main.ts').Path
$api = Start-Process -PassThru -WindowStyle Hidden -FilePath node -ArgumentList '--env-file=.env', '-r', 'ts-node/register', '-r', 'tsconfig-paths/register', ('"{0}"' -f $apiEntry) -RedirectStandardOutput (Join-Path $S 'api.log') -RedirectStandardError (Join-Path $S 'api.err')
"api pid: $($api.Id)"
for ($i = 0; $i -lt 60; $i++) {
  if ($api.HasExited) { throw "api exited: $(Get-Content (Join-Path $S 'api.err') -Tail 4)" }
  try { Invoke-WebRequest -UseBasicParsing -TimeoutSec 3 "http://127.0.0.1:$port/live" | Out-Null; 'api up'; break } catch { Start-Sleep -Seconds 3 }
}

# Proof, not hope: the process on this port is the one just started, and it holds the isolated database.
$owner = (Get-NetTCPConnection -State Listen -LocalPort $port).OwningProcess | Select-Object -First 1
"port owner: $owner (expected $($api.Id))"
Invoke-WebRequest -UseBasicParsing -TimeoutSec 5 "http://127.0.0.1:$port/ready" -ErrorAction SilentlyContinue | Out-Null
docker exec aarast-db psql -U $user -d postgres -tAc "SELECT datname, count(*) FROM pg_stat_activity WHERE datname IN ('$dbName','aarast_dev') GROUP BY 1"
