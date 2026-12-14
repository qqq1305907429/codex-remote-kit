# Desk displays and HachimoDock-class companions

Small always-on desk companions (ESP32-class devices such as HachimoDock)
are good at one thing: showing, at a glance, whether your coding agent is
idle, working, waiting for you, or done — plus a push-to-talk button for
quick voice input.

This kit supports that pattern from the PC side:

1. The PC runs the coding CLI (Codex, Gemini, …) and the companion's
   manager app.
2. Whatever drives the agent also writes `agent-status.json`
   (`Write-AgentStatus.ps1`) on every state change.
3. The manager app (or a tiny local HTTP/file bridge you control) reads
   the status file and forwards `state` + `task` to the device.

## Suggested state → display mapping

| `state` | Display | Suggested device behaviour |
| --- | --- | --- |
| `idle` | "Idle" + clock | Sleep animation |
| `working` | Task text | Working animation |
| `waiting` | "Needs you" | Attention animation / soft alert |
| `done` | "Done" + task | Success animation, then idle |
| `error` | "Error" + detail | Error animation |

## Voice input

Companions with a push-to-talk button typically produce a text draft on
the PC. Treat that draft as untrusted input to the agent: show it, let the
human confirm, then send. `Write-AgentStatus.ps1 -State waiting` is the
right status while a draft awaits confirmation.

## Notes

- Keep the status file on local disk; the companion stack should not need
  any cloud service to show a status light.
- If the status file stops updating while `state` is `working`, display
  "stale" rather than a frozen "working" — see the reader rules in
  [agent-status-format.md](agent-status-format.md).
- Device firmware and manager apps evolve quickly; this document only
  specifies the PC-side file contract, which is intentionally stable.
