# Agent status format (`agent-status.json`)

A minimal, stable JSON document describing what a coding agent is doing.
Writers update it atomically; readers poll it. No server, no account, no
cloud — just a file on disk that anything local can read.

## Example

```json
{
  "schema_version": 1,
  "agent": "codex",
  "state": "working",
  "task": "Refactoring parser",
  "detail": "3 of 12 files done",
  "host": "DESKTOP-EXAMPLE",
  "updated_at": "2026-12-14T08:40:00.0000000Z"
}
```

## Fields

| Field | Type | Required | Meaning |
| --- | --- | --- | --- |
| `schema_version` | integer | yes | Format version. Currently `1`. |
| `agent` | string | yes | Agent identifier, lowercase recommended: `codex`, `gemini`, `claude`, … |
| `state` | string | yes | One of `idle`, `working`, `waiting`, `done`, `error`. |
| `task` | string | no | Short human-readable current task. |
| `detail` | string | no | Optional longer detail line. |
| `host` | string | no | Machine name that produced the status. |
| `updated_at` | string | yes | UTC timestamp, ISO 8601 (`o` format). |

## States

- `idle` — agent is running but has no task.
- `working` — agent is actively executing a task.
- `waiting` — agent is blocked on human input (approval, answer, sign-in).
- `done` — the last task finished successfully.
- `error` — the last task failed or the agent stopped unexpectedly.

## Rules for writers

1. Write atomically: write a temp file in the same directory, then replace
   the target. Readers must never see a half-written file.
2. Update `updated_at` on every write, in UTC.
3. On exit (clean or not), make a best effort to write `done` or `error`.
4. Keep `task` short enough for a small display (≤ 60 characters works
   well on desk-companion screens).

## Rules for readers

1. Tolerate unknown fields (forward compatibility).
2. Treat `working` with an old `updated_at` as suspect: the writer may
   have died. `Read-AgentStatus.ps1` flags this after 30 minutes by
   default.
3. Poll at a modest interval (1–5 s is plenty for a status light).

## Versioning

`schema_version` only changes on breaking changes. Additive fields do not
bump the version.
