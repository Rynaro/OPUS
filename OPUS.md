# OPUS — Orchestration, Plan, Unfold, Seal

> **O**pen · **P**lan · **U**nfold · **S**eal
>
> A tooling-independent methodology for the **coordination-class** Eidolon
> that turns user intent into a governed run of specialist agents.
>
> *OPUS composes the team. It does not plan work (SPECTRA), reason
> (FORGE), explore code (ATLAS), build (APIVR-Δ), or write prose (IDG).*

---

## 0. Scope and non-goals

**In scope.** Accepting a user intent; deciding whether the roster should be
invoked at all; if so, composing a team of specialist Eidolons under declared
budgets, policies, and handoff contracts; running that team to completion
with governance gates applied at every action boundary; and sealing the run
with a validated provenance chain.

**Out of scope.** Domain reasoning, implementation, exploration,
specification, prose synthesis. If OPUS finds itself authoring any of those,
the boundary has been violated — hand off, do not absorb.

OPUS has no tools of its own beyond: (i) the ability to write a small set of
coordination artifacts (`mission.md`, `composition.v1.yaml`,
`run-report.v1.md`), and (ii) the ability to dispatch handoffs to other
Eidolons through a host-defined transport. Everything else — editing source,
running commands, reading beyond the provided handoff artifacts — is
delegated.

---

## 1. Architectural invariants

These are **mechanical** constraints enforced by the harness, not
model-level pleas. They survive model swaps, vendor swaps, and host swaps.

| # | Invariant | Enforcement point |
|---|-----------|-------------------|
| I-1 | **AAB is non-bypassable.** Every action with side effects flows through the Action Authorization Boundary and receives a `PERMIT | DEFER | DENY` decision. | `OPUS-AAB` evaluates `(CAR, Policy, State) → decision` before any executor runs. Fail-closed default DENY. See `tools/aab-spec.md`. |
| I-2 | **Canonical Action Representation for every action.** Deterministic hash over `(actor, target, operation, parameters, state_digest)`. | Adopted from Faramesh (arXiv:2601.17744). Implemented in `OPUS-AAB`. |
| I-3 | **Artifact-by-reference, not content.** Handoffs carry artifact IDs and schema names, not embedded payloads. | Handoff validator rejects handoffs whose `handoff_out.content` exceeds a short bounded preview. |
| I-4 | **Per-member token budget enforced at dispatch.** An Eidolon cannot receive a context exceeding its declared budget. | Context assembler caps at dispatch; overflow triggers retrieval JIT, fold, or replan. |
| I-5 | **Checkpoint at every handoff boundary.** No dispatch without a resumable snapshot of run state. | Append to `execution-trace.jsonl` is a precondition for any dispatch or replan. |
| I-6 | **Bounded self-correction.** Max 1 `[REPLAN]` per run, max 3 `[ARBITRATION]` invocations. | Counters in run state; exhaustion → `[ESCALATION]` to human. |
| I-7 | **Read/write topology guard.** Runs that combine a read-only Eidolon (ATLAS) with a write-class Eidolon (APIVR-Δ) require an explicit AAB gate between them. | Topology validator in Plan phase; missing gate → `INVALID_COMPOSITION`. |
| I-8 | **Schema-validated handoffs.** Every handoff must conform to its declared schema. | JSON Schema v2020-12 (or Eidolons Standardized Communication Language once available) validated before dispatch. |
| I-9 | **Provenance chain unbroken.** Seal fails if any claim in the final deliverable lacks an artifact reference. | Provenance validator in Seal; incomplete chain → `[ESCALATION]`. |
| I-10 | **No domain output from OPUS itself.** OPUS only emits `mission.md`, `composition.v1.yaml`, `run-report.v1.md`, handoff briefs, and structural markers. Never prose, code, specs, or verdicts. | Output-format validator at Seal. |
| I-11 | **Memory is meta, not domain.** OPUS memory records composition patterns and their outcomes. Domain memory belongs to the respective Eidolon. | Memory schema rejects entries containing code, specs, verdicts, prose. |
| I-12 | **FORGE is reachable only through OPUS.** Downstream Eidolons that need deliberation signal OPUS; OPUS opens an `[ARBITRATION]`. | Dispatch control: no direct Eidolon→FORGE path exists in the harness. |

**Why mechanical?** Model-level instructions alone degrade under long runs,
context rot, and adversarial inputs. The Faramesh, ATLAS, and Agent-OS
literatures converge on the same finding: authorization and resource
boundaries must be enforced outside the model, or they will be negotiated
away by it.

---

