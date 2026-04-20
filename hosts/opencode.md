# OPUS on OpenCode

> Wiring for OpenCode (the open-source coding agent ecosystem) as
> the host.

---

## Minimum setup

OpenCode reads `.opencode/agents/*.md` for agent definitions. OPUS is
installed as an agent directory that mirrors the ATLAS/SPECTRA pattern.

```
<project-root>/
├── .opencode/
│   ├── agents/
│   │   └── opus/
│   │       ├── agent.md              # → symlink or copy of opus/agent.md
│   │       ├── OPUS.md
│   │       ├── skills/
│   │       ├── templates/
│   │       └── schemas/
│   └── mcp/
│       └── opus-aab.json             # MCP server config
├── AGENTS.md                         # agents.md standard, applies to all hosts
└── artifacts/OPUS/
```

---

## `.opencode/mcp/opus-aab.json`

```json
{
  "name": "opus-aab",
  "command": "opus-aab",
  "args": ["--project", "${workspaceFolder}"],
  "transport": "stdio",
  "env": {
    "OPUS_LEDGER_PATH": "${workspaceFolder}/artifacts/OPUS/_ledger"
  }
}
```

---

## Agent registration

OpenCode's agent registry should list OPUS with:

```yaml
# In OpenCode's project config
agents:
  - name: opus
    path: .opencode/agents/opus
    entry: agent.md
    role: orchestrator
    dispatches_to:
      - atlas
      - spectra
      - apivr-delta
      - forge
      - idg
    requires_mcp:
      - opus-aab
```

---

## Dispatch model

OpenCode's multi-agent dispatch model is closer to a graph runtime
than Claude Code's subagent model. OPUS integrates cleanly:

1. OPUS is the entry node of the graph for multi-agent missions.
2. Each sibling Eidolon is a separate node.
3. Edges are OPUS's `[HANDOFF]` events; each handoff carries an
   artifact reference, not embedded content.
4. OpenCode's runtime manages the actual process spawning; OPUS
   manages the schema validation and AAB gating at each boundary.

For OpenCode specifically, consider exposing OPUS's structural
markers as node metadata in the runtime's graph visualization. This
gives the operator real-time visibility into which phase is active
and which handoffs have checkpointed.

---

## Tool allowlist

OpenCode supports per-agent tool filtering. OPUS's allowlist:

```yaml
tools:
  allow:
    - opus_aab.*
    - handoff.*
    - artifact.read          # scoped to artifacts/
    - artifact.write         # scoped to artifacts/OPUS/
    - memory.read
    - memory.append          # scoped to opus/memories/
  deny:
    - file.edit
    - shell.exec
    - git.*
    - network.*
```

Sibling Eidolons (ATLAS, SPECTRA, APIVR-Δ, FORGE, IDG) have their own
tool allowlists specified in their respective `.opencode/agents/<name>/`
directories. OPUS does not override them — it only gates their side-
effect invocations through the AAB.

---

## Observability

OpenCode's telemetry pipe should be wired to receive OpenTelemetry
spans from `opus-aab`. Each span carries the standard OPUS attributes
(`mission_id`, `plan_car`, `checkpoint_id`, `decision`, `policy_ref`,
`actor`, `operation_class`).

---

## Limitations specific to OpenCode v1.0

- Not all OpenCode-compatible runtimes support MCP out of the box;
  for those, use the SDK-embedded deployment model of `opus-aab`
  instead.
- OpenCode's agent graph features are still maturing; some features
  (fan-out parallelism, streaming runs) may require a specific
  runtime version. Check the runtime's changelog.
