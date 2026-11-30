# Helpers for the migration rehearsal. Dot-source it: . "<scratchpad>/rehearsal/lib.ps1"
# Copy of the file the run used. Differences from it: the two absolute
# scratchpad paths are written <scratchpad> here, and the migrator URL's host
# reads REHEARSAL_BIND (the run wrote the IPv4 loopback address literally).
$ErrorActionPreference = 'Stop'
$Rh = '<scratchpad>/rehearsal'
$Wt = '<scratchpad>/wt-rehearsal'
$EnvFile = "$Rh/rehearsal.env"
$ComposeFile = "$Rh/compose.rehearsal.yml"
$RhEnv = @{}
Get-Content $EnvFile | Where-Object { $_ -match '^[A-Z_]+=' } | ForEach-Object {
  $k, $v = $_ -split '=', 2; $RhEnv[$k] = $v
}

function Invoke-Dc { docker compose --env-file $EnvFile -f $ComposeFile @args }

function Get-RolePassword([string]$Role) {
  switch ($Role) {
    'owner'    { return @($RhEnv.POSTGRES_OWNER_USER, $RhEnv.POSTGRES_OWNER_PASSWORD) }
    'migrator' { return @($RhEnv.AARAST_DB_MIGRATOR_USER, $RhEnv.AARAST_DB_MIGRATOR_PASSWORD) }
    'runtime'  { return @($RhEnv.AARAST_DB_RUNTIME_USER, $RhEnv.AARAST_DB_RUNTIME_PASSWORD) }
  }
  throw "unknown role $Role"
}

# Runs SQL (string or file inside $Rh) as one of the three roles, over TCP with
# the role's password, inside the postgres container. Returns psql's output.
function Invoke-Psql {
  param([string]$Role, [string]$Sql, [string]$File, [string]$Db = $RhEnv.POSTGRES_DB, [switch]$Tuples, [switch]$NoStop)
  $user, $pw = Get-RolePassword $Role
  $flags = @('-h', 'localhost', '-U', $user, '-d', $Db, '-X', '-q')
  if (-not $NoStop) { $flags += @('-v', 'ON_ERROR_STOP=1') }
  if ($Tuples) { $flags += @('-tA') }
  if ($File) {
    Get-Content -Raw $File | docker compose --env-file $EnvFile -f $ComposeFile exec -T -e "PGPASSWORD=$pw" postgres psql @flags -f - 2>&1
  } else {
    $Sql | docker compose --env-file $EnvFile -f $ComposeFile exec -T -e "PGPASSWORD=$pw" postgres psql @flags -f - 2>&1
  }
}

function Get-MigratorUrl([string]$Db = $RhEnv.POSTGRES_DB) {
  "postgresql://$($RhEnv.AARAST_DB_MIGRATOR_USER):$($RhEnv.AARAST_DB_MIGRATOR_PASSWORD)@$($RhEnv.REHEARSAL_BIND):$($RhEnv.REHEARSAL_PORT)/$Db`?schema=public"
}

# The migrate service of deploy/aws/compose.yml: identity check, then
# `prisma migrate deploy`, as the migrator role, from the worktree's backend.
function Invoke-Migrate([string]$Db = $RhEnv.POSTGRES_DB) {
  $env:DATABASE_URL = Get-MigratorUrl $Db
  $env:AARAST_DB_EXPECTED_ROLE = $RhEnv.AARAST_DB_MIGRATOR_USER
  $env:POSTGRES_DB = $Db
  Push-Location "$Wt/backend"
  try {
    $out = & node scripts/prod/assert-database-identity.cjs 2>&1
    $out
    if ($LASTEXITCODE -ne 0) { "identity exit $LASTEXITCODE"; return }
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $out = & node node_modules/prisma/build/index.js migrate deploy 2>&1
    $code = $LASTEXITCODE
    $sw.Stop()
    $out
    "migrate deploy exit=$code wall_ms=$($sw.ElapsedMilliseconds)"
  } finally {
    Pop-Location
    Remove-Item Env:DATABASE_URL, Env:AARAST_DB_EXPECTED_ROLE, Env:POSTGRES_DB -ErrorAction SilentlyContinue
  }
}