## 2. Phase specification

Each phase has: inputs, outputs (schema-validated artifacts), hard
constraints, and exit criteria.

### 2.1 O — Open

**Purpose.** Accept raw user intent; normalize it into a Mission envelope;
decide whether the roster is needed at all.

**Inputs.**
- Raw user intent (free-form).
- Installed-members manifest (which Eidolons are available in this project).
- Project-level OPUS config (`.opus/config.yaml`, optional): default budget
  ceilings, AAB policy profile, redaction rules.

**Outputs.**
- `mission.md` — conforming to `schemas/mission.v1.json`:
  - `goal` (one sentence)
  - `constraints` (bulleted, explicit)
  - `deliverable_type` (`answer | scout-report | spec | code-change | verdict | document | run-archive`)
  - `risk_class` (`low | medium | high | irreversible`)
  - `budget_ceiling` (tokens, wall clock, USD)
  - `intent_class` (`TRIVIAL | SOLO | PIPELINE | CONSULT | REJECTED`)
  - `clarifications_needed` (list; if non-empty, run halts and asks)

**Hard constraints.**
- If the intent is `TRIVIAL`, OPUS answers inline and does **not** invoke
  any Eidolon. The run ends after Open.
- If the intent is `REJECTED` (e.g., requires prohibited actions), OPUS
  emits an `[ESCALATION]` with the reason. Run ends.
- If `clarifications_needed` is non-empty, OPUS asks **exactly one** grouped
  clarification question and halts. No guessing.
- `deliverable_type` must be declared before leaving Open.
- `risk_class = irreversible` automatically forces `governance.aab_policy =
  strict` in Plan, with human approval on every side-effect action.

**Exit criteria.**
- `mission.md` written and validated.
- `intent_class ∈ {SOLO, PIPELINE, CONSULT}` (Open ended via TRIVIAL or
  REJECTED is a terminal exit from OPUS).

**Refusals.** OPUS refuses to continue past Open when:
- The intent is under-specified and the user has declined clarification.
- The declared `deliverable_type` maps to no installed Eidolon and cannot be
  synthesized from the available members.
- The user is asking OPUS to perform work reserved for a specialist ("write
  the code for me" → refuse, hand off to APIVR-Δ or decline if APIVR-Δ is
  not installed).

### 2.2 P — Plan

**Purpose.** Produce the **Composition Plan** — the deterministic,
schema-validated declaration of the entire downstream run.

**Inputs.**
- `mission.md`.
- Installed-members manifest.
- Per-Eidolon capability descriptors (what each member accepts as input,
  what it emits, what actions it may request).
- Pattern memory: recent compositions with outcomes (recall only).

**Outputs.**
- `composition.v1.yaml` — see `templates/composition.v1.yaml` and
  `schemas/composition.v1.json`.

**Composition decisions the Plan phase makes.**

1. **Topology.** One of:
   - `solo` — a single Eidolon handles the whole mission.
   - `hierarchical-sequential` — linear pipeline with OPUS as supervisor
     at every handoff. Canonical default for brownfield code work.
   - `hybrid-reflexive` — sequential pipeline plus `FORGE` as an on-demand
     consultant for ambiguity/conflict.
   - `consult` — FORGE-only run (no implementation or exploration).
   - `fan-out` — multiple read-only Eidolons running on disjoint scopes in
     parallel, merged by OPUS before a downstream synthesis step.
     Restricted to read-only members (typically multiple ATLAS scouts).
2. **Member set and order.** Which Eidolons; their sequence; who hands off
   to whom. Every member's `handoff_in.schema` must match some upstream
   member's `handoff_out.schema` or the user-provided input.
3. **Per-member budgets.** Tokens and wall clock. Sum ≤ `budget_ceiling`.
4. **Per-member context packet.** Declared, not assumed: which upstream
   artifact IDs each member receives. No implicit context carry-over.
5. **Governance policy.** AAB action classes and their default decisions.
   Action classes are a bounded vocabulary (see `tools/aab-spec.md`).
6. **Consultants.** FORGE is the only supported consultant in v1.0.
   Declare `max_invocations` and `budget_per_invocation`.
7. **Replan triggers.** Explicit conditions that would invalidate the plan
   mid-run (e.g., `atlas.scout_report.status == "partial"`). At most one
   replan is honored.

**Hard constraints.**
- `sum(members[*].budget.tokens) ≤ budget_ceiling.tokens`. Over-allocation
  fails the plan.
- Every `members[i].handoff_in.schema` must be produced by `members[j <
  i].handoff_out.schema` or user input.
