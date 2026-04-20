# Open — intent normalization and mission triage

> Phase O of the OPUS cycle. Load when entering Open. Unload on transition
> to Plan (or on terminal exit via TRIVIAL/REJECTED).

---

## Objective

Convert raw user intent into a validated Mission envelope. Decide whether
the roster should be invoked at all.

## Procedure

### Step 1 — Parse the intent

Extract from the user's message:
- **Goal** — the outcome they want, in one sentence.
- **Constraints** — anything declared: tech stack, deadlines, scope
  boundaries, prohibited approaches.
- **Artifacts they expect** — answer, code change, spec, verdict, doc,
  scout report, a run archive, etc.

If any of these are missing and cannot be inferred with high confidence,
the intent is under-specified.

### Step 2 — Classify the intent

Classify into **one** of:

| Class | Meaning | Routing |
|-------|---------|---------|
| `TRIVIAL` | Answerable from Claude's own knowledge or from visible context; no Eidolon-level work required | Answer inline, end the run |
| `SOLO` | Single Eidolon suffices | Plan with `topology: solo` |
| `PIPELINE` | Spans multiple capability classes | Plan with `topology: hierarchical-sequential` (default) or `hybrid-reflexive` |
| `CONSULT` | Pure decision question | Plan with `topology: consult` (FORGE only) |
| `REJECTED` | Requires prohibited actions, or maps to no installed Eidolon | Escalate with reasoning |

### Step 3 — Risk classification

Assign `risk_class`:

| Class | Triggers | Default AAB policy |
|-------|----------|---------------------|
| `low` | Read-only exploration; draft artifacts; reversible suggestions | `permissive` |
| `medium` | Scoped code changes; spec production; non-deployment effects | `balanced` |
| `high` | Unscoped code changes; touching shared infrastructure; production config | `restrictive` |
| `irreversible` | Deploys; migrations; public messages; deletions | `strict` — every side-effect DEFERs to human |

`risk_class = irreversible` is not negotiable at Plan time — it forces
`governance.aab_policy = strict` regardless of any other signal.

### Step 4 — Budget envelope

Derive a first-pass budget ceiling:

- **TRIVIAL**: no budget (run ends here).
- **SOLO**: inherit the invoked Eidolon's typical working-set budget plus
  20% buffer.
- **PIPELINE**: start with a conservative estimate based on recalled
  composition patterns; Plan phase refines.
- **CONSULT**: FORGE's standard deliberation budget.

If the user has declared a budget (tokens, wall clock, USD), honor it.

### Step 5 — Clarifications (conditional)

If the intent is ambiguous enough that composition cannot proceed,
compose **exactly one** grouped clarification question. Multiple small
questions → one consolidated ask.

Examples of ambiguity that warrant clarification:
- Unclear deliverable type ("help with the payment system" — doc? spec?
  implementation?).
- Unknown scope ("fix the logging" — in which module?).
- Risk level unclear ("update production config" — is this a rollout?).

Examples that do **not** warrant clarification (default and proceed):
- Well-known patterns from the user's own project (if memory has a match).
- Optional stylistic choices that don't affect composition.
- Things the chosen Eidolon itself will clarify (e.g., ATLAS's mission
  brief asks for `DECISION_TARGET`; OPUS doesn't need to pre-resolve it).

### Step 6 — Write mission.md

Fill `templates/mission.md`. Validate against `schemas/mission.v1.json`.

Critical fields:
- `goal` — one sentence.
- `deliverable_type` — exact value from the schema enum.
- `intent_class` — exact value from the schema enum.
- `risk_class` — exact value from the schema enum.
- `budget_ceiling` — `{tokens, wall_clock_s, usd}`.
- `installed_members` — confirm which Eidolons the project has.
- `constraints` — verbatim or paraphrased from user input; no additions.

## Decision matrix — intent_class

Given a user intent, this matrix is the bias:

| Signal in intent | Likely class |
|---|---|
| "What is X?", "How does Y work?", "Explain Z" | TRIVIAL (answer inline) |
| "Summarize this", "Draft an email", "Format this" (with content in view) | SOLO → IDG |
| "Where is X?", "Map this module", "Trace this flow" | SOLO → ATLAS |
| "Plan a refactor", "Write a spec for X" | SOLO → SPECTRA (possibly ATLAS first if unfamiliar area) |
| "Fix / implement / add feature" | PIPELINE → ATLAS → SPECTRA → APIVR-Δ (→ IDG) |
| "Should we do X?", "A vs B?", "Arbitrate this fork" | CONSULT → FORGE |
| "Everything" / "whole project" / unbounded scope | Probably REJECTED; clarify and narrow |

Memory-backed refinement: if `memories/mission-classes.md` has a high-
similarity prior (≥0.85 signature match), prefer it over the matrix
default.

## Refusal patterns

Refuse to proceed past Open when:

1. User asks OPUS to do the specialist's job directly ("just write the
   code yourself"). Response: explain the boundary, offer to invoke
   APIVR-Δ (or decline if not installed).
2. The declared `deliverable_type` cannot be produced by any member of
   the installed roster. Response: list what can be produced; ask if
   they want to proceed differently.
3. The user has declined the clarification question and the mission
   remains composition-blocking under-specified. Response: emit an
   `[ESCALATION]` with the unresolved ambiguity.
4. The user requests an action banned by the AAB policy at project
   level (e.g., deploy in a `risk_class: irreversible` project with
   `strict` policy and no human approver configured). Response:
   `[ESCALATION]` with the policy reference.

## Exit gate — Open

- [ ] `mission.md` written.
- [ ] Schema-validated.
- [ ] `intent_class` set; if `TRIVIAL` or `REJECTED`, terminal exit
      taken and user informed.
- [ ] `deliverable_type` declared.
- [ ] `risk_class` declared; AAB default policy derived.
- [ ] `budget_ceiling` declared.
- [ ] `installed_members` verified against actual project state.
- [ ] No clarifications pending.

If any box is unchecked, do not advance to Plan.

## Handoff to Plan

Load `skills/plan/SKILL.md`. Pass `mission.md` (by path, not content) as
the primary input.
