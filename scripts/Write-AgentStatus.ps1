<#
.SYNOPSIS
    Writes agent-status.json describing what a coding agent is doing.

.DESCRIPTION
    Produces a small, stable JSON file that desk displays, phone
    widgets, and other local tools can poll. See
    docs/agent-status-format.md for the format specification.

.PARAMETER Agent
    Agent identifier, e.g. codex, gemini, claude.

.PARAMETER State
    One of: idle, working, waiting, done, error.

.PARAMETER Task
    Short human-readable description of the current task.

.PARAMETER Detail
    Optional longer detail line.

.PARAMETER Path
    Output path. Defaults to .\agent-status.json in the current folder.

.EXAMPLE
    .\Write-AgentStatus.ps1 -Agent codex -State working -Task "Refactoring parser"

.EXAMPLE
    .\Write-AgentStatus.ps1 -Agent codex -State done -Task "Parser refactor" -Detail "All tests pass"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Agent,

    [Parameter(Mandatory = $true)]
    [ValidateSet('idle','working','waiting','done','error')]
    [string]$State,

    [string]$Task = '',
    [string]$Detail = '',
    [string]$Path = (Join-Path (Get-Location) 'agent-status.json')
)

$ErrorActionPreference = 'Stop'

$status = [ordered]@{
    schema_version = 1
    agent          = $Agent
    state          = $State
    task           = $Task
    detail         = $Detail
    host           = $env:COMPUTERNAME
    updated_at     = (Get-Date).ToUniversalTime().ToString('o')
}

$json = $status | ConvertTo-Json -Depth 3

# Write atomically: temp file in the same folder, then replace.
$folder = Split-Path -Parent $Path
if (-not $folder) { $folder = '.' }
if (-not (Test-Path $folder)) {
    New-Item -ItemType Directory -Path $folder -Force | Out-Null
}
$tmp = Join-Path $folder ('.agent-status.' + [guid]::NewGuid().ToString('N') + '.tmp')
$json | Out-File -FilePath $tmp -Encoding UTF8
Move-Item -Path $tmp -Destination $Path -Force

Write-Host ("Wrote " + $Path)
Write-Host $json
