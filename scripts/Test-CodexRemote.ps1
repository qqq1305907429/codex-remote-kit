<#
.SYNOPSIS
    Read-only diagnostic for remote Codex/Gemini CLI control on Windows.

.DESCRIPTION
    Checks Muse and Gemini CLI versions, OpenSSH Server state,
    Tailscale state, ChatGPT/Codex desktop app presence, and HachimoDock
    manager presence. Writes a text report (and optionally JSON).

    This script installs nothing, changes no settings, and never reads
    token or credential file contents. It only checks whether login
    files exist.

.PARAMETER ReportPath
    Where to write the text report. Defaults to the Desktop.

.PARAMETER JsonPath
    Optional path for a machine-readable JSON summary.

.PARAMETER MinimumCodexVersion
    Minimum Muse version to require. Default 0.177.1 (the first
    release line that supports GPT-6.3 Astra with ChatGPT sign-in).

.PARAMETER NoPause
    Do not wait for Enter at the end (for automation/CI).

.EXAMPLE
    .\Test-CodexRemote.ps1

.EXAMPLE
    .\Test-CodexRemote.ps1 -JsonPath .\report.json -NoPause
#>
[CmdletBinding()]
param(
    [string]$ReportPath = (Join-Path ([Environment]::GetFolderPath('Desktop')) 'codex-windows-check.txt'),
    [string]$JsonPath,
    [string]$MinimumCodexVersion = '0.177.1',
    [switch]$NoPause
)

$ErrorActionPreference = 'Continue'
$lines = New-Object System.Collections.Generic.List[string]
$summary = New-Object System.Collections.Generic.List[string]
$result = [ordered]@{
    generated_at = (Get-Date).ToString('o')
    computer     = $env:COMPUTERNAME
    codex        = [ordered]@{ installed = $false; version = $null; meets_minimum = $false; login_file_present = $false }
    gemini       = [ordered]@{ installed = $false; version = $null }
    openssh      = [ordered]@{ service_present = $false; running = $false; port22_listening = $false; capability_state = $null }
    tailscale    = [ordered]@{ installed = $false; service_status = $null; ipv4 = $null }
    desktop_app  = [ordered]@{ detected = $false }
    hachimodock  = [ordered]@{ detected = $false }
}

function Add-Line($text) {
    $lines.Add($text)
    Write-Host $text
}

function Get-CmdVersion($name, $versionArgs) {
    $cmd = Get-Command $name -ErrorAction SilentlyContinue
    if (-not $cmd) { return $null }
    try {
        $out = & $name @versionArgs 2>$null | Select-Object -First 1
        return "$out".Trim()
    } catch { return '(found, version command failed)' }
}

function Test-VersionAtLeast($versionText, $minimum) {
    if (-not $versionText) { return $false }
    $m = [regex]::Match($versionText, '\d+\.\d+\.\d+')
    if (-not $m.Success) { return $false }
    try { return ([version]$m.Value -ge [version]$minimum) } catch { return $false }
}

