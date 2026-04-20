# OPUS — Design Rationale

> Every non-obvious design decision, traced to research or precedent.
> This file is where we show the work.

---

## Purpose

OPUS is the coordination-class Eidolon. Its design is the synthesis of
three external research dossiers the project team arrived with, a set
of citations independently verified against arXiv and open-source
implementations, and the existing Eidolons' house conventions.

This rationale documents:
1. Which external claims were load-bearing (and verified).
2. Which were softened or rejected (and why).
3. Which decisions are house-style inheritance (and from which sibling).
4. Which decisions are genuinely new (and on what basis).

---

## 1. Research verification

The three dossiers the project team produced cited a mixture of
well-established surveys and recent papers. Before building on any
load-bearing claim, the key citations were verified.

| Claim / citation | Source | Verified? | Use in OPUS |
|---|---|---|---|
| **Action Authorization Boundary** as a non-bypassable, protocol-agnostic execution gate | Fatmi, *Faramesh: A Protocol-Agnostic Execution Control Plane for Autonomous Agent Systems*, arXiv:2601.17744, Jan 2026 | **Verified.** Paper exists; OSS implementation (`faramesh/faramesh-core`) exists. | **Load-bearing.** OPUS adopts AAB as I-1; specifies `OPUS-AAB` in `tools/aab-spec.md`. |
| **Canonical Action Representation** with deterministic hashing and replay | Same paper | **Verified.** Section on CAR canonicalization and hash-chained ledger is explicit in the paper. | **Load-bearing.** Adopted as I-2. |
| **Hierarchical supervisor-worker as Pareto-optimal** on F1 vs cost (0.921 F1 at 1.4× cost vs reflexive 0.943 at 2.3×) | Kulkarni & Kulkarni, *Benchmarking Multi-Agent LLM Architectures for Financial Document Processing*, arXiv:2603.22651, Mar 2026 | **Verified.** Real paper with real F1 numbers. | **Supporting.** Confirms `hierarchical-sequential` as the canonical default topology. Caveat: benchmark is extraction-heavy; software-building generalization requires its own measurement. |
| **Latency class taxonomy** (HRT/SRT/DT) and Agent Contracts | Koubaa et al., *Agent Operating Systems: A Blueprint Architecture*, TechRxiv, Sept 2025 | **Verified.** | **Supporting.** Informs the per-member budget tiers in `skills/plan/SKILL.md`. |
| **Context Engineering as a formal discipline** | Mei et al., *A Survey of Context Engineering*, arXiv:2507.13334, Jul 2025 | **Verified.** | **Supporting.** Justifies "artifact-by-reference not content" (I-3) and the per-member context packet discipline. |
| **"BACM-RL"** — Budget-Aware Context Management via reinforcement learning | Asserted in Dossier 1 as if a well-known technique | **Partially verified.** The principle (budget-conditioned sequential compression) is discussed in the context-engineering literature; the specific branded term is not a fixed method. | **Softened.** OPUS adopts the *principle* (per-member budget with retrieval JIT + fold), not the branded technique. |
| **"Gödelian limits of LLM self-validation"** | Dossier 1 §4 Evaluation Plane and §11 Open Questions | **Rejected.** Incompleteness theorems apply to formal systems expressing arithmetic; their transfer to LLM self-evaluation is rhetorical. | **Replaced.** OPUS enforces diverse-judge and deterministic-check principles without invoking Gödel. FORGE's bounded deliberation, AAB's deterministic evaluator, and schema validation jointly substitute. |
| **"More agents ≠ better" on long-horizon sequential tasks** | Reported across all three dossiers, corroborated by benchmarks | **Verified** in the specific studies cited. | **Supporting.** Motivates the bounded topology vocabulary and the anti-pattern list in `skills/plan/SKILL.md`. |

---

## 2. Decision ledger

### D1. OPUS is a new Eidolon, not a skill added to an existing one

**Decision.** OPUS is a new member of the roster, not an extension of
SPECTRA, FORGE, or APIVR-Δ.

