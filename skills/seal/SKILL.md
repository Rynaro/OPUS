# Seal — run closure

> Phase S of the OPUS cycle. Load when entering Seal. Terminal phase.

---

## Objective

Close the run deterministically. Validate the provenance chain. Emit the
Run Report. Archive. Update OPUS memory (meta only, never domain).

## Procedure

### Step 1 — Provenance validation

Walk the Run Report's claim surface:

1. Every factual claim must reference at least one artifact ID.
2. Every referenced artifact ID must exist in
   `artifacts/OPUS/MISSION-<id>/`.
3. Every referenced artifact must have been produced by a member whose
   handoff was checkpointed in `execution-trace.jsonl`.
4. Every AAB decision cited must exist in `provenance-ledger.jsonl`
   with matching hash.

Any break in the chain → Seal fails. Mark the mission `incomplete` and
surface the break as an `[ESCALATION]` with the specific claim and
missing link. Do not emit a Run Report that passes off an unverifiable
claim as verified.

### Step 2 — Final AAB gate

Some members propose actions but don't execute them (e.g., IDG
recommends writing a changelog entry; APIVR-Δ proposes a deploy
command). Before Seal emits the Run Report, apply a final AAB pass to
any pending action:

- Normalize to CAR.
- Evaluate through the run's AAB policy.
- Record the decision.

Pending `DEFER` items are listed in the Run Report under "Pending
approvals" — they do not block Seal itself, but the mission's overall
status reflects their unresolved state.

### Step 3 — Assemble the Run Report

Populate `templates/run-report.v1.md`. Required sections:

1. **Mission recap** — verbatim from `mission.md`: goal, constraints,
   deliverable_type, risk_class, budget_ceiling.
2. **Composition** — the final version of `composition.v1.yaml`, with
   any replan history noted.
3. **Timeline** — ordered list of `[HANDOFF]`, `[AUTHORIZATION]`,
   `[ARBITRATION]`, `[BUDGET-EVENT]`, `[REPLAN]`, `[ESCALATION]`
   markers from the ExecutionTrace.
4. **Artifacts produced** — table of `member → artifact ID → schema →
   path → status`.
5. **Telemetry** — tokens, wall clock, budget hit %, fold ratio,
   replans, arbitrations, escalations.
6. **Provenance summary** — brief narrative of the claim chain for the
   primary deliverable.
7. **Pending approvals** — any `DEFER` items awaiting human resolution.
8. **Mission status** — one of `completed | partial | blocked | failed`
   with terse reasoning.

The Run Report is a summary, not a synthesis. No new domain claims. No
interpretation beyond the mechanical. If the user wants a narrative of
what happened, that is IDG's job; OPUS's Run Report is the audit
record.

### Step 4 — Archive

Final state of `artifacts/OPUS/MISSION-<id>/`:

```
artifacts/OPUS/MISSION-<id>/
├── mission.md
├── composition.v1.yaml
├── composition.v1.r1.yaml          (if replanned)
├── execution-trace.jsonl           (append-only)
├── provenance-ledger.jsonl         (append-only, hash-chained)
├── handoff-briefs/
│   ├── opus-to-atlas.<timestamp>.md
│   ├── opus-to-spectra.<timestamp>.md
│   └── ...
├── member-outputs/
│   ├── atlas/scout-report-<id>.md
│   ├── spectra/spec-<id>/...
│   ├── apivr-delta/completion-report-<id>.md
│   ├── forge/verdict-<id>.md
│   └── idg/document-<id>.md
└── run-report.v1.md
```

The archive directory is content-addressed; `MISSION-<id>` is
`H(mission.md + plan_car)[:12]`.

### Step 5 — Memory update

OPUS memory is **meta-level only**. Forbidden content: code, specs,
verdicts, prose, findings, domain facts. Memory schemas reject these.

Append to `memories/composition-patterns.md`:

```markdown
### <mission_signature_hash> — <topology> — <status>
- **Mission class**: <intent_class>
- **Deliverable type**: <deliverable_type>
- **Risk class**: <risk_class>
- **Topology**: <topology>
- **Members**: [ATLAS, SPECTRA, APIVR-Δ, IDG]
- **Budget ceiling**: {tokens, wall_clock_s, usd}
- **Budget actuals**: {tokens, wall_clock_s} as percentages
- **Gates**: {dispatched, returned, aab_decisions, arbitrations, replans}
- **Status**: completed | partial | blocked | failed
- **Lesson** (one sentence, meta-level): e.g., "ATLAS→SPECTRA handoff
  failed schema validation twice; consider pre-dispatch schema warm-up."
- **Run ref**: MISSION-<id>
```

Append to `memories/mission-classes.md` if the mission introduced a new
signature:

```markdown
### <signature>
- **Canonical phrasing**: <verb + deliverable_type + object-class>
- **Maps to**: <intent_class>
- **Example**: "<abbreviated user intent>"
- **Runs observed**: <count>
```

Append to `memories/arbitration-cases.md` for each FORGE invocation:

```markdown
### <case_id> — <conflict_shape>
- **Conflicting members**: [<member-a>, <member-b>]
- **Conflict shape**: <taxonomy — e.g., contradiction | fork | confidence-collapse>
- **FORGE depth used**: <standard | deep>
- **Resolution**: <verdict-summary-at-meta-level, no domain content>
- **Confidence**: <forge-confidence>
- **Run ref**: MISSION-<id>
```

Append to `memories/run-index.md`:

```markdown
| MISSION-<id> | <date> | <topology> | <status> | <deliverable_type> |
```

### Step 6 — Consolidate (if thresholds hit)

- `composition-patterns.md` ≥ 50 entries → merge entries sharing
  (topology, deliverable_type), retain one exemplar per pattern.
- `mission-classes.md` ≥ 30 entries → merge entries with signature
  similarity ≥ 0.90.
- `arbitration-cases.md` ≥ 20 entries → deduplicate by conflict_shape,
  retain highest-confidence resolution per shape.
- `run-index.md` ≥ 100 entries → archive oldest entries to
  `memories/archive/run-index-<date-range>.md`.

### Step 7 — Emit telemetry

If the host supports OpenTelemetry, emit the run's spans (one per
phase) with attributes from the Run Report's telemetry section. Local
log files are written regardless.

## Exit gate — Seal (terminal)

- [ ] Provenance chain validated. Every Run Report claim has an
      artifact reference. Every reference resolves. Every ledger entry's
      hash chain is intact.
- [ ] Final AAB gate applied. No orphan `DEFER` items without listed
      approvers.
- [ ] `run-report.v1.md` written, schema-validated, archived.
- [ ] `artifacts/OPUS/MISSION-<id>/` complete per the archive layout.
- [ ] Memory updated: composition pattern appended; mission-class
      updated if new signature; arbitration cases appended if any;
      run-index updated.
- [ ] No domain content entered OPUS memory (schema check).
- [ ] Mission status declared.

If any box is unchecked, Seal does not complete. The run is marked
`partial` and the unresolved issues are surfaced to the human.

## Post-Seal

The run is immutable after Seal. Subsequent user questions about "what
happened" are answered by reading the Run Report and member artifacts —
never by regenerating the reasoning.
