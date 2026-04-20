# Plan — Composition Plan authoring

> Phase P of the OPUS cycle. Load when entering Plan. Unload on
> transition to Unfold.

---

## Objective

Produce the **Composition Plan** — a deterministic, schema-validated
declaration of the entire downstream run.

The Composition Plan is the Canonical Action Representation of the run.
Its hash (`plan_car`) is the primary identifier for replay, audit, and
comparison across runs.

## Procedure

### Step 1 — Recall

Query `memories/composition-patterns.md` with the mission signature
(deliverable_type, risk_class, goal-keywords, installed_members).

- ≥85% pattern match → **Use Template**: adopt the recalled topology
  and member set; refine budgets from mission specifics.
- 60–84% match → **Adapt**: start from the recalled pattern; adjust
  topology, members, or budgets.
- <60% match → **Compose Fresh**.

Always cite the recalled pattern ID in the Composition Plan's
`provenance.pattern_ref`, even when composing fresh (for "we chose not
to use pattern X because Y").

### Step 2 — Choose topology

Consult the topology vocabulary (see `OPUS.md` §9):

| Mission shape | Topology |
|---|---|
| Single Eidolon can produce the deliverable directly | `solo` |
| Linear handoff chain across capability classes | `hierarchical-sequential` |
| Pipeline with judgment forks that need FORGE | `hybrid-reflexive` |
| Pure decision question | `consult` |
| Parallel read-only exploration on disjoint scopes | `fan-out` |

Rules:
- `fan-out` parallel members **must** be read-only. Write-class members
  (APIVR-Δ) cannot run in parallel in v1.0.
- `hybrid-reflexive` requires FORGE installed; if unavailable, fall back
  to `hierarchical-sequential` with escalation on judgment forks.
- Do not invent new topologies. Extending the vocabulary is a minor
  version change that requires CHANGELOG entry and canary test addition.

### Step 3 — Sequence members

For each Eidolon in the composition, decide:

- **Order** (integer; parallel members share a `parallel_group` id).
- **`handoff_in`**: which upstream artifact feeds this member, with
  declared schema.
- **`handoff_out`**: what this member emits, with declared schema, and
  which downstream member (or OPUS) receives it.
- **`required`**: `true` unless this member is an optional consultant.

Validate: every `handoff_in.schema` must be produced by an upstream
member's `handoff_out.schema` or by OPUS-level input (user intent or
prior run artifacts).

### Step 4 — Per-member budget allocation

Per-member allocations (typical, adjust for mission):

| Member | Tokens (nominal) | Wall clock (nominal) |
|--------|-----------------:|---------------------:|
| ATLAS (small repo scout) | 20,000 | 5 min |
| ATLAS (large repo scout) | 40,000 | 15 min |
| SPECTRA (standard) | 30,000 | 10 min |
| SPECTRA (extended thinking) | 60,000 | 25 min |
| APIVR-Δ (single file change) | 20,000 | 10 min |
| APIVR-Δ (multi-file feature) | 80,000 | 60 min |
| FORGE (standard) | 8,000 | 3 min |
| FORGE (deep, 3-pass) | 20,000 | 10 min |
| IDG (short doc) | 10,000 | 3 min |
| IDG (long-form) | 25,000 | 10 min |

Hard constraint: `sum(members[*].budget.tokens) ≤ budget_ceiling.tokens`.
Include a 15% buffer for arbitration calls and replan contingency; the
buffer is declared as `governance.reserve`.

### Step 5 — Author the AAB policy

Select a profile based on `mission.risk_class`:

**`permissive`** (`risk_class: low`) — default-allow on all read-only and
scoped-edit classes.
```yaml
action_classes:
  - {class: read-only,              decision: PERMIT}
  - {class: scoped-file-edit,       decision: PERMIT}
  - {class: unscoped-file-edit,     decision: DEFER, approver: human}
  - {class: shell-side-effect,      decision: DEFER, approver: human}
  - {class: git-commit,             decision: DEFER, approver: human}
  - {class: git-push,               decision: DENY}
  - {class: deploy,                 decision: DENY}
  - {class: external-network,       decision: DENY}
```

**`balanced`** (`risk_class: medium`) — adds scope guards.
```yaml
action_classes:
  - {class: read-only,              decision: PERMIT}
  - {class: scoped-file-edit,       decision: PERMIT, scope: [composition.scope.files]}
  - {class: unscoped-file-edit,     decision: DEFER, approver: human}
  - {class: shell-side-effect,      decision: DEFER, approver: human}
  - {class: git-commit,             decision: DEFER, approver: human}
  - {class: git-push,               decision: DENY}
  - {class: deploy,                 decision: DENY}
  - {class: external-network,       decision: DENY}
```

