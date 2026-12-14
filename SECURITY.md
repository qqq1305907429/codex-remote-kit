# Security Policy

## Design commitments

- **No credential access.** Diagnostic scripts never read token, key, or
  password file contents. They only check whether login files exist.
- **No credential handling.** Sign-ins, verification codes, and API keys
  are always performed by the user. Scripts never prompt for, store, or
  transmit credentials.
- **Private-network SSH only.** The documented setup keeps SSH reachable
  over a private network (Tailscale) and recommends binding `sshd` to the
  Tailscale interface with key-only authentication. Port-forwarding SSH
  to the public internet is explicitly discouraged.
- **Preview before change.** State-changing scripts support `-WhatIf`
  (`SupportsShouldProcess`) so every change can be previewed first.
- **Atomic status writes.** `agent-status.json` is written via a temp
  file plus replace, so readers never observe partial content.

## Reporting a vulnerability

Please report security issues privately via GitHub's private vulnerability
reporting (Security tab → "Report a vulnerability") rather than opening a
public issue. Include the affected script, your Windows/PowerShell
versions, and a minimal reproduction. Reports are acknowledged as time
permits; fixes ship as patch releases with a CHANGELOG entry.

## Supported versions

Only the latest release is supported. Security fixes are not backported
to older tags.