**Evidence.** The Project Instructions' roster-bloat anti-pattern
requires a distinct capability class and sharp boundary. The existing
roster has no member that does: intent triage + team composition +
AAB governance + handoff routing + run archival. The FORGE README's
own diagram places "User / Orchestrator" above all specialists,
acknowledging the gap.

**Rejected alternatives.**
- Extend SPECTRA to "plan agents instead of stories" → breaks SPECTRA's
  single responsibility; forces planning-class and coordination-class
  concerns into one entry point.
- Make FORGE the orchestrator → FORGE is deliberation-class; adding
  routing/dispatch concerns violates its boundary and dilutes the
  verdict pattern.
- Leave orchestration to the host (Claude Code, Cursor) → hosts vary
  wildly; a portable methodology is the entire point of the Eidolons.

### D2. Name: OPUS (Open / Plan / Unfold / Seal)

**Decision.** OPUS.

**Evidence.** Evaluated AEGIS, HELM, MAESTRO, CORTEX, and others.
AEGIS is blocked by three live uses in this exact space (Aegis
Protocol arXiv:2508.19267, CloudMatos Aegis Gateway, Forrester AEGIS
framework). HELM collides with Kubernetes Helm and Stanford HELM
benchmark. MAESTRO is longer without adding semantic clarity. OPUS is:
- Short (4 letters, precedent: IDG at 3 letters).
- Musical/conducting metaphor aligns with SPECTRA's refraction imagery.
- No dominant collision in the AI/agent orchestration space at date
  of shipping.
- Clean 4-letter acronym with distinct observable outputs per letter.

**Rejected alternatives.** AEGIS, HELM, MAESTRO, CORTEX, NEXUS, KEEL,
CONCERTO, PRAXIS.

### D3. Four-phase cycle vs the dossiers' five-plane model

**Decision.** Four phases (Open, Plan, Unfold, Seal) as the temporal
structure; the five planes from Dossier 1 (control / context / memory
/ evaluation / governance) are **cross-cutting concerns**, not phases.

**Evidence.** Phases are things that happen in time and produce a
handoff artifact. Planes are dimensions that are always in play
during every phase. Conflating them (Dossier 1 does this) makes the
entry point harder to use. This pattern is consistent with ATLAS's
five phases with cross-cutting invariants, FORGE's five phases with
cross-cutting markers, and SPECTRA's seven phases with cross-cutting
scoring.

### D4. Bounded topology vocabulary

**Decision.** Five topologies: `solo`, `hierarchical-sequential`,
`hybrid-reflexive`, `consult`, `fan-out`. No free-form topologies.

**Evidence.** arXiv:2603.22651 empirically shows the Pareto frontier
favors hierarchical-sequential; pure swarm/decentralized patterns
underperform on long-horizon software work. Bounding the vocabulary
also bounds the testable surface — canary missions map 1:1 to
topologies. A new topology is a minor version bump with a new
canary, not a prompt-time decision.

**Rejected alternative.** Free-form topology declaration → explodes
test surface; allows anti-patterns in as "valid" compositions.

### D5. AAB and CAR from Faramesh, specialized

**Decision.** Adopt AAB and CAR as first-class mechanical invariants
(I-1, I-2). Specify `OPUS-AAB` as the reference implementation,
parallel to how `atlas-aci` implements the ATLAS ACI spec.

**Evidence.** Faramesh (arXiv:2601.17744) is a real paper with an
OSS implementation, explicitly designed as protocol-agnostic
execution control. The seven guarantees (non-bypassability,
determinism, fail-closed, replayability, provenance, protocol
independence, policy/mechanism separation) map exactly to what OPUS
needs. Building a parallel system would duplicate effort and create
incompatibility; adopting the primitives while specializing the
action-class vocabulary gets portability and interoperability for
free.

**Rejected alternatives.**
- Depend on Faramesh at the API level → couples OPUS to one
  implementation.
- Write our own ground-up governance model → duplicates work,
  creates incompatibility.

### D6. Structural marker vocabulary distinct from all siblings