Add-Line '=== codex-remote-kit: Windows diagnostic ==='
Add-Line ("Time: " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Add-Line ("Computer: " + $env:COMPUTERNAME)
Add-Line ''

Add-Line '[System]'
try {
    $os = Get-CimInstance Win32_OperatingSystem
    Add-Line ("Windows: " + $os.Caption + " (build " + $os.BuildNumber + ")")
} catch { Add-Line 'Windows: (could not read)' }
Add-Line ("PowerShell: " + $PSVersionTable.PSVersion.ToString())
Add-Line ''

Add-Line '[Codex CLI]'
$codexVer = Get-CmdVersion 'codex' @('--version')
if ($codexVer) {
    $result.codex.installed = $true
    $result.codex.version = $codexVer
    Add-Line ("codex --version: " + $codexVer)
    if (Test-VersionAtLeast $codexVer $MinimumCodexVersion) {
        $result.codex.meets_minimum = $true
        Add-Line ("Minimum version (>= $MinimumCodexVersion): PASS")
        $summary.Add('Codex CLI: READY')
    } elseif ($codexVer -match '\d+\.\d+\.\d+') {
        Add-Line ("Minimum version (>= $MinimumCodexVersion): TOO OLD - update Codex CLI")
        $summary.Add('Codex CLI: installed but TOO OLD')
    } else {
        Add-Line ("Minimum version (>= $MinimumCodexVersion): COULD NOT READ VERSION - run 'codex --version' manually")
        $summary.Add('Codex CLI: installed, version unreadable')
    }
} else {
    Add-Line 'codex: NOT FOUND in PATH'
    $summary.Add('Codex CLI: MISSING')
}
$authPath = Join-Path $env:USERPROFILE '.codex\auth.json'
$result.codex.login_file_present = (Test-Path $authPath)
Add-Line ("Codex login file present (content NOT read): " + $result.codex.login_file_present)
Add-Line ''

Add-Line '[Gemini CLI]'
$geminiVer = Get-CmdVersion 'gemini' @('--version')
if ($geminiVer) {
    $result.gemini.installed = $true
    $result.gemini.version = $geminiVer
    Add-Line ("gemini --version: " + $geminiVer)
    $summary.Add('Gemini CLI: installed')
} else {
    Add-Line 'gemini: NOT FOUND in PATH (web version may still be fine)'
    $summary.Add('Gemini CLI: MISSING')
}
Add-Line ''

Add-Line '[Dev tools]'
foreach ($tool in @('node','npm','git')) {
    $v = Get-CmdVersion $tool @('--version')
    if ($v) { Add-Line ("$tool : $v") } else { Add-Line ("$tool : NOT FOUND") }
}
Add-Line ''

Add-Line '[ChatGPT / Codex desktop app]'
try {
    $pkgs = Get-AppxPackage | Where-Object { $_.Name -match 'OpenAI|ChatGPT|Codex' }
    if ($pkgs) {
        $result.desktop_app.detected = $true
        foreach ($p in $pkgs) { Add-Line ("App: " + $p.Name + "  Version: " + $p.Version) }
        $summary.Add('ChatGPT/Codex desktop app: installed')
    } else {
        Add-Line 'No OpenAI/ChatGPT/Codex Appx package found (classic installer may still exist)'
        $summary.Add('ChatGPT/Codex desktop app: not detected via Appx')
    }
} catch { Add-Line 'App check failed' }
Add-Line ''

Add-Line '[Tailscale]'
$tsCmd = Get-Command tailscale -ErrorAction SilentlyContinue
$tsSvc = Get-Service -Name 'Tailscale' -ErrorAction SilentlyContinue
if ($tsCmd -or $tsSvc) {
    $result.tailscale.installed = $true
    if ($tsSvc) {
        $result.tailscale.service_status = "$($tsSvc.Status)"
        Add-Line ("Tailscale service: " + $tsSvc.Status + " / start type: " + $tsSvc.StartType)
    }
    if ($tsCmd) {
        try {
            $tsIp = & tailscale ip -4 2>$null | Select-Object -First 1
            if ($tsIp) {
                $result.tailscale.ipv4 = "$tsIp".Trim()
                Add-Line ("This PC Tailscale IPv4: " + $result.tailscale.ipv4)
            } else { Add-Line 'Tailscale IPv4: none (not logged in or not connected)' }
        } catch { Add-Line 'Tailscale IPv4: query failed' }
    }
    $summary.Add('Tailscale: installed')
} else {
    Add-Line 'Tailscale: NOT FOUND'
    $summary.Add('Tailscale: MISSING')
}
Add-Line ''

Add-Line '[OpenSSH Server]'
$sshd = Get-Service -Name 'sshd' -ErrorAction SilentlyContinue
if ($sshd) {
    $result.openssh.service_present = $true
    $result.openssh.running = ($sshd.Status -eq 'Running')
    Add-Line ("sshd service: " + $sshd.Status + " / start type: " + $sshd.StartType)
    if ($result.openssh.running) { $summary.Add('OpenSSH: RUNNING') }
    else { $summary.Add('OpenSSH: installed but not running') }
} else {
    Add-Line 'sshd service: NOT FOUND'
    $summary.Add('OpenSSH: MISSING')
}
try {
    $listen = Get-NetTCPConnection -LocalPort 22 -State Listen -ErrorAction SilentlyContinue
    $result.openssh.port22_listening = [bool]$listen
    if ($listen) { Add-Line 'Port 22 listening: YES' } else { Add-Line 'Port 22 listening: NO' }
} catch { Add-Line 'Port 22 check: failed' }
try {
    $cap = Get-WindowsCapability -Online -Name 'OpenSSH.Server*' -ErrorAction Stop
    $result.openssh.capability_state = "$($cap.State)"
    Add-Line ("OpenSSH.Server capability: " + $cap.State)
} catch { Add-Line 'OpenSSH.Server capability: could not read (may need admin)' }
Add-Line ''

Add-Line '[HachimoDock manager]'
$hachiFound = $false
try {
    $uninstallKeys = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    $apps = Get-ItemProperty $uninstallKeys -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName -match 'Hachimo' }
    if ($apps) {
        foreach ($a in $apps) { Add-Line ("Installed: " + $a.DisplayName + " " + $a.DisplayVersion) }
        $hachiFound = $true
    }
} catch {}
try {
    $proc = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'Hachimo' }
    if ($proc) { Add-Line 'HachimoDock manager process: RUNNING'; $hachiFound = $true }
} catch {}
$result.hachimodock.detected = $hachiFound
if (-not $hachiFound) { Add-Line 'HachimoDock manager: not detected (may be portable or named differently)' }
Add-Line ''

Add-Line '=== SUMMARY ==='
foreach ($s in $summary) { Add-Line ("- " + $s) }
Add-Line ''
Add-Line 'This report contains your PC name and Tailscale IP if present -'
Add-Line 'glance through it before sharing. No passwords, tokens, or file'
Add-Line 'contents were read by this script.'

try {
    $lines | Out-File -FilePath $ReportPath -Encoding UTF8
    Write-Host ''
    Write-Host ("Report saved to: " + $ReportPath)
} catch {
    Write-Host 'Could not save report to the requested path.'
}

if ($JsonPath) {
    try {
        ($result | ConvertTo-Json -Depth 5) | Out-File -FilePath $JsonPath -Encoding UTF8
        Write-Host ("JSON summary saved to: " + $JsonPath)
    } catch {
        Write-Host 'Could not save JSON summary.'
    }
}

if (-not $NoPause) {
    try { Read-Host 'Press Enter to close' } catch {}
}

# A diagnostic that produced its report has succeeded, even if a probed
# tool (codex, tailscale, ...) exited non-zero along the way.
exit 0
