# OPUS → SPECTRA brief

> A thin wrapper around SPECTRA's native input. Once ESCL stabilizes,
> this file becomes a pass-through.

---

## Envelope (OPUS metadata)

```yaml
envelope:
  mission_id: MISSION-<id>
  plan_car: <hash>
  member_order: 2
  member_id: SPECTRA-<run-instance>
  handoff_in_schema: scout-report.v1    # or mission-brief.v1 if no prior ATLAS step
  handoff_out_schema: spec-bundle.v1
  required_status: [complete]
  budget:
    tokens: 40_000
    wall_clock_s: 1_200
  aab_policy_ref: composition.governance.aab_policy
  dispatch_ts: <iso8601>
```

---

## SPECTRA input (native format)

```markdown
# SPECTRA request

**INTENT:** <verbatim from mission.md: goal>
**INTENT_TYPE:** <IDEA | REQUEST | CHANGE | BUG_SPEC | STRATEGIC>
**COMPLEXITY_HINT:** <initial complexity score, if OPUS has a prior>

**CONSTRAINTS:** <verbatim from mission.md>

**UPSTREAM EVIDENCE:**
- Scout report: <path to artifacts/OPUS/MISSION-<id>/member-outputs/atlas/scout-report-<id>.md>
- Findings of particular interest: [FINDING-NNN, FINDING-NNN]
- Known gaps: [GAP-NNN]

**DELIVERABLE:** spec-bundle.v1 (Markdown + YAML + state JSON)

**DOWNSTREAM_RECIPIENT:** APIVR-Δ (builder class)

**BUDGET:** tokens=40000, wall_clock_s=1200
```

---

## Notes

- If this brief is dispatched without a prior ATLAS step (e.g., in a
  `solo → SPECTRA` composition), `UPSTREAM EVIDENCE` falls back to
  user-provided context and mission constraints.
- SPECTRA's `Explore` phase may identify judgment forks that warrant
  FORGE arbitration. If so, SPECTRA signals OPUS (it does not call
  FORGE directly); OPUS opens an `[ARBITRATION]`.
- SPECTRA's confidence < 0.5 on the primary plan fires the
  `spectra.confidence` replan trigger.