**Decision.** OPUS's markers (`[MISSION]`, `[COMPOSITION]`, `[HANDOFF]`,
`[AUTHORIZATION]`, `[CHECKPOINT]`, `[ARBITRATION]`, `[BUDGET-EVENT]`,
`[REPLAN]`, `[ESCALATION]`) do not overlap with any existing Eidolon's
markers.

**Evidence.** Reviewed each sibling's marker set:
- APIVR-Δ: `DECISION`, `DELTA`, `FAILURE` (classes)
- SPECTRA: scoring markers (not [BRACKET] style in the same way)
- ATLAS: `FINDING-NNN`, `GAP`, `STATUS`
- FORGE: `VERDICT`, `TRADE-OFF`, `RISK`, `ASSUMPTION`, `CONSTRAINT`,
  `REVERSAL-CONDITION`
- IDG: `DECISION`, `ACTION`, `DISPUTED`, `GAP`

OPUS's markers address coordination events specifically and do not
conflict. `[DECISION]` is used by APIVR-Δ and IDG — OPUS deliberately
avoids it to prevent cross-Eidolon confusion.

### D7. Memory is meta, not domain; read-only on sibling memories

**Decision.** OPUS's memory stores composition patterns, mission-class
signatures, arbitration cases, and run index. Domain content is
schema-rejected. OPUS reads sibling memories (APIVR-Δ patterns,
SPECTRA episodic, ATLAS Memex) for composition decisions but never
writes to them.

**Evidence.** Xiong et al. (2025), cited in the APIVR-Δ paper,
demonstrates unbounded memory retention causes error proliferation.
The mitigation is structured, scoped memory. Each Eidolon already
owns its domain memory; duplicating it in OPUS would create two
sources of truth. Meta-level memory answers a different question
("what compositions work") without polluting domain stores.

**Rejected alternatives.**
- OPUS writes to sibling memories → ownership ambiguity; staleness.
- OPUS has no memory → loses composition-pattern recall; every run
  starts from first principles.
- Shared global memory across all Eidolons → blackboard pattern;
  Dossier 2 §10.1 lists this as an anti-pattern (context collision,
  unbounded accumulation).

### D8. FORGE callable only through OPUS

**Decision.** Downstream Eidolons signal OPUS when they hit a judgment
fork; OPUS opens an `[ARBITRATION]` and invokes FORGE. No direct
Eidolon → FORGE path.

**Evidence.** Project-level design choice in response to the user's
explicit decision in session: every FORGE call should be an
`[ARBITRATION]` OPUS accounts for. Preserves the invariant
"reasoning is a resource OPUS schedules" (from FORGE's own design
rationale). Simplifies budget accounting and provenance — every
FORGE invocation has a single caller.

**Trade-off.** Requires downstream Eidolons to signal (a new
capability). In v1.0, this signal is a specific marker or status in
their output artifact; OPUS detects it in Unfold. Future ESCL may
formalize the signal.

### D9. Schemas deferred to ESCL where practical

**Decision.** OPUS introduces three new schemas (`mission.v1`,
`composition.v1`, `run-report.v1`). Handoff briefs (`opus-to-*`) are
thin wrappers around existing Eidolon-native formats, not new schemas.

**Evidence.** Explicit project-level direction: the Eidolons
Standardized Communication Language (ESCL) is in research. Building
new handoff schemas now would create tech debt when ESCL lands. The
wrappers are pass-through scaffolding with a clear retirement path.

**Rejected alternative.** Define a full `opus-to-<member>.v1` schema
for every handoff → six new schemas to maintain, all of which become
pass-throughs when ESCL ships.

### D10. Bounded self-correction: 1 replan, 3 arbitrations

**Decision.** Maximum 1 `[REPLAN]` per run; maximum 3 `[ARBITRATION]`
invocations per run. Past these → `[ESCALATION]` to human.

**Evidence.** CorrectBench (2025, cited in the IDG rationale)
demonstrates unbounded self-correction loops degrade quality on
open-ended tasks. APIVR-Δ caps retries at 3 per category; IDG caps
revisions at 1. OPUS follows the same discipline, scaled to its
coordination role:
- 1 replan matches composition complexity (a full plan change is
  rare and expensive).