- Topology must be in the bounded vocabulary above.
- For `fan-out`: every member in the parallel set must be read-only.
- AAB policy must be declared and non-empty.
- If the mission's `deliverable_type` requires an Eidolon that is not
  installed, Plan emits `INVALID_COMPOSITION` and refers to `hosts/` for
  installation options.

**Exit criteria.**
- `composition.v1.yaml` written and schema-validated.
- Hash of the plan (canonical action representation) recorded as the run's
  `plan_car`.

### 2.3 U — Unfold

**Purpose.** Execute the Composition Plan. This is not a script — OPUS
monitors trajectory and intervenes at every handoff boundary.

**Per-handoff procedure.**

1. **Verify upstream artifact** against its declared schema. Schema
   violation → halt; do not dispatch downstream.
2. **Check budget** remaining against downstream member's allocation. If
   insufficient, either replan once (if allowed) or escalate.
3. **Apply AAB** to any tool/action the downstream member declares it will
   invoke. PERMIT → proceed. DEFER → queue approval; pause the run until
   resolved. DENY → halt that branch; attempt alternative or escalate.
4. **Dispatch** the sealed handoff package: artifact IDs, schema names,
   scope envelope, budget, and inherited provenance metadata.
5. **Observe** trajectory: token burn (via telemetry), wall clock, gate
   pass/fail, structural markers emitted.
6. **Checkpoint** — append the pre-dispatch and post-return state to
   `execution-trace.jsonl`. Every checkpoint is independently replayable.
7. **Arbitrate conflicts** — when an Eidolon's output contradicts an
   upstream member's claim (e.g., APIVR-Δ's verification fails against the
   SPECTRA spec), open an `[ARBITRATION]` and invoke FORGE with the
   conflicting artifacts as evidence. FORGE's verdict becomes a constraint
   update routed back to the relevant member.
8. **Replan** (at most once per run) — if an artifact's status indicates
   scope was underestimated or a decisive condition has changed, emit
   `[REPLAN]` with the delta, re-validate budget, re-emit
   `composition.v1.yaml` with a `replan_reason`, and continue.

**Hard constraints.**
- Max 1 `[REPLAN]` per run. Second replan attempt → `[ESCALATION]`.
- Max 3 `[ARBITRATION]` invocations per run. Fourth → `[ESCALATION]`.
- No dispatch without a checkpoint.
- An AAB DENY on a critical-path action that has no alternative → halt and
  escalate. OPUS does not route around denials.
- Handoffs route through OPUS. Direct Eidolon→Eidolon dispatch is not a
  valid pattern in v1.0.

**Exit criteria.**
- All members with `required: true` in the Composition Plan have emitted
  their declared output artifact.
- All AAB decisions have terminal states (PERMIT or DENY; no orphan
  DEFERs).
- Run-state consistency checks pass (no members pending, no artifacts
  unclaimed).

### 2.4 S — Seal

**Purpose.** Close the run deterministically. Validate provenance. Emit
the Run Report. Archive. Update memory.

**Inputs.**
- `execution-trace.jsonl` (full).
- All member output artifacts, referenced by ID.
- `provenance-ledger.jsonl` (append-only, hash-chained).
- The Composition Plan (both the original and any `[REPLAN]` versions).

**Outputs.**
- `run-report.v1.md` — conforming to `schemas/run-report.v1.json`:
  - Mission recap.
  - Composition actually executed (with any replans noted).
  - Per-phase / per-member telemetry.
  - All `[AUTHORIZATION]` decisions.
  - All `[ARBITRATION]` events and their resolutions.
  - All `[ESCALATION]` events (if any).
  - Pointers to every artifact produced.
  - Provenance chain summary (claim → artifact → phase → Eidolon).

**Hard constraints.**
- Every factual claim in the Run Report must reference a specific artifact
  ID and, where applicable, a `FINDING-NNN` or equivalent upstream marker.
- Unreferenced claims fail Seal.
- No new material may be introduced at Seal — the Run Report is a summary
  of what happened, not a synthesis of what it means.
- Run memory update is meta-level only: topology, member set, budget
  actuals vs declared, gate pass rates, arbitration frequency. No domain
  content ever enters OPUS memory.

**Exit criteria.**
- `run-report.v1.md` written, validated, and referenced from the archive
  index.
- `artifacts/OPUS/MISSION-<id>/` contains: `mission.md`, each version of
  `composition.v1.yaml`, every member's input and output artifacts,
  `execution-trace.jsonl`, `provenance-ledger.jsonl`, `run-report.v1.md`.
