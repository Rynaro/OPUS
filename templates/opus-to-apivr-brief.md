# OPUS → APIVR-Δ brief

> A thin wrapper around APIVR-Δ's native input. Once ESCL stabilizes,
> this file becomes a pass-through.

---

## Envelope (OPUS metadata)

```yaml
envelope:
  mission_id: MISSION-<id>
  plan_car: <hash>
  member_order: 3
  member_id: APIVR-<run-instance>
  handoff_in_schema: spec-bundle.v1
  handoff_out_schema: completion-report.v1
  required_status: [complete]
  budget:
    tokens: 80_000
    wall_clock_s: 3_600
  aab_policy_ref: composition.governance.aab_policy
  dispatch_ts: <iso8601>
```

---

## APIVR-Δ input (native format)

```markdown
# APIVR-Δ task

**SOURCE:** SPECTRA spec bundle at
<path to artifacts/OPUS/MISSION-<id>/member-outputs/spectra/>

**COMPLEXITY:** <trivial | standard | complex | experimental> (from
SPECTRA's complexity score; APIVR-Δ's router re-evaluates)

**SCOPE:**
- Files in scope: <list>
- Files out of scope: <list>
- Tests to satisfy: <list of test IDs or paths>

**UPSTREAM EVIDENCE:**
- Scout report: <path> (if available)
- Pattern references: <pattern IDs from SPECTRA's Pattern phase>

**DELTA BUDGET:** APIVR-Δ's Delta phase may output advisory
normalization suggestions only; it will not implement them.

**DOWNSTREAM_RECIPIENT:** IDG (documentation, optional)
```

---

## Action class declarations

APIVR-Δ is expected to invoke these AAB action classes:

- `read-only` (always)
- `scoped-file-edit` (main work — within declared scope)
- `shell-side-effect` (running tests — gated per the balanced/restrictive
  profile)

APIVR-Δ must not invoke:
- `unscoped-file-edit` (outside declared scope)
- `git-commit`, `git-push` (these are human-approved operations in v1.0)
- `deploy`, `external-network` (banned by default AAB profiles)

If APIVR-Δ hits a design fork that its own methodology cannot resolve,
it signals OPUS for arbitration. It does not call FORGE directly.

---

## Retry budget

APIVR-Δ's methodology caps retries at 3 attempts per failure category.
On exhaustion, APIVR-Δ emits `attempts_exhausted: true` in its
completion report, which fires OPUS's `apivr.attempts_exhausted` replan
trigger.
