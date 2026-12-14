# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/), and
versions follow [Semantic Versioning](https://semver.org/).

## [0.1.0] - 2026-12-14

### Added

- `Test-CodexRemote.ps1`: read-only diagnostic for Muse / Gemini CLI
  versions, OpenSSH Server, Tailscale, desktop app, and HachimoDock
  manager detection, with text and JSON reports.
- `Install-CodexRemote.ps1`: guided OpenSSH Server setup with `-WhatIf`
  support and manual next steps for Tailscale and SSH keys.
- `Write-AgentStatus.ps1` / `Read-AgentStatus.ps1`: atomic
  `agent-status.json` writer and reader with stale-status detection.
- Agent status format specification (schema version 1) and desk-display
  integration notes.
- Tailscale + SSH setup guide with hardening and troubleshooting.
- Windows CI parse checks for all scripts.