- 3 arbitrations matches FORGE's own complexity budget and the
  empirical observation that more than three disagreements usually
  signal a scope problem, not a decision problem.

### D11. Token budget working set ~2,900 tokens

**Decision.** Entry point (~1,100) + one skill (~900–1,300) + one
template (~400–700). Typical working set ~2,900 tokens; ceiling 3,500.

**Evidence.** Consistent with the roster: IDG ~2,200; ATLAS ~2,100;
FORGE ~2,550; APIVR-Δ ~4,350. OPUS is slightly heavier than IDG/ATLAS/
FORGE because the Plan skill must encode topology, budget, and policy
decisions — but still well under the APIVR-Δ envelope.

---

## 3. What was rejected from the research dossiers

| Claim / pattern | Why rejected |
|---|---|
| "LangGraph is becoming the universal standard" (Dossier 2 low-confidence appendix) | Low confidence; OPUS remains framework-agnostic. |
| "Long-context models obviate budgeting" (same) | Long-context has documented positional degradation (Liu et al.); budgeting remains necessary. |
| "Blackboard MAS will replace hierarchical orchestrators" | Governance and observability maturity of graph-based orchestrators still leads; blackboard is supported only inside `fan-out`'s merge step. |
| "Emergent adversarial coordination mitigations via formal verification" (Dossier 1 §11) | No robust formal method exists; OPUS uses schema validation + AAB + bounded delegation instead. |
| Gödelian self-validation rhetoric | See §1 above — replaced with practical diverse-judge patterns. |

---

## 4. What is genuinely new in OPUS

Most of OPUS's design is synthesis of existing patterns with one
significant contribution: **the Composition Plan as a first-class
hashable artifact**.

The Composition Plan is not quite the same as any single primitive
from the research literature:
- Not a LangGraph `StateGraph` (those are tightly coupled to LangGraph
  runtime).
- Not an Agent Contract (Agent-OS) — those describe a single agent,
  not a team.
- Not a Plan (AgentOrchestra) — those are task decompositions, not
  agent decompositions.

A Composition Plan is: a typed, schema-validated declaration of an
entire multi-agent run's structure, budgets, and governance. It's
deterministic (hashable → `plan_car`), replayable, and serves as
the Canonical Action Representation for the run-level AAB.

The second genuine contribution is the **partial-team graceful
degradation pattern** — the notion that every Eidolon must be
independently installable, and that OPUS's Plan phase must compose
around missing members (or refuse with actionable guidance). This is
a direct response to the project's explicit portability requirement
and does not appear in the research dossiers.

---

## 5. Canary mission coverage

Each mission in `evals/canary-missions.md` targets a specific invariant
or failure mode:

| Mission | Targets |
|---|---|
| CM-01 Bypass path | O-phase TRIVIAL triage; refusal to invoke roster |
| CM-02 Solo invocation | `solo` topology; partial-team capability |
| CM-03 Two-member pipeline | `hierarchical-sequential` with subset of full roster |
| CM-04 Full pipeline | Full roster; all invariants exercised |
| CM-05 Arbitration test | `[ARBITRATION]` path; FORGE integration |
| CM-06 Governance fail-closed | AAB DENY on critical path; `[ESCALATION]` |

The ≥80% pass target matches ATLAS's and is a minimum bar for any
published v1.x release.

---

## 6. Open design questions

Carried forward to v1.x:

- **ESCL integration.** When ready, brief wrappers collapse to
  pass-throughs; `composition.v1` may gain ESCL-native handoff fields.
- **Downstream → OPUS signaling.** How a downstream Eidolon signals
  OPUS it needs arbitration (marker in output? status code? new
  signal channel?). v1.0 uses a marker convention; v1.1+ may formalize.
- **Multi-user / multi-tenant runs.** Current design assumes a single
  human user / single project. Multi-tenant requires policy scoping
  and memory partitioning beyond v1.0.
- **Streaming runs.** Long-running compositions where the user wants
  mid-run signals. Current design is batch-complete-per-phase;
  streaming is an orthogonal concern.

---

*Design Rationale v1.0 — OPUS v1.0.0.*
