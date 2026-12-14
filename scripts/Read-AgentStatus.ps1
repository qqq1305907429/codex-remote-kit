<#
.SYNOPSIS
    Reads and displays agent-status.json, flagging stale status.

.PARAMETER Path
    Status file path. Defaults to .\agent-status.json in the current folder.

.PARAMETER StaleAfterMinutes
    Minutes after which a "working" status is considered stale. Default 30.

.EXAMPLE
    .\Read-AgentStatus.ps1

.EXAMPLE
    .\Read-AgentStatus.ps1 -Path C:\agent\agent-status.json -StaleAfterMinutes 10
#>
[CmdletBinding()]
param(
    [string]$Path = (Join-Path (Get-Location) 'agent-status.json'),
    [int]$StaleAfterMinutes = 30
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $Path)) {
    Write-Host ("No status file at " + $Path)
    Write-Host 'Write one with Write-AgentStatus.ps1 first.'
    exit 1
}

$raw = Get-Content -Path $Path -Raw
try {
    $status = $raw | ConvertFrom-Json
} catch {
    Write-Host 'Status file is not valid JSON:'
    Write-Host $raw
    exit 1
}

Write-Host ("Agent : " + $status.agent)
Write-Host ("State : " + $status.state)
if ($status.task)   { Write-Host ("Task  : " + $status.task) }
if ($status.detail) { Write-Host ("Detail: " + $status.detail) }
if ($status.host)   { Write-Host ("Host  : " + $status.host) }

$updated = $null
try { $updated = [datetime]::Parse($status.updated_at).ToUniversalTime() } catch {}
if ($updated) {
    $age = (Get-Date).ToUniversalTime() - $updated
    if ($age.TotalMinutes -lt 0) {
        Write-Host ("Updated: " + $status.updated_at + " (timestamp is in the future - check the writer's clock)")
    } else {
        $ageText = '{0:0} min ago' -f $age.TotalMinutes
        if ($age.TotalMinutes -lt 1) { $ageText = 'just now' }
        Write-Host ("Updated: " + $status.updated_at + " (" + $ageText + ")")
        if ($status.state -eq 'working' -and $age.TotalMinutes -gt $StaleAfterMinutes) {
            Write-Host ("WARNING: status says 'working' but is older than " + $StaleAfterMinutes + " minutes - the agent may have stopped without updating it.")
        }
    }
} else {
    Write-Host ("Updated: " + $status.updated_at + " (could not parse timestamp)")
}
