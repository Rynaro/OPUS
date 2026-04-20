# MISSION — OPUS Phase O

> The normalized user intent. Written in Open; read by Plan and every
> downstream phase. Schema: `schemas/mission.v1.json`.

---

## Identity

**MISSION-ID:** `MISSION-<content-hash-[:12]>`
**CREATED:** `<iso8601>`
**USER-REF:** `<optional pointer to user message>`

---

## Goal

One sentence. Imperative. Concrete outcome.

> *Example:* "Implement exponential-backoff retry for the payment-
> intake pipeline, with a cap of 5 retries and jittered delay."

---

## Constraints

- Technology: `<declared or inferred stack>`
- Scope: `<files / modules / services this mission may touch>`
- Out-of-scope: `<explicit exclusions>`
- Deadlines: `<if any>`
- Non-negotiable rules: `<e.g., no schema migrations in this mission>`
- Policy: `<corporate, compliance, or project-level policy references>`

If a constraint cannot be honored by any installed member, surface that
now — do not advance to Plan hoping for the best.

---

## Deliverable type

One of:

- `answer` — inline response, no persistent artifact
- `scout-report` — ATLAS's scout-report.v1.md
- `spec` — SPECTRA's spec bundle (MD + YAML + state JSON)
- `code-change` — APIVR-Δ's completion-report.v1.md + source diff
- `verdict` — FORGE's verdict.v1.md
- `document` — IDG's document bundle
- `run-archive` — the full artifacts/OPUS/MISSION-<id>/ tree

---

## Risk class

One of:

- `low` — read-only or fully reversible
- `medium` — scoped, reversible changes
- `high` — unscoped or shared-infra changes
- `irreversible` — deploys, migrations, public messages, deletions

AAB policy derives from this. `irreversible` forces `strict` regardless
of any other setting.

---

## Intent class

One of:

- `TRIVIAL` — answerable inline; no Eidolon required. Run terminates.
- `SOLO` — one Eidolon suffices.
- `PIPELINE` — multiple capability classes required.
- `CONSULT` — pure decision question; FORGE-only.
- `REJECTED` — cannot be honored; run terminates with reasoning.

---

## Budget ceiling

```yaml
budget_ceiling:
  tokens: <n>
  wall_clock_s: <n>
  usd: <float>
```

Includes a ≥15% reserve for arbitration and replan contingency
(accounted for in Plan's `governance.reserve`).

---

## Installed members

Confirm against the project manifest:

- `ATLAS`: `<installed | not-installed>` — `<path or note>`
- `SPECTRA`: `<installed | not-installed>` — `<path or note>`
- `APIVR-Δ`: `<installed | not-installed>` — `<path or note>`
- `FORGE`: `<installed | not-installed>` — `<path or note>`
- `IDG`: `<installed | not-installed>` — `<path or note>`

If a required member is missing, either:
- Adjust the composition in Plan to work around it.
- Mark the mission `REJECTED` if no viable substitute exists.
- Propose installation (point at `hosts/<host>.md`) to the user.

---

## Clarifications needed

If non-empty, run halts and OPUS asks exactly **one** grouped
clarification question. No guessing, no partial composition on
speculative answers.

```yaml
clarifications_needed:
  - <short question>
  - <short question>
```

---

## Provenance context (optional)

References to prior runs, artifacts, or documents this mission should
inherit context from.

```yaml
provenance_context:
  prior_runs: [MISSION-<id>, ...]
  prior_artifacts: [<artifact-ref>, ...]
  user_context_refs: [<uri>, ...]
```

---

## Notes

Anything Plan needs that doesn't fit above. Keep terse — this is input
for composition, not a specification.
