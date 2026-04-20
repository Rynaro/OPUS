# RUN REPORT — OPUS Phase S

> The single audit artifact for a completed OPUS run. Hard cap: 3500
> tokens. Schema: `schemas/run-report.v1.json`.

---

## 1. Mission recap

**MISSION-ID:** `<mission-id>`
**PLAN-CAR:** `<hash>`
**CREATED:** `<iso8601-of-mission>`
**SEALED:** `<iso8601-of-seal>`

**GOAL:** <verbatim from mission.md>
**DELIVERABLE_TYPE:** `<from mission.md>`
**RISK_CLASS:** `<from mission.md>`
**INTENT_CLASS:** `<from mission.md>`

---

## 2. Composition executed

**TOPOLOGY:** `<topology>`
**REPLANS:** `<n>`

| Order | Member | Required | Budget (tokens) | Actual (tokens) | Status |
|------:|--------|:--------:|----------------:|----------------:|:------:|
| 1 | ATLAS | ✓ | 30,000 | 24,120 | complete |
| 2 | SPECTRA | ✓ | 40,000 | 31,840 | complete |
| 3 | APIVR-Δ | ✓ | 80,000 | 72,300 | complete |
| 4 | IDG | — | 15,000 | 10,210 | complete |

If replanned, append a second table for the replan version.

---

## 3. Timeline

> Ordered list of structural markers emitted during the run. Prose
> between markers is narrative-free — only the event and its fields.

- `[MISSION]` `MISSION-<id>` · `<deliverable_type>` · `<risk_class>`
- `[COMPOSITION]` `plan_car=<hash>` · topology=`<topology>` · members=[…]
- `[HANDOFF]` OPUS → ATLAS · schema=`mission-brief.v1`
- `[CHECKPOINT]` CP-001
- `[AUTHORIZATION]` ATLAS:`read-only` → PERMIT
- `[CHECKPOINT]` CP-002 · ATLAS returned · status=complete
- `[HANDOFF]` OPUS → SPECTRA · schema=`scout-report.v1`
- `[CHECKPOINT]` CP-003
- `[ARBITRATION]` AR-01 · conflict=`fork` · to=FORGE · depth=standard
- `[CHECKPOINT]` CP-004 · FORGE returned · confidence=72%
- `[HANDOFF]` OPUS → APIVR-Δ · schema=`spec-bundle.v1`
- `[AUTHORIZATION]` APIVR-Δ:`scoped-file-edit` → PERMIT (scope: src/payment/**)
- `[AUTHORIZATION]` APIVR-Δ:`shell-side-effect` → DEFER → approved by human@<id>
- `[BUDGET-EVENT]` APIVR-Δ 80% of allocation consumed · WARN
- `[CHECKPOINT]` CP-N · APIVR-Δ returned · status=complete
- `[HANDOFF]` OPUS → IDG · schema=`completion-report.v1`
- `[CHECKPOINT]` CP-final · IDG returned · status=complete

---

## 4. Artifacts produced

| Member | Artifact | Schema | Path | Status |
|--------|----------|--------|------|:------:|
| ATLAS | scout-report-<id>.md | scout-report.v1 | `member-outputs/atlas/…` | complete |
| SPECTRA | spec-<id>/ | spec-bundle.v1 | `member-outputs/spectra/…` | complete |
| APIVR-Δ | completion-report-<id>.md | completion-report.v1 | `member-outputs/apivr-delta/…` | complete |
| FORGE | verdict-AR-01.md | verdict.v1 | `member-outputs/forge/…` | complete |
| IDG | document-<id>/ | document-bundle.v1 | `member-outputs/idg/…` | complete |
| OPUS | this report | run-report.v1 | `run-report.v1.md` | sealed |

---

## 5. Telemetry

```
phase      | tokens_in | tokens_out | wall_clock_s | handoffs | aab_decisions
O (Open)   | 520       | 310        | 8            | 0        | 0
P (Plan)   | 1,180     | 720        | 14           | 0        | 0
U (Unfold) | 138,000   | 22,400     | 3,520        | 6        | 14
S (Seal)   | 4,200     | 2,100      | 12           | 0        | 1
TOTAL      | 143,900   | 25,530     | 3,554        | 6        | 15

replans:        0   (max 1)
arbitrations:   1   (max 3)
escalations:    0
budget_hit_pct: 0.72
fold_ratio:     0.08
```

---

## 6. AAB decisions

| ID | Member | Action class | Decision | Approver | Ledger ref |
|----|--------|--------------|:--------:|:--------:|:----------:|
| AZ-01 | ATLAS | read-only | PERMIT | — | LGR-0001 |
| AZ-02 | SPECTRA | scoped-file-edit | PERMIT | — | LGR-0002 |
| AZ-03 | APIVR-Δ | scoped-file-edit | PERMIT | — | LGR-0003 |
| AZ-04 | APIVR-Δ | shell-side-effect | PERMIT (via DEFER→approved) | human@<id> | LGR-0004 |
| … | … | … | … | … | … |

All ledger entries are in `provenance-ledger.jsonl`; the hash chain was
verified intact at Seal.

---

## 7. Arbitrations

| ID | Trigger | From members | FORGE depth | Verdict confidence | Outcome |
|----|---------|--------------|:-----------:|-------------------:|---------|
| AR-01 | artifact_conflict_detected | [SPECTRA, APIVR-Δ] | standard | 72% | Constraint update applied |

For each arbitration, reference `member-outputs/forge/verdict-<AR-id>.md`.

---

## 8. Replans

None.

> If any, list each with `reason`, `delta`, `pre_plan_car`, `post_plan_car`.

---

## 9. Escalations

None.

> If any, list each with the unresolved issue, the context available,
> and the recommended human action.

---

## 10. Pending approvals

None.

> If any, list each `DEFER` that did not terminally resolve, with the
> approver channel and expected timeline.

---

## 11. Provenance summary

The primary deliverable (IDG's document bundle) claims trace back to:

- SPECTRA's spec-bundle.v1 (story IDs: STR-001…STR-007)
- APIVR-Δ's completion-report.v1 (verification results, test IDs)
- ATLAS's scout-report.v1 (findings: FINDING-012, FINDING-018)

Every claim in the Run Report references an artifact; every artifact
was produced by a member whose handoff is checkpointed; every AAB
decision cited exists in the ledger. Chain is intact.

---

## 12. Mission status

**STATUS:** `completed | partial | blocked | failed`

**Summary (one sentence, no interpretation):**
> "Mission completed: the retry feature was implemented, verified,
> and documented; one arbitration was required at the SPECTRA→APIVR-Δ
> handoff and resolved by FORGE."

---

## 13. Run archive

All artifacts for this mission live under:
`artifacts/OPUS/MISSION-<id>/`

The archive is immutable after Seal.

---

*Run Report v1 · sealed at `<iso8601>` · OPUS v1.0.0*
