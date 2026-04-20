# OPUS on Claude Code

> Wiring for Claude Code (claude.ai/code) as the host.

---

## Minimum setup

```
<project-root>/
├── .claude/
│   ├── agents/
│   │   └── opus/
│   │       ├── agent.md              # → symlink or copy of opus/agent.md
│   │       ├── OPUS.md               # → symlink or copy of opus/OPUS.md
│   │       ├── skills/               # all four phase skills
│   │       ├── templates/            # all templates
│   │       └── schemas/              # all schemas
│   └── mcp.json                      # MCP server config (opus-aab)
├── CLAUDE.md                         # project-level pointer (see below)
└── artifacts/OPUS/                   # where OPUS writes run artifacts
```

The installer (`install.sh --host claude-code`) builds this layout
from the OPUS package.

---

## `.claude/mcp.json`

```json
{
  "mcpServers": {
    "opus-aab": {
      "command": "opus-aab",
      "args": ["--project", "${workspaceFolder}"],
      "env": {
        "OPUS_LEDGER_PATH": "${workspaceFolder}/artifacts/OPUS/_ledger"
      }
    }
  }
}
```

The `opus-aab` MCP server provides the five AAB tools (`canonicalize`,
`evaluate`, `record`, `verify_chain`, `replay`). The harness will
intercept side-effect tool calls (`edit_file`, `write_file`,
`shell.exec`, etc.) and route them through the AAB before executing.

---

## Project `CLAUDE.md` snippet

In the project's root `CLAUDE.md`, include a short pointer so Claude
Code knows OPUS is present and how to invoke it:

```markdown
## Agent roster

This project uses the Eidolons multi-agent methodology. When the user
asks for work that spans multiple capability classes (e.g., explore +
plan + implement), invoke OPUS first. OPUS lives in `.claude/agents/opus/`.

For single-capability tasks, the user may address a specific Eidolon
directly (ATLAS for scouting, SPECTRA for planning, etc.).
```

---

## Subagent invocation contract

When the user's intent suggests multi-agent work, Claude Code invokes
OPUS as a subagent. The invocation:

1. Loads `.claude/agents/opus/agent.md` as the subagent's entry.
2. OPUS runs the O (Open) phase, writing `mission.md` under
   `artifacts/OPUS/MISSION-<id>/`.
3. If the intent is `TRIVIAL`, OPUS answers inline and the subagent
   returns control to the top-level agent.
4. Otherwise, OPUS proceeds to P (Plan), emitting `composition.v1.yaml`,
   then to U (Unfold) where it dispatches sibling Eidolons as
   sub-subagents through the same mechanism.
5. Each sibling Eidolon is expected to be installed at
   `.claude/agents/<eidolon>/`. Missing siblings trigger
   `INVALID_COMPOSITION` or graceful degradation per the composition
   plan.

---

## Tool allowlist

For OPUS itself (the top-level subagent), the allowed tools are:

```
opus_aab.canonicalize
opus_aab.evaluate
opus_aab.record
opus_aab.verify_chain
opus_aab.replay
handoff.dispatch         # implementation-specific: invoke a sibling subagent
handoff.observe          # implementation-specific: wait for return
artifact.read            # read files under artifacts/
artifact.write           # write files under artifacts/OPUS/
memory.read              # read opus/memories/ and sibling memories/
memory.append            # append to opus/memories/ only (meta content)
```

OPUS **must not** be given direct access to:
- `edit_file`, `write_file` outside `artifacts/OPUS/`
- `shell.exec`
- `git.commit`, `git.push`
- Any network tools

---

## Partial-team deployments on Claude Code

Install only the members you need:

```bash
./opus/install.sh --host claude-code --target . --members opus,atlas,idg
```

OPUS's Plan phase will compose around missing members.

---

## Observability

If Claude Code has telemetry enabled, OPUS's phase markers and AAB
decisions surface as events in the conversation telemetry. The
`opus-aab` MCP server also emits OpenTelemetry spans to whatever
collector is configured.
