# Setup: remote Codex/Gemini CLI over Tailscale + SSH

Goal: from another device, SSH into your Windows PC over your private
Tailscale network and drive Muse / Gemini CLI there. No public ports,
no RDP exposure.

## 1. Diagnose first

```powershell
.\scripts\Test-CodexRemote.ps1
```

Fix anything marked MISSING or TOO OLD before continuing. The diagnostic is
read-only and safe to run any time.

## 2. Install OpenSSH Server

In an elevated PowerShell:

```powershell
.\scripts\Install-CodexRemote.ps1 -WhatIf   # preview
.\scripts\Install-CodexRemote.ps1           # apply
```

This installs the `OpenSSH.Server` Windows capability, starts `sshd`, and
sets it to start automatically. Equivalent manual steps: Settings → Apps →
Optional features → Add "OpenSSH Server", then start the "OpenSSH SSH
Server" service.

## 3. Join both devices to Tailscale

1. Install Tailscale on the Windows PC and on the device you will connect
   from (https://tailscale.com/download).
2. Sign in with the same account on both.
3. Note the PC's Tailscale IPv4 (`tailscale ip -4`).

The free tier is sufficient. Tailscale gives you an encrypted private
network; SSH traffic never crosses the public internet unprotected.

## 4. Use SSH keys, not passwords

On the connecting device:

```powershell
ssh-keygen -t ed25519
```

Add the public key (`~/.ssh/id_ed25519.pub`) on the Windows PC:

- Standard users: `%USERPROFILE%\.ssh\authorized_keys`
- Administrators: `%ProgramData%\ssh\administrators_authorized_keys`
  (Windows OpenSSH uses this file for admin accounts; it must be owned by
  Administrators/SYSTEM with no other write access.)

Test:

```powershell
ssh <windows-user>@<tailscale-ip>
codex --version
```

## 5. Harden (recommended)

Edit `%ProgramData%\ssh\sshd_config` on the PC:

```text
# Bind only to the Tailscale interface (replace with your Tailscale IP)
ListenAddress 100.x.y.z

# Keys only, once key login works
PasswordAuthentication no
PubkeyAuthentication yes
```

Restart the service after editing:

```powershell
Restart-Service sshd
```

Keep a local admin session open while testing so a bad config cannot lock
you out.

## 6. Drive the CLIs remotely

```powershell
ssh <windows-user>@<tailscale-ip>
cd C:\path\to\project
codex "run the test suite and fix failures"
```

Long-running tasks: start them in a session that survives disconnects
(e.g. run under `Start-Process` with output redirected to a log, or use a
terminal multiplexer you trust). Publish progress for desk displays with:

```powershell
.\scripts\Write-AgentStatus.ps1 -Agent codex -State working -Task "Fixing test failures"
```

## Troubleshooting

| Symptom | Likely cause |
| --- | --- |
| `ssh: connect to host ... port 22: Connection timed out` | sshd not running, or PC not on the tailnet. Re-run `Test-CodexRemote.ps1`. |
| `Permission denied (publickey)` | Key in the wrong file (admin vs standard user), or file permissions too open. |
| `codex: command not found` over SSH | CLI installed per-user but SSH session PATH differs; use the full path or install for all users. |
| Codex version too old for your model | Update Muse via its official path; `Test-CodexRemote.ps1 -MinimumCodexVersion` shows the requirement. |
