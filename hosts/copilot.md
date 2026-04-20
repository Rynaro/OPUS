# OPUS on GitHub Copilot

> Wiring for GitHub Copilot (Copilot Chat, Copilot Agents, Copilot
> Workspace) as the host.

---

## Minimum setup

Copilot reads `AGENTS.md` (the open standard) and
`.github/copilot-instructions.md` for agent-level behavior. OPUS ships
an `AGENTS.md` that follows the standard and points at the full
`OPUS.md` spec.

```
<project-root>/
├── AGENTS.md                         # → symlink or copy of opus/AGENTS.md
├── .github/
│   └── copilot-instructions.md       # project-level pointer to OPUS
├── opus/                             # or .opus/ — package root
│   ├── OPUS.md
│   ├── agent.md
│   ├── skills/…
│   ├── templates/…
│   ├── schemas/…
│   └── tools/aab-spec.md
└── artifacts/OPUS/
```

---

## `.github/copilot-instructions.md` snippet

```markdown
# Project agent instructions

This project uses the OPUS orchestration methodology for multi-agent
tasks. When the user's request spans multiple capability classes
(explore, plan, build, reason, document), invoke OPUS.

The full OPUS specification is in `opus/OPUS.md` (or `.opus/OPUS.md`).
The entry point is `opus/agent.md` — load it first. Load phase skills
on-demand per OPUS's O/P/U/S cycle.

OPUS enforces an Action Authorization Boundary (AAB) on every
side-effect action. If you are about to edit a file, run a shell
command, or commit, first normalize the action to a Canonical Action
Representation and pass it through the AAB evaluator. Act only on
PERMIT decisions. DEFER pauses the run for approval. DENY halts.

See `opus/tools/aab-spec.md` for the normative AAB specification.
```

---

## Copilot Agents / Coding Agent

For Copilot's background coding agent (the one that takes issues and
produces PRs), the OPUS methodology is relevant but the full run-mode
may be overkill for many tasks. Guidance:

- **Trivial issues** (single-file fixes, doc updates) — Copilot does
  them without invoking OPUS.
- **Medium issues** (multi-file features, refactors within a bounded
  scope) — Copilot invokes OPUS in Open, which often classifies the
  work as `SOLO → APIVR-Δ` and proceeds.
- **Complex issues** (cross-module changes, architectural decisions)
  — Copilot invokes OPUS which composes `PIPELINE` with the full
  scout → plan → build → document sequence.

Copilot's PR-description generator can consume OPUS's Run Report
directly — the Run Report's §2 (composition), §3 (timeline), and §4
(artifacts) map cleanly to a structured PR description.

---

## Tool allowlist

Copilot's tool surface varies by mode (Chat vs Agent vs Workspace).
The AAB enforces the necessary discipline regardless: OPUS only emits
actions through `opus_aab.evaluate`, and the host must refuse any
tool that bypasses it.

For Copilot Workspace specifically, the repository-level file-edit
permissions should be constrained to the `artifacts/OPUS/` and
`.opus/` trees for OPUS itself. Downstream Eidolons (APIVR-Δ) get
their own scoped permissions via AAB policy.

---

## `AGENTS.md` at project root

Copy or symlink `opus/AGENTS.md` to the project root. Copilot reads
this automatically; no further configuration needed.

If the project already has an `AGENTS.md` (e.g., from an earlier
Eidolon installation), merge OPUS's content into it under a new
section. OPUS's AGENTS.md is designed to be composable.

---

## Limitations specific to Copilot v1.0

- Copilot's tool execution model currently does not support an
  external MCP server by default; enforcement of the AAB guarantees
  may require either the managed-service deployment of `opus-aab` or
  SDK-embedded enforcement in the Copilot agent runtime. Track the
  "MCP for Copilot" roadmap.
- Handoff between Eidolons is prompt-level (Copilot spawns a new
  conversation for each sibling). OPUS's `execution-trace.jsonl` is
  the source of truth for run state across conversations.
