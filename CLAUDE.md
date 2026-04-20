# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working
with code in this repository.

## What this repository is

OPUS (**O**pen · **P**lan · **U**nfold · **S**eal) is a
**documentation-only specification** for a coordination-class Eidolon —
the orchestrator that composes and governs a multi-agent run. There is
no runtime source code in this repo; all deliverables are Markdown
documents and JSON schemas. The reference implementation is `opus-aab`
(a separate MCP server, not yet shipped).

OPUS is the top of the pipeline that also contains **ATLAS** (scout),
**SPECTRA** (plan), **APIVR-Δ** (build), **FORGE** (decide), and
**IDG** (write).

## Repository structure

```
opus/
├── OPUS.md                          # Authoritative full specification
├── agent.md                         # Always-loaded agent profile (≤1,100 tokens)
├── AGENTS.md                        # agents.md open-standard wrapper
├── skills/                          # Progressive-disclosure phase skills
│   ├── open/SKILL.md                # Phase O — intent normalization, triage
│   ├── plan/SKILL.md                # Phase P — topology, budgets, AAB policy
│   ├── unfold/SKILL.md              # Phase U — dispatch, arbitration, replan
│   └── seal/SKILL.md                # Phase S — provenance, Run Report, memory
├── templates/                       # Fill-in-the-blank output artifacts
├── schemas/                         # JSON Schema validators
├── tools/                           # Implementation guides (AAB spec, MCP ref)
├── hosts/                           # Host wiring (claude-code, cursor, copilot, opencode)
└── evals/canary-missions.md         # Six-scenario evaluation dataset
```

## The four-phase cycle

Each phase produces a schema-validated artifact:

| Phase | Output | Hard constraint |
|-------|--------|----------------|
| **O — Open** | `mission.md` | Refuses underspecified intents; may terminate as `TRIVIAL` (inline answer) or `REJECTED` |
| **P — Plan** | `composition.v1.yaml` | Deterministic, hashable (`plan_car`), topology from bounded vocabulary |
| **U — Unfold** | Checkpointed `execution-trace.jsonl` + `provenance-ledger.jsonl` | Every handoff checkpointed; every action AAB-gated; max 1 replan, max 3 arbitrations |
| **S — Seal** | `run-report.v1.md` | Provenance chain intact; no domain content in OPUS memory |

## Architectural invariants

These are non-negotiable and must be preserved in any edits to the spec:

1. **AAB is non-bypassable** — every side-effect action passes through
   a deterministic `PERMIT | DEFER | DENY` decision with fail-closed
   default DENY.
2. **Canonical Action Representation** — actions normalize to a hashable
   CAR before evaluation.
3. **Artifact-by-reference** — handoffs carry IDs, not embedded content.
4. **Per-member token budgets** enforced at dispatch.
5. **Checkpoint at every handoff** — no dispatch without a resumable
   snapshot.
6. **Bounded self-correction** — max 1 `[REPLAN]`, max 3 `[ARBITRATION]`.
7. **Read/write topology guard** — mixing read-only (ATLAS) with
   write-class (APIVR-Δ) members requires an AAB gate between them.
8. **Schema-validated handoffs** — every transfer conforms to its
   declared schema.
9. **Provenance chain unbroken** — Seal fails on any break.
10. **No domain output from OPUS** — emits only coordination artifacts.
11. **Memory is meta** — domain content is schema-rejected from OPUS
    memory.
12. **FORGE only through OPUS** — downstream Eidolons signal; OPUS
    opens the arbitration.

## When editing the spec

- Changes to phase contracts, schemas, AAB decision vocabulary, or
  topology vocabulary are **breaking** (major version bump).
- Additions (new topologies, new replan triggers, new AAB action
  classes) are **minor**.
- Bug fixes and prose clarifications are **patches**.
- Every change requires a `CHANGELOG.md` entry following Keep a Changelog.
- Every breaking change requires migration notes.

## Relationship to the other Eidolons

- **ATLAS** handoff artifact: `scout-report.v1.md` + `findings.v1.json`.
  Read the ATLAS spec at `../atlas/ATLAS.md`.
- **SPECTRA** handoff artifact: `spec-bundle.v1` (MD + YAML + state
  JSON). Read `../spectra/SPECTRA.md`.
- **APIVR-Δ** handoff artifact: `completion-report.v1.md`. Read
  `../apivr-delta/AGENTS.md`.
- **FORGE** handoff artifact: `verdict.v1.md`. Read `../forge/REASONER.md`.
- **IDG** handoff artifact: `document-bundle.v1`. Read `../idg/SCRIBE.md`.

OPUS must speak all five handoff schemas natively. Any breaking change
in any upstream Eidolon's output schema is a breaking change in OPUS's
composition plan.

## When running as a subagent

If this repo is installed as a Claude Code subagent (`.claude/agents/opus/`),
the entry point is `agent.md`. Skills load on-demand per phase.
Templates and schemas are read as-needed. The reference implementation
(`opus-aab`) is expected to be available as an MCP server for the
harness layer.

See `hosts/claude-code.md` for the full wiring.

## Consumer project usage

After installing OPUS into a consumer project:

```bash
bash install.sh --target /path/to/project --hosts claude-code
```

Claude Code will find the installed agent at `agents/opus/agent.md`.
The `CLAUDE.md` at the consumer project root will contain a pointer
to `agents/opus/agent.md`.

See `INSTALL.md` for per-host instructions and `hosts/claude-code.md`
for the full wiring reference.
