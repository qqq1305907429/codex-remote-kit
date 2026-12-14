<#
.SYNOPSIS
    Parse-checks and functionally tests every PowerShell script in this repository.

.DESCRIPTION
    Uses the PowerShell language parser to verify that all .ps1 files
    parse without errors, then actually runs the agent-status scripts
    (write/read round-trip) and the diagnostic script, validating the
    JSON they produce. Runs on Windows CI; exits non-zero on failure.
#>
[CmdletBinding()]
param(
    [string]$Root = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
$failed = $false

$scripts = Get-ChildItem -Path $Root -Recurse -Filter '*.ps1'
foreach ($script in $scripts) {
    $tokens = $null
    $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile(
        $script.FullName, [ref]$tokens, [ref]$errors)
    if ($errors -and $errors.Count -gt 0) {
        $failed = $true
        Write-Host ("FAIL " + $script.FullName)
        foreach ($e in $errors) {
            Write-Host ("  line " + $e.Extent.StartLineNumber + ": " + $e.Message)
        }
    } else {
        Write-Host ("OK   " + $script.FullName)
    }
}

# Validate the example status file against the documented shape.
$examplePath = Join-Path $Root 'examples\agent-status.example.json'
$example = Get-Content -Path $examplePath -Raw | ConvertFrom-Json
foreach ($field in @('schema_version','agent','state','updated_at')) {
    if (-not $example.PSObject.Properties[$field]) {
        $failed = $true
        Write-Host ("FAIL example JSON missing field: " + $field)
    }
}
if (@('idle','working','waiting','done','error') -notcontains $example.state) {
    $failed = $true
    Write-Host 'FAIL example JSON has an invalid state value'
}

# Functional test: write a status file into a folder that does not exist
# yet, read it back, and check the fields survive the round-trip.
$tmpRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('codex-remote-kit-test-' + [guid]::NewGuid().ToString('N'))
$statusPath = Join-Path $tmpRoot 'nested\agent-status.json'
try {
    & (Join-Path $Root 'scripts\Write-AgentStatus.ps1') -Agent 'ci-test' -State 'working' -Task 'round-trip test' -Path $statusPath | Out-Null
    if (-not (Test-Path $statusPath)) { throw 'status file was not created' }
    $roundTrip = Get-Content -Path $statusPath -Raw | ConvertFrom-Json
    if ($roundTrip.agent -ne 'ci-test' -or $roundTrip.state -ne 'working' -or $roundTrip.task -ne 'round-trip test') {
        throw 'round-trip fields do not match what was written'
    }
    $readOut = & (Join-Path $Root 'scripts\Read-AgentStatus.ps1') -Path $statusPath 6>&1 | Out-String
    if ($readOut -notmatch 'ci-test') { throw 'Read-AgentStatus output does not mention the agent' }
    Write-Host 'OK   agent-status write/read round-trip'
} catch {
    $failed = $true
    Write-Host ("FAIL agent-status round-trip: " + $_.Exception.Message)
}

# Functional test: run the diagnostic end-to-end (it is read-only) and
# validate the JSON summary shape. Missing tools on the runner are fine;
# the script must still complete and emit well-formed JSON.
$reportPath = Join-Path $tmpRoot 'diagnostic.txt'
$jsonPath = Join-Path $tmpRoot 'diagnostic.json'
try {
    & (Join-Path $Root 'scripts\Test-CodexRemote.ps1') -ReportPath $reportPath -JsonPath $jsonPath -NoPause | Out-Null
    $diag = Get-Content -Path $jsonPath -Raw | ConvertFrom-Json
    foreach ($field in @('generated_at','computer','codex','gemini','openssh','tailscale')) {
        if (-not $diag.PSObject.Properties[$field]) { throw ("diagnostic JSON missing field: " + $field) }
    }
    [void][datetime]::Parse($diag.generated_at)
    Write-Host 'OK   diagnostic script runs and emits valid JSON'
} catch {
    $failed = $true
    Write-Host ("FAIL diagnostic script: " + $_.Exception.Message)
}

if (Test-Path $tmpRoot) { Remove-Item -Path $tmpRoot -Recurse -Force -ErrorAction SilentlyContinue }

if ($failed) { exit 1 }
Write-Host 'All checks passed.'
# Explicit success exit: the diagnostic run above may leave $LASTEXITCODE
# non-zero (a probed tool exiting non-zero), and CI shells propagate it.
exit 0