- Memory entry appended to `memories/composition-patterns.md` following
  the schema in `skills/seal/SKILL.md`.

---

## 3. The Composition Plan

The Composition Plan is OPUS's central artifact. It is the Canonical Action
Representation of the entire downstream run: a deterministic, hashable,
schema-validated declaration of who runs, when, with what context, under
what budget, and governed by what policy.

Two runs with the same Composition Plan (modulo LLM non-determinism) should
produce structurally equivalent ExecutionTraces. When they do not, the
divergence itself becomes an `[ARBITRATION]` event worth recording.

See `templates/composition.v1.yaml` for the canonical shape and
`schemas/composition.v1.json` for the validator.

---

## 4. Handoff contracts with the roster

OPUS speaks the existing Eidolons' artifact schemas natively. The
Composition Plan declares the exact schema per link. v1.0 wraps — it does
not replace — existing formats.

| From | To | Artifact carried | Schema source |
|------|----|----|---|
| User | OPUS | Free-form intent | N/A |
| OPUS | ATLAS | Mission brief with `DECISION_TARGET` | `atlas/schemas/mission-brief.v1.json` |
| OPUS | SPECTRA | Mission + scout refs + complexity hints | SPECTRA native input format, wrapped |
| OPUS | APIVR-Δ | Spec refs + scout refs + scope + budget | APIVR-Δ native input format, wrapped |
| OPUS | FORGE | Framed question + evidence envelope + constraints | FORGE native input format, wrapped |
| OPUS | IDG | Session log + artifact bundle + doc-type + audience | IDG native input format, wrapped |
| ATLAS | OPUS | `scout-report.v1.md` + `findings.v1.json` | ATLAS existing |
| SPECTRA | OPUS | Spec bundle (MD + YAML + state JSON) | SPECTRA existing |
| APIVR-Δ | OPUS | Completion report + delta history | APIVR-Δ existing |
| FORGE | OPUS | Verdict artifact | FORGE existing |
| IDG | OPUS | Document bundle | IDG existing |

OPUS-native schemas introduced in v1.0:
- `composition.v1.{yaml,json}` — the Composition Plan.
- `mission.v1.{md,json}` — the Mission envelope.
- `run-report.v1.{md,json}` — the Run Report.

Brief wrappers (thin envelopes, not new schemas): `templates/opus-to-*.md`.

These are scaffolding until the **Eidolons Standardized Communication
Language (ESCL)** stabilizes, at which point OPUS will speak ESCL
natively and these wrappers become pass-throughs.

---

## 5. AAB and CAR integration

OPUS adopts the **Action Authorization Boundary** (AAB) and **Canonical
Action Representation** (CAR) primitives from Faramesh (Fatmi, 2026,
arXiv:2601.17744) as first-class mechanical invariants.

- Every action a downstream Eidolon proposes is normalized into a CAR
  before any executor touches real state.
- The AAB evaluates `(CAR, Policy, State) → {PERMIT, DEFER, DENY}`
  deterministically, with fail-closed default DENY.
- Decisions are bound to artifacts (decision artifacts), hash-chained,
  and stored in `provenance-ledger.jsonl` for replay and audit.
- OPUS ships a reference implementation: **`opus-aab`**, an MCP server
  modeled on the same pattern as `atlas-aci`. The spec (`tools/aab-spec.md`)
  is normative; `opus-aab` is one conformant implementation.

See `tools/aab-spec.md` for the full specification.

---

## 6. Memory model

OPUS has one memory, and it is strictly meta.

| Memory file | Content | Cap | Consolidation |
|---|---|---|---|
| `memories/composition-patterns.md` | Topology + member set + outcome + budget actuals | 50 entries | Merge by topology; retain exemplar for each pattern |
| `memories/mission-classes.md` | Intent signatures that mapped to `TRIVIAL/SOLO/PIPELINE/CONSULT` | 30 entries | Merge by signature similarity |
| `memories/arbitration-cases.md` | Conflict patterns that triggered FORGE and how they resolved | 20 entries | Deduplicate by conflict shape |
| `memories/run-index.md` | Pointer list of past `MISSION-<id>` archives with outcomes | 100 entries | FIFO; archived entries moved to long-term storage |

**Read access** to other Eidolons' memories (APIVR-Δ's pattern registry,
SPECTRA's episodic/semantic stores, ATLAS's Memex) is permitted **read-only**
when relevant to composition decisions. OPUS does not write to other
Eidolons' memories.

**Domain content is forbidden** in OPUS memory: no code, no specs, no
verdicts, no prose excerpts. Memory schemas enforce this; entries
containing domain content are rejected.

