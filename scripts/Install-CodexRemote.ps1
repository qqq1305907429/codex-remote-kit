<#
.SYNOPSIS
    Guided setup for remote Codex/Gemini CLI control on Windows.

.DESCRIPTION
    Installs the Windows OpenSSH Server capability (if missing), starts
    the sshd service and sets it to start automatically, verifies the
    Muse version, and prints the remaining manual steps (Tailscale
    sign-in, key-based SSH, CLI sign-ins).

    Sign-ins, verification codes, and API keys are always done by you;
    this script never asks for or transmits credentials.

    Run with -WhatIf first to preview every change.

.PARAMETER MinimumCodexVersion
    Minimum Muse version to require. Default 0.177.1.

.EXAMPLE
    .\Install-CodexRemote.ps1 -WhatIf

.EXAMPLE
    .\Install-CodexRemote.ps1
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string]$MinimumCodexVersion = '0.177.1'
)

$ErrorActionPreference = 'Stop'

function Test-IsAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($id)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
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

Write-Host '=== codex-remote-kit: setup ==='

if (-not (Test-IsAdmin)) {
    Write-Host 'This script needs an elevated PowerShell (Run as administrator).'
    Write-Host 'Re-run from an admin prompt. No changes were made.'
    exit 1
}

# --- OpenSSH Server capability -------------------------------------------------
Write-Host ''
Write-Host '[OpenSSH Server]'
$cap = Get-WindowsCapability -Online -Name 'OpenSSH.Server*' | Select-Object -First 1
if ($cap.State -eq 'Installed') {
    Write-Host 'OpenSSH.Server capability: already installed'
} else {
    if ($PSCmdlet.ShouldProcess('OpenSSH.Server capability', 'Install')) {
        Write-Host 'Installing OpenSSH.Server capability (this can take a minute)...'
        Add-WindowsCapability -Online -Name $cap.Name | Out-Null
        Write-Host 'Installed.'
    }
}

$sshd = Get-Service -Name 'sshd' -ErrorAction SilentlyContinue
if ($sshd) {
    if ($sshd.StartType -ne 'Automatic') {
        if ($PSCmdlet.ShouldProcess('sshd service', 'Set start type to Automatic')) {
            Set-Service -Name 'sshd' -StartupType Automatic
            Write-Host 'sshd start type set to Automatic.'
        }
    } else {
        Write-Host 'sshd start type: Automatic'
    }
    if ($sshd.Status -ne 'Running') {
        if ($PSCmdlet.ShouldProcess('sshd service', 'Start')) {
            Start-Service -Name 'sshd'
            Write-Host 'sshd started.'
        }
    } else {
        Write-Host 'sshd is running.'
    }
} else {
    Write-Host 'sshd service not found yet. If the capability was just installed,'
    Write-Host 're-run this script; if it persists, check Settings > Apps >'
    Write-Host 'Optional features for "OpenSSH Server".'
}

# --- Muse version ----------------------------------------------------------
Write-Host ''
Write-Host '[Muse]'
$codexVer = Get-CmdVersion 'codex' @('--version')
if ($codexVer) {
    Write-Host ("codex --version: " + $codexVer)
    if (Test-VersionAtLeast $codexVer $MinimumCodexVersion) {
        Write-Host ("Version requirement (>= $MinimumCodexVersion): PASS")
    } else {
        Write-Host ("Version requirement (>= $MinimumCodexVersion): TOO OLD")
        Write-Host 'Update Muse using its official update path, then re-run.'
    }
    $authPath = Join-Path $env:USERPROFILE '.codex\auth.json'
    Write-Host ("Codex login file present (content NOT read): " + (Test-Path $authPath))
} else {
    Write-Host 'codex: NOT FOUND in PATH'
    Write-Host 'Install Muse from OpenAI''s official documentation, sign in'
    Write-Host 'yourself, then re-run this script.'
}

# --- Gemini CLI (optional) ------------------------------------------------------
Write-Host ''
Write-Host '[Gemini CLI]'
$geminiVer = Get-CmdVersion 'gemini' @('--version')
if ($geminiVer) {
    Write-Host ("gemini --version: " + $geminiVer)
} else {
    Write-Host 'gemini: NOT FOUND in PATH (optional; the web version still works)'
}

# --- Tailscale ------------------------------------------------------------------
Write-Host ''
Write-Host '[Tailscale]'
$tsCmd = Get-Command tailscale -ErrorAction SilentlyContinue
$tsSvc = Get-Service -Name 'Tailscale' -ErrorAction SilentlyContinue
if ($tsCmd -or $tsSvc) {
    Write-Host 'Tailscale is installed.'
    if ($tsCmd) {
        try {
            $tsIp = & tailscale ip -4 2>$null | Select-Object -First 1
            if ($tsIp) { Write-Host ("This PC Tailscale IPv4: " + "$tsIp".Trim()) }
            else { Write-Host 'No Tailscale IPv4 yet - sign in to Tailscale, then re-run.' }
        } catch { Write-Host 'Tailscale IPv4 query failed.' }
    }
} else {
    Write-Host 'Tailscale: NOT FOUND'
    Write-Host 'Install Tailscale from https://tailscale.com/download and sign in'
    Write-Host 'yourself. This script does not install it for you, so that the'
    Write-Host 'account sign-in stays entirely in your hands.'
}

Write-Host ''
Write-Host '=== Next steps (manual, by design) ==='
Write-Host '1. Sign in to Tailscale on this PC and on the device you will'
Write-Host '   connect from. Confirm both appear in your tailnet.'
Write-Host '2. Set up SSH key login: on the connecting device run'
Write-Host '   ssh-keygen -t ed25519, then add the public key to'
Write-Host '   %USERPROFILE%\.ssh\authorized_keys on this PC'
Write-Host '   (administrators: %ProgramData%\ssh\administrators_authorized_keys).'
Write-Host '3. Test: ssh <windows-user>@<tailscale-ip>  then  codex --version'
Write-Host '4. Optional hardening: restrict sshd to the Tailscale interface'
Write-Host '   and disable password login once keys work. See'
Write-Host '   docs/setup-tailscale-ssh.md.'
Write-Host ''
Write-Host 'Run .\scripts\Test-CodexRemote.ps1 any time to re-check the setup.'
