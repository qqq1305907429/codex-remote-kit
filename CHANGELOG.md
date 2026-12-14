# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/), and
versions follow [Semantic Versioning](https://semver.org/).

## [0.2.0] - 2026-12-14

### Added

- Functional tests in CI: the agent-status write/read round-trip and a
  full diagnostic run now execute on the Windows runner, not just
  parse checks. CI also uploads the runner's sample diagnostic report
  as a build artifact.

### Fixed

- `Write-AgentStatus.ps1` now creates the destination folder when it
  does not exist, instead of failing.
- `Read-AgentStatus.ps1` reports future timestamps (writer clock skew)
  explicitly instead of showing a negative age.
- `Test-CodexRemote.ps1` no longer reports "TOO OLD" when the Codex
  version output cannot be parsed; it says the version is unreadable.
- `Test-CodexRemote.ps1` and `tests/Test-Scripts.ps1` now exit 0
  explicitly on success, so a probed tool's non-zero exit code can no
  longer fail CI after all checks passed.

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