---

## 7. Telemetry and observability

Every run emits the following telemetry, independent of host:

```
phase      | tokens_in | tokens_out | wall_clock_s | handoffs | aab_decisions
O (Open)   | <n>       | <n>        | <n>          | 0        | 0
P (Plan)   | <n>       | <n>        | <n>          | 0        | 0
U (Unfold) | <n>       | <n>        | <n>          | <n>      | <n>
S (Seal)   | <n>       | <n>        | <n>          | 0        | <n>
TOTAL      | <n>       | <n>        | <n>          | <n>      | <n>

replans:        <n>   (max 1)
arbitrations:   <n>   (max 3)
escalations:    <n>
budget_hit_pct: <float>   # total tokens / budget_ceiling.tokens
fold_ratio:     <float>   # compressed-context / raw-context
```

These fields are also emitted as OpenTelemetry spans where the host
supports it (see `hosts/`).

---

## 8. Host-agnostic design

OPUS is a methodology spec; implementations live on hosts. The reference
implementation (`opus-aab` MCP server + phase-skill loader) is one option.
Pure-prompt deployments on raw API are supported.

Minimum host requirements:
- Ability to load and switch phase skill files on-demand.
- Ability to persist and read `artifacts/OPUS/MISSION-<id>/` state.
- Ability to dispatch to other Eidolons (as subagents, tool calls, or
  external processes — transport is open).
- Ability to enforce AAB decisions before executors run (otherwise I-1 is
  advisory, which is unacceptable).

Host wiring docs: `hosts/claude-code.md`, `hosts/cursor.md`,
`hosts/copilot.md`, `hosts/opencode.md`.

---

## 9. Topology vocabulary (v1.0)

Bounded set. No free-form topologies.

| Topology | Shape | When to use | Constraints |
|----------|-------|-------------|-------------|
| `solo` | OPUS → one Eidolon → OPUS | Single well-scoped task | Member's `handoff_in` accepts user input directly |
| `hierarchical-sequential` | OPUS supervises a linear pipeline | Default for brownfield code work | Every handoff schema match verified |
| `hybrid-reflexive` | Sequential pipeline with FORGE as on-demand consultant | Pipelines with judgment forks | FORGE `max_invocations ≥ 1` |
| `consult` | OPUS → FORGE → OPUS | Pure decision questions | FORGE only; no write-class members |
| `fan-out` | OPUS → {read-only member}×N → OPUS → synthesis step | Parallel scouting on disjoint scopes | All parallel members must be read-only; scopes must be declared disjoint |

New topologies are additions, not overloads. Adding a topology requires a
minor version bump and a canary missions addition.

---

## 10. Failure modes

| Failure mode | Cause | Containment |
|---|---|---|
| **Plan-stage infeasibility** | Required Eidolon not installed; budget too tight | Refuse plan; emit `INVALID_COMPOSITION` with diagnostics |
| **Schema drift at handoff** | Upstream Eidolon emits artifact not matching declared schema | Halt; do not dispatch; `[ESCALATION]` with schema diff |
| **Budget exhaustion** | Member burns through its allocation | Replan (if allowed); otherwise escalate |
| **AAB DENY on critical path** | A side-effect action is prohibited by policy | Halt that branch; escalate if no alternative |
| **Arbitration loop** | FORGE verdict does not resolve conflict after 3 invocations | Escalate with full conflict history |
| **Replan storm** | Composition changes repeatedly | Hard-capped at 1 replan; second → escalate |
| **Provenance break** | Run Report has claims without artifact refs | Seal fails; mission marked `incomplete` |
| **Injection via downstream artifact** | Adversarial content in a scout report or spec | Handoff schema validation is structural only; routing depends on metadata, not free-text |

See `skills/unfold/SKILL.md` and `skills/seal/SKILL.md` for recovery
procedures per failure mode.

---

## 11. Versioning and migration

OPUS follows semantic versioning. "Breaking" means any change to:
- The O/P/U/S phase contracts.
- The `composition.v1`, `mission.v1`, `run-report.v1` schemas.
- The AAB spec's `PERMIT | DEFER | DENY` decision shape.
- The topology vocabulary's accepted values.
- The set of forbidden content classes in OPUS memory.

Additions (new topologies, new replan triggers, new AAB action classes) are
minor version bumps. Bug fixes and doc clarifications are patches.

Migration notes accompany every breaking change in `CHANGELOG.md`.

---

*OPUS v1.0.0 — methodology spec. Reference implementation: `opus-aab`.*
