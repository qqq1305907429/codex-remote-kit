# Contributing

Thanks for helping improve codex-remote-kit.

## Ground rules

- Scripts must run on Windows PowerShell 5.1. Avoid PowerShell 7-only
  syntax (ternary operator, `??`, `&&`/`||` pipeline chains).
- Diagnostic scripts stay read-only. Anything that changes system state
  must support `-WhatIf` via `SupportsShouldProcess`.
- Never read or transmit credential/token file contents. Checking that a
  login file exists is fine; opening it is not.
- Keep the agent status format backward compatible within a schema
  version; additive fields only.

## Development

1. Edit scripts under `scripts/`.
2. Run the parse checks on Windows:

   ```powershell
   .\tests\Test-Scripts.ps1
   ```

3. If you change behaviour, update `CHANGELOG.md` under an
   "Unreleased" heading.

## Issues

Bug reports are most useful with the text report from
`Test-CodexRemote.ps1` attached — glance through it first, since it
contains your PC name and Tailscale IP. Remove anything you do not want
public.
