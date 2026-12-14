<#
.SYNOPSIS
    Parse-checks every PowerShell script in this repository.

.DESCRIPTION
    Uses the PowerShell language parser to verify that all .ps1 files
    parse without errors. Runs on Windows CI; exits non-zero on failure.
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

if ($failed) { exit 1 }
Write-Host 'All checks passed.'
