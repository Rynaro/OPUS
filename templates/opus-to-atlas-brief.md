# OPUS → ATLAS brief

> A thin wrapper around ATLAS's native `mission-brief.v1`. OPUS fills
> the ATLAS-shaped fields from the OPUS mission + composition plan.
> Once the Eidolons Standardized Communication Language (ESCL) is in
> place, this file becomes a pass-through.

---

## Envelope (OPUS metadata)

```yaml
envelope:
  mission_id: MISSION-<id>
  plan_car: <hash>
  member_order: 1
  member_id: ATLAS-<run-instance>
  handoff_in_schema: mission-brief.v1
  handoff_out_schema: scout-report.v1
  required_status: [complete, partial]
  budget:
    tokens: 30_000
    wall_clock_s: 600
  aab_policy_ref: composition.governance.aab_policy
  dispatch_ts: <iso8601>
```

---

## ATLAS mission brief (native format)

```markdown
# Mission brief — <ATLAS-mission-slug>

**DECISION_TARGET:** <one-sentence, decision-quality-oriented question>

**SCOPE:** <globs / paths / modules>
- In scope: <list>
- Out of scope: <list>

**CONTEXT:** <what is already known; any scout reports or docs to
consult>

**SUB-QUESTIONS:** (the ATLAS DT breakdown)
- DT-1: <sub-question>
- DT-2: <sub-question>
- DT-3: <sub-question>

**STOP CONDITIONS:** ATLAS halts when DECISION_TARGET is answered with
H/M confidence for each sub-question, or when three L-confidence probes
exhaust the budget for one sub-question.

**HANDOFF PREFERENCE:** primary_recipient = SPECTRA, fallback = human.
```

---

## Notes

- Do not embed full upstream artifact content here; reference by path
  or artifact ID only.
- OPUS enforces the ATLAS schema at return; schema drift halts the
  run.
- If ATLAS returns `STATUS: partial` with critical gaps, this fires
  the `atlas.scout_report.status == "partial"` replan trigger.
