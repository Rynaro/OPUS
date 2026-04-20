# OPUS → FORGE brief

> A thin wrapper around FORGE's native input. Used for both
> `topology: consult` runs and in-pipeline `[ARBITRATION]` invocations.
> Once ESCL stabilizes, this file becomes a pass-through.

---

## Envelope (OPUS metadata)

```yaml
envelope:
  mission_id: MISSION-<id>
  plan_car: <hash>
  invocation_id: AR-<n> | CONSULT-<n>
  invocation_type: consult | arbitration
  handoff_in_schema: forge-brief.v1
  handoff_out_schema: verdict.v1
  required_status: [complete]
  budget:
    tokens: 8_000
    wall_clock_s: 180
  depth_hint: simple | standard | deep   # maps to FORGE's 1-3 reasoning passes
  aab_policy_ref: composition.governance.aab_policy   # FORGE only reads; most AAB classes are irrelevant
  dispatch_ts: <iso8601>
```

---

## FORGE input (native format)

```markdown
# FORGE brief

## Framed question

<one-sentence, falsifiable, bounded question>

Example: "Given that SPECTRA proposes saga-based coordination and
APIVR-Δ flagged saga as hard to test in this codebase, which approach
better satisfies our constraints: saga or event sourcing?"

## Success criteria

- The verdict must include reversal conditions.
- The verdict must list rejected alternatives with reasons.
- The verdict must declare a confidence score 0–100.
- Low-confidence verdicts (< 50%) trigger human escalation at OPUS.

## Evidence envelope

### Evidence item 1
- **Type:** <scout-finding | spec-section | code-observation | test-result | external>
- **Ref:** <artifact-id + optional anchor>
- **Reliability:** H | M | L
- **Summary (one sentence, no interpretation):** <…>

### Evidence item 2
…

### Evidence item N
…

## Constraints

- <explicit constraint from mission.md>
- <project-level non-negotiable rule>
- <budget / deadline / risk consideration>

## Hypotheses (optional seed)

If OPUS has seen similar arbitrations, it may seed FORGE with the prior
hypothesis vocabulary. FORGE is still required to generate ≥3 genuinely
distinct hypotheses of its own.

## Handoff preference

On verdict emission: `→ OPUS` (always — OPUS routes onward based on the
verdict's handoff recommendations).
```

---

## Notes

- FORGE is invoked **only through OPUS** in v1.0. If a downstream
  member (SPECTRA, APIVR-Δ, ATLAS) needs arbitration, it signals OPUS;
  OPUS opens the `[ARBITRATION]` and composes this brief.
- FORGE's verdict returns to OPUS. Its recommended handoffs
  (`→ SPECTRA`, `→ APIVR-Δ`, etc.) are suggestions for OPUS's next
  routing step — OPUS still applies AAB and budget checks before
  acting on them.
- Arbitration budget is capped at 3 per run. The 4th trigger forces
  `[ESCALATION]`.
- For `topology: consult` missions (FORGE-only), this brief is the
  primary handoff; no upstream member exists.
