# OPUS on Cursor

> Wiring for Cursor (cursor.so) as the host.

---

## Minimum setup

Cursor reads `.cursor/rules/*.mdc` files for agent-level instructions.
The OPUS package ships as a set of MDC rules plus a standard directory
layout for skills, templates, and schemas.

```
<project-root>/
├── .cursor/
│   ├── rules/
│   │   └── opus.mdc                  # generated from opus/agent.md + opus/OPUS.md
│   └── mcp.json                      # opus-aab MCP server config
├── opus/                             # or .opus/ — package root
│   ├── OPUS.md
│   ├── skills/…
│   ├── templates/…
│   └── schemas/…
└── artifacts/OPUS/
```

The installer (`install.sh --host cursor`) generates `.cursor/rules/opus.mdc`
by concatenating `agent.md` + key sections of `OPUS.md` with Cursor's
MDC front matter.

---

## Generated `.cursor/rules/opus.mdc` — shape

```mdc
---
description: OPUS — coordination-class Eidolon. Composes and routes the roster.
globs: ["**/*"]
alwaysApply: false
---

# OPUS methodology (v1.0)

[content of opus/agent.md]

---

## When to activate

- User intent spans multiple capability classes.
- User asks the "team" (not a specific Eidolon) to do something.
- Mission requires declared budgets and governance gates.

## Phase skill files

- Open:   `opus/skills/open/SKILL.md`
- Plan:   `opus/skills/plan/SKILL.md`
- Unfold: `opus/skills/unfold/SKILL.md`
- Seal:   `opus/skills/seal/SKILL.md`

Load on-demand. Do not pre-load all skills.

## Non-negotiable

[P0 rules from agent.md]
```

---

## MCP configuration

`.cursor/mcp.json`:

```json
{
  "mcpServers": {
    "opus-aab": {
      "command": "opus-aab",
      "args": ["--project", "${workspaceFolder}"]
    }
  }
}
```

---

## Tool allowlist

Cursor does not yet have a formalized subagent allowlist mechanism in
the same way Claude Code does. For v1.0, OPUS's tool use is enforced
by the `opus-aab` MCP server: OPUS has no direct file-edit, shell, or
network tools — it only has the five AAB tools, plus `handoff.dispatch`
and `artifact.read/write` (the latter scoped to `artifacts/OPUS/`).

If Cursor's rule system permits per-rule tool filtering in a future
release, wire the allowlist there as well.

---

## Limitations specific to Cursor v1.0

- Long multi-phase runs may exceed Cursor's single-turn budget; OPUS's
  checkpoint-at-every-handoff discipline is critical here. The
  implementation should use `execution-trace.jsonl` to resume across
  turns.
- Sibling Eidolons installed as separate `.cursor/rules/*.mdc` files
  are dispatched by OPUS via prompt-level handoff (Cursor's current
  subagent model). `opus-aab` tracks the handoff boundaries regardless
  of transport.
