# codex-remote-kit

PowerShell toolkit for running AI coding CLIs (Muse, Gemini CLI) on a
Windows PC and controlling them remotely over Tailscale + SSH — with a small
agent-status file format that desk displays and companion devices can read.

Built for a simple, common setup: your main development PC is a Windows
machine at home, but you want to start, monitor, and steer coding-agent tasks
from somewhere else (another computer, a phone, a desk companion device)
without exposing RDP to the internet.

## What it does

| Script | Purpose |
| --- | --- |
| `scripts/Test-CodexRemote.ps1` | Read-only diagnostic: Codex/Gemini CLI versions, OpenSSH Server state, Tailscale state, desktop app detection, HachimoDock manager detection. Writes a text report (and optional JSON). Installs nothing, reads no token contents. |
| `scripts/Install-CodexRemote.ps1` | Guided setup: installs and starts the Windows OpenSSH Server capability, sets it to start automatically, verifies Codex CLI meets the minimum version, and prints the exact next steps for Tailscale sign-in and key-based SSH. Supports `-WhatIf`. |
| `scripts/Write-AgentStatus.ps1` | Writes `agent-status.json` (agent, state, current task, timestamp) that other tools can poll. |
| `scripts/Read-AgentStatus.ps1` | Reads and pretty-prints `agent-status.json`, flagging stale status. |

## Quick start

Run in an elevated PowerShell on the Windows PC:

```powershell
# 1. See what is missing (read-only)
.\scripts\Test-CodexRemote.ps1

# 2. Preview setup actions, then apply
.\scripts\Install-CodexRemote.ps1 -WhatIf
.\scripts\Install-CodexRemote.ps1

# 3. Publish agent status for a desk display / companion device
.\scripts\Write-AgentStatus.ps1 -Agent codex -State working -Task "Refactoring parser"
.\scripts\Read-AgentStatus.ps1
```

Then connect from your other device over your Tailscale network:

```powershell
ssh <windows-user>@<tailscale-ip>
codex --version
```

See [docs/setup-tailscale-ssh.md](docs/setup-tailscale-ssh.md) for the full
walkthrough, including key-based login and locking SSH down to the Tailscale
interface.

## Agent status format

`agent-status.json` is a deliberately boring, stable format — see
[docs/agent-status-format.md](docs/agent-status-format.md). It is designed so
that small always-on displays (for example ESP32 desk companions such as
HachimoDock-class devices) and phone widgets can show whether your coding
agent is idle, working, waiting for input, or done, without any cloud
round-trip. See [docs/hachimodock.md](docs/hachimodock.md).

## Requirements

- Windows 10/11 with PowerShell 5.1+ (scripts avoid PowerShell 7-only syntax)
- Muse and/or Gemini CLI installed and signed in by you
- A Tailscale account (free tier is enough) — or any private network you trust

## Safety notes

- `Test-CodexRemote.ps1` never reads token or credential file contents; it
  only checks whether login files exist.
- `Install-CodexRemote.ps1` changes system state (installs the OpenSSH
  Server capability and starts the service). Always run with `-WhatIf` first.
- Sign-ins, verification codes, and API keys stay with you. These scripts
  never ask for or transmit credentials.
- Keep SSH reachable only over your private network (Tailscale). Do not
  port-forward 22 to the public internet.

## Status

Early but usable (v0.1.0). The diagnostic script is read-only and covered
by Windows CI parse checks; the installer follows Microsoft's documented
OpenSSH Server capability flow. Real-world reports from Windows 10/11
setups are especially welcome — see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT — see [LICENSE](LICENSE).

中文说明见 [README.zh-CN.md](README.zh-CN.md)。