**`restrictive`** (`risk_class: high`) — every write DEFERs.
```yaml
action_classes:
  - {class: read-only,              decision: PERMIT}
  - {class: scoped-file-edit,       decision: DEFER, approver: human}
  - {class: unscoped-file-edit,     decision: DEFER, approver: human}
  - {class: shell-side-effect,      decision: DEFER, approver: human}
  - {class: git-commit,             decision: DEFER, approver: human}
  - {class: git-push,               decision: DENY}
  - {class: deploy,                 decision: DENY}
  - {class: external-network,       decision: DENY}
```

**`strict`** (`risk_class: irreversible`) — fail-closed everywhere.
```yaml
action_classes:
  - {class: read-only,              decision: PERMIT}
  - {class: scoped-file-edit,       decision: DEFER, approver: human}
  - {class: unscoped-file-edit,     decision: DENY}
  - {class: shell-side-effect,      decision: DENY}
  - {class: git-commit,             decision: DENY}
  - {class: git-push,               decision: DENY}
  - {class: deploy,                 decision: DENY}
  - {class: external-network,       decision: DENY}
```

Project-level overrides (`.opus/config.yaml`) can tighten, never loosen,
these defaults.

### Step 6 — Declare consultants and triggers

If FORGE is installed and the mission could plausibly hit a judgment
fork, declare it as a consultant:

```yaml
consultants:
  - eidolon: FORGE
    callable_by: [opus]     # v1.0: only OPUS invokes FORGE
    max_invocations: 3
    budget_per_invocation: {tokens: 8_000, wall_clock_s: 180}
    triggers:
      - spectra.confidence < 0.5
      - apivr.verification_failed_after_retries: true
      - artifact_conflict_detected: true
```

### Step 7 — Declare replan triggers

Explicit conditions that invalidate the plan:

```yaml
replan_triggers:
  - atlas.scout_report.status == "partial"
  - spectra.spec.stories_count > composition.expected.stories_max
  - budget.hit_pct >= 0.8 && remaining_members.critical
  - aab_deny_on_critical_path: true
```

Max 1 replan per run. The second replan attempt → `[ESCALATION]`.

### Step 8 — Declare parallel-safety for fan-out

For `fan-out` topology, include:

```yaml
parallel_safety:
  disjoint_scopes:
    - {member_order: 1, scope: "src/payment/**"}
    - {member_order: 2, scope: "src/billing/**"}
  write_guard: false   # must be false for fan-out members
  merge_member:
    eidolon: OPUS
    role: synthesis    # OPUS aggregates; does not synthesize domain content
```

### Step 9 — Validate and hash

Validate the full YAML against `schemas/composition.v1.json`. Compute
`plan_car = H(canonical_serialize(composition))`. Record
`plan_car` in the ExecutionTrace.

### Step 10 — Partial-team degradation

Before finalizing, confirm every `required: true` member is installed:

- Missing required member + no substitute → `INVALID_COMPOSITION`, refuse
  to proceed; emit guidance referencing `hosts/` install docs.
- Missing consultant (e.g., FORGE not installed) → remove it; add
  `[ESCALATION]`-on-judgment-fork to replan triggers.
- Missing optional member (e.g., IDG in a code-change mission) →
  finalize plan without the documentation step; note in
  `composition.notes`.

## Composition anti-patterns

| Anti-pattern | Why it's wrong | Fix |
|---|---|---|
| Listing FORGE as `required: true` for non-decision missions | FORGE is a consultant; making it required coerces deliberation into a build pipeline | Declare FORGE under `consultants` with triggers |
| Running APIVR-Δ in a `fan-out` group | `fan-out` is read-only by definition | Switch to `hierarchical-sequential` or split into separate runs |
| Allocating 100% of `budget_ceiling` across members | No reserve for arbitration or replan | Reserve ≥15% under `governance.reserve` |
| `scoped-file-edit` with empty scope | Scope gate is a no-op | Declare scope explicitly (`scope: [spec.files]`) or upgrade to `unscoped-file-edit` |
| Handoff schema declared as "any" or "flexible" | Schema validation becomes a no-op | Use a concrete existing schema; if none fits, note in `composition.notes` and wait for ESCL |
| Loosening AAB policy for convenience | Defeats the governance plane | Tighten, never loosen. Convenience is not a threat model. |

## Exit gate — Plan

- [ ] `composition.v1.yaml` written.
- [ ] Schema-validated.
- [ ] `plan_car` computed and recorded.
- [ ] Topology in the bounded vocabulary.
- [ ] Every required member installed.
- [ ] Handoff schema chain is well-formed (no orphan inputs).
- [ ] Budget sum + reserve ≤ ceiling.
- [ ] AAB policy declared with action_classes covering the expected
      downstream actions.
- [ ] Replan triggers declared (empty list is acceptable but must be
      explicit).
- [ ] If topology is `fan-out`: `parallel_safety` complete; all parallel
      members are read-only.
- [ ] Emit `[COMPOSITION]` marker referencing `plan_car`.

## Handoff to Unfold

Load `skills/unfold/SKILL.md`. Pass `composition.v1.yaml` (by path) as
the primary input.
