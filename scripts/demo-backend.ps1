param(
  [Parameter(Mandatory = $true)]
  [string]$ApiRepoPath,

  [int]$Port = 3100,

  [switch]$SkipInstall,

  [switch]$SkipDatabaseSetup
)

$ErrorActionPreference = "Stop"

$resolvedRepo = (Resolve-Path -LiteralPath $ApiRepoPath).Path
$packageJson = Join-Path $resolvedRepo "package.json"

if (-not (Test-Path -LiteralPath $packageJson)) {
  throw "package.json was not found in $resolvedRepo"
}

Push-Location $resolvedRepo

$serverProcess = $null
$stdoutLog = Join-Path $env:TEMP "webhook-event-api-demo.stdout.log"
$stderrLog = Join-Path $env:TEMP "webhook-event-api-demo.stderr.log"

try {
  $env:NODE_OPTIONS = "--use-system-ca"
  $env:DATABASE_URL = "file:./dev.db"
  $env:API_KEY = "local-demo-api-key"
  $env:NODE_ENV = "test"
  $env:PORT = $Port.ToString()

  if (-not $SkipInstall) {
    npm ci
    if ($LASTEXITCODE -ne 0) { throw "npm ci failed" }
  }

  npx prisma generate
  if ($LASTEXITCODE -ne 0) { throw "Prisma Client generation failed" }

  if (-not $SkipDatabaseSetup) {
    npx prisma migrate deploy
    if ($LASTEXITCODE -ne 0) {
      throw "Prisma migration failed. See DEMO_BACKEND_WORKFLOW.md."
    }
  }

  npm run lint
  if ($LASTEXITCODE -ne 0) { throw "Lint failed" }

  npm run build
  if ($LASTEXITCODE -ne 0) { throw "Build failed" }

  npm test -- --runInBand
  if ($LASTEXITCODE -ne 0) { throw "Unit tests failed" }

  npm run test:e2e -- --runInBand
  if ($LASTEXITCODE -ne 0) { throw "E2E tests failed" }

  $env:NODE_ENV = "production"
  $serverProcess = Start-Process `
    -FilePath "npm.cmd" `
    -ArgumentList "run", "start:prod" `
    -WorkingDirectory $resolvedRepo `
    -WindowStyle Hidden `
    -RedirectStandardOutput $stdoutLog `
    -RedirectStandardError $stderrLog `
    -PassThru

  $baseUrl = "http://127.0.0.1:$Port"
  $ready = $false

  for ($attempt = 0; $attempt -lt 30; $attempt++) {
    Start-Sleep -Milliseconds 500

    try {
      $root = Invoke-WebRequest -Uri "$baseUrl/" -UseBasicParsing -TimeoutSec 2
      $ready = $true
      break
    } catch {
      # Continue waiting for Nest to bind the port.
    }
  }

  if (-not $ready) {
    throw "The backend did not become ready at $baseUrl"
  }

  $health = Invoke-RestMethod -Uri "$baseUrl/api/v1/health"
  $body = @{
    source = "demo-workflow"
    eventType = "workflow.verified"
    payload = '{"message":"demo event"}'
  } | ConvertTo-Json

  $created = Invoke-RestMethod `
    -Method Post `
    -Uri "$baseUrl/api/v1/events" `
    -ContentType "application/json" `
    -Body $body

  $eventId = $created.data.id
  $listed = Invoke-RestMethod -Uri "$baseUrl/api/v1/events?source=demo-workflow"
  $detail = Invoke-RestMethod -Uri "$baseUrl/api/v1/events/$eventId"
  $processed = Invoke-RestMethod `
    -Method Patch `
    -Uri "$baseUrl/api/v1/events/$eventId/processed"
  $summary = Invoke-RestMethod -Uri "$baseUrl/api/v1/events/summary"
  $deleted = Invoke-RestMethod `
    -Method Delete `
    -Uri "$baseUrl/api/v1/events/$eventId"

  [pscustomobject]@{
    Root = $root.Content
    Health = $health.status
    CreatedEventId = $eventId
    MatchingEvents = $listed.data.Count
    DetailVerified = $detail.data.id -eq $eventId
    Processed = $processed.data.processed
    TotalEventsBeforeCleanup = $summary.data.totalEvents
    Deleted = $deleted.data.id -eq $eventId
  } | Format-List
} finally {
  if ($serverProcess) {
    taskkill /PID $serverProcess.Id /T /F 2>$null | Out-Null
  }

  Pop-Location
}

