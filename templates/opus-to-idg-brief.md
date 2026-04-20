# OPUS → IDG brief

> A thin wrapper around IDG's native input. Once ESCL stabilizes, this
> file becomes a pass-through.

---

## Envelope (OPUS metadata)

```yaml
envelope:
  mission_id: MISSION-<id>
  plan_car: <hash>
  member_order: 4
  member_id: IDG-<run-instance>
  handoff_in_schema: [spec-bundle.v1, completion-report.v1]
  handoff_out_schema: document-bundle.v1
  required_status: [complete]
  budget:
    tokens: 15_000
    wall_clock_s: 300
  aab_policy_ref: composition.governance.aab_policy
  dispatch_ts: <iso8601>
```

---

## IDG input (native format)

```markdown
# IDG document request

**DOCUMENT_TYPE:** <chronicle | adr | runbook | change-narrative | postmortem | release-note>
**AUDIENCE:** <internal-engineering | external-user | operator | executive>
**LENGTH_TARGET:** <tokens or "default per document type">

**SOURCE CONTEXT:**
- Mission: <path to mission.md>
- Composition: <path to composition.v1.yaml>
- Spec: <path to member-outputs/spectra/>
- Completion report: <path to member-outputs/apivr-delta/completion-report-<id>.md>
- Scout report: <path to member-outputs/atlas/scout-report-<id>.md> (if available)
- Verdict(s): <paths to any FORGE verdicts>

**CITATION SOURCES (required):**
Every factual claim in the document must cite one of the upstream
artifacts above. Unanchored claims fail IDG's CHT gate.

**MUST INCLUDE:**
- <any specific decisions, actions, or gaps the user wants surfaced>

**MUST NOT INCLUDE:**
- Interpretation beyond what upstream artifacts support.
- New domain claims not present in the source context.
- Speculative future work (unless explicitly requested via an ACTION
  marker in the source).
```

---

## Notes

- IDG is optional in most compositions. It is added to the plan when
  the mission's `deliverable_type` is `document`, `run-archive`, or
  when the user explicitly asks for a narrative alongside a code
  change.
- IDG's CHT gate (Completeness / Helpfulness / Truthfulness) is
  enforced by IDG itself. OPUS validates the output schema but does
  not second-guess CHT.
- If IDG finds gaps in the source context (required information
  missing), it emits `[GAP]` markers. If gaps are critical, IDG may
  signal OPUS for arbitration or scope reduction.
