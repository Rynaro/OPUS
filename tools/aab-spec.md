# OPUS-AAB Specification

> The Action Authorization Boundary for the Eidolons. A protocol-agnostic,
> non-bypassable, fail-closed execution control plane. Implementations are
> free to back these primitives with MCP servers, sidecars, proxies, or
> SDK-embedded enforcement — as long as the **guarantees** hold.
>
> Derived from and cites: Fatmi, *Faramesh: A Protocol-Agnostic Execution
> Control Plane for Autonomous Agent Systems*, arXiv:2601.17744, Jan 2026.
> `opus-aab` is a conformant implementation analogous to how `atlas-aci`
> implements the ATLAS ACI spec.

---

## 1. Guarantees (non-negotiable)

The AAB **must** guarantee, independently of model, vendor, host, or
transport:

| # | Guarantee | Violation consequence |
|---|-----------|-----------------------|
| G-1 | **Non-bypassability.** Every action with side effects flows through the AAB and receives a terminal decision before execution. | Implementation is non-conformant. |
| G-2 | **Determinism.** Given `(CAR, Policy, State)`, the decision is a pure function. Two evaluations with identical inputs produce identical outputs. | Audit and replay fail. |
| G-3 | **Fail-closed.** If the AAB cannot render a decision (crash, timeout, partition, ambiguity), the effective outcome is `DENY` or `DEFER`. No implicit execution. | Security property broken. |
| G-4 | **Replayability.** Decisions are bound to the canonical hash of the action; historical decisions can be replayed deterministically without re-running agent reasoning. | Reproducibility lost. |
| G-5 | **Provenance.** Every decision is recorded in an append-only, hash-chained ledger. Tampering is detectable. | Audit trail compromised. |
| G-6 | **Protocol independence.** AAB operates on CARs, not on wire protocols. MCP, A2A, JSON-RPC, process spawn, or any future transport — all equivalent. | Coupling introduced. |
| G-7 | **Policy/mechanism separation.** Policy authoring and enforcement mechanism are decoupled. Policies are data; the evaluator is a pure function. | Governance model broken. |

These are exactly the guarantees Faramesh specifies. OPUS-AAB inherits
them and adds Eidolons-specific enforcement for handoff schemas and
budget boundaries.

---

## 2. Primitives

### 2.1 Canonical Action Representation (CAR)

A CAR is the normalized, deterministic representation of an action. It
is computed by a side-effect-free canonicalization function applied to
whatever the calling Eidolon proposed.

**Fields (v1):**

| Field | Type | Description |
|-------|------|-------------|
| `actor` | string | Eidolon proposing the action (`ATLAS`, `SPECTRA`, `APIVR-Δ`, `FORGE`, `IDG`, `OPUS`) |
| `actor_instance` | string | Specific run instance, e.g., `APIVR-2026-0417-0a1b2c` |
| `target` | string | What the action touches (path, URL, symbol, command) |
| `operation` | string | Normalized verb (`read`, `write`, `execute`, `network`, `delete`, `commit`, `deploy`) |
| `parameters` | object | Canonicalized JSON parameters (key-sorted, types normalized) |
| `state_digest` | string | Hash of relevant state at action time (file contents being edited, repo HEAD, etc.) |
| `mission_id` | string | OPUS mission id |
| `plan_car` | string | Current composition plan's hash |
| `checkpoint_id` | string | Most recent ExecutionTrace checkpoint |

**Canonical hash:**

```
car_hash = H(canonical_serialize({
  actor, actor_instance, target, operation,
  parameters, state_digest,
  mission_id, plan_car, checkpoint_id
}))
```

`canonical_serialize` sorts keys, normalizes numeric types (no
`100.0` vs `100`), strips insignificant whitespace. Hash function: SHA-256
in v1.0 (upgradeable; policy can require others).

### 2.2 Policy

A policy maps `(action_class, context)` to `(decision, obligations)`.
Policies are declared in `composition.v1.yaml` under
`governance.action_classes` and composed from project-level overrides
(`.opus/config.yaml`).

Action classes (v1.0, bounded):
- `read-only`
- `scoped-file-edit`
- `unscoped-file-edit`
- `shell-side-effect`
- `git-commit`
- `git-push`
- `deploy`
- `external-network`

Decisions: `PERMIT | DEFER | DENY`.

Obligations (optional):
- `approver`: a named human or channel to which `DEFER` routes.
- `scope`: restricts a `PERMIT` to declared path globs, symbols, or
  URL patterns.
- `rate_limit`: max invocations per run or per time window.
- `prerequisites`: other decisions that must be `PERMIT` before this
  one is valid.

### 2.3 State

State is a snapshot sufficient for deterministic re-evaluation:

- Repository HEAD hash.
- Relevant file contents (for scoped-file-edit).
- Environment identifiers (project id, tenant id).
- ExecutionTrace checkpoint id.

State is **not** the whole world. It is the subset the policy needs to
reach a decision deterministically. Policies declare what state they
require; the harness assembles exactly that, no more.

### 2.4 Decision Artifact

Every decision produces an artifact:

```json
{
  "decision_id": "AZ-0042",
  "ts": "2026-04-17T22:00:00Z",
  "car_hash": "<hex>",
  "car_excerpt": {                        // full CAR stored separately
    "actor": "APIVR-Δ",
    "target": "src/payment/retry.rb",
    "operation": "write",
    "operation_class": "scoped-file-edit"
  },
  "policy_ref": "composition.governance.action_classes[1]",
  "state_digest": "<hex>",
  "decision": "PERMIT",
  "obligations_satisfied": ["scope: src/payment/**"],
  "approver": null,
  "reason": "within declared scope; balanced policy",
  "ledger_ref": "LGR-0042"
}
```

Decision artifacts are immutable. They are the only authorization an
executor is permitted to act on.

### 2.5 Provenance Ledger

Append-only, hash-chained log of decision artifacts:

```
entry_n.prev_hash = H(entry_{n-1})
entry_n.hash      = H(entry_n.decision_id + entry_n.car_hash + entry_n.decision + entry_n.prev_hash)
```

Any break in the chain is a fatal security event: Seal fails;
mission marked `failed`; escalation to human mandatory.

---

## 3. Evaluation semantics

```
evaluate(car, policy, state) → decision_artifact

  if car.operation_class not in policy.action_classes:
    return DENY, reason="unknown action class"

  rule = policy.action_classes[car.operation_class]

  if rule.decision == DENY:
    return DENY, reason=rule.reason

  if rule.decision == DEFER:
    return DEFER, approver=rule.approver

  if rule.decision == PERMIT:
    if rule.has("scope"):
      if not scope_match(car.target, rule.scope):
        return DENY, reason="outside declared scope"
    if rule.has("rate_limit"):
      if rate_exceeded(car, rule.rate_limit):
        return DEFER, approver="rate-limit-reset"
    if rule.has("prerequisites"):
      if not all_satisfied(rule.prerequisites):
        return DEFER, approver="prerequisite-chain"
    return PERMIT, obligations_satisfied=...
```

The evaluator is pure: no network I/O, no mutable state, no model
inference. It is a function of its inputs. This is what makes decisions
replayable and audit-safe.

---

## 4. Failure semantics

| Failure | Behavior |
|---------|----------|
| Governor crash / timeout | Pending decision → `DEFER` (if approver configured) or `DENY`. No implicit execution. |
| Network partition between actor and governor | Action fails closed: `DENY`. Retry on reconnection with fresh state digest. |
| Canonicalization ambiguity (malformed CAR) | `DENY` with diagnostic. |
| Policy evaluation throws | `DENY`. Treat as fatal for the run. Escalate. |
| Ledger write fails | Treat as fatal. No action is PERMITted until the ledger is consistent. |
| State digest unavailable | `DEFER` or `DENY` per policy strictness. Never default to PERMIT on missing state. |

---

## 5. Deployment models

OPUS-AAB can run in any of:

1. **SDK-embedded.** Canonicalization and evaluator are in-process with
   the orchestrator. Lowest latency. Suitable for single-user local
   runs.
2. **Sidecar / MCP server.** `opus-aab` runs as a separate process or
   container (analogous to `atlas-aci`). Orchestrator sends CARs via
   JSON-RPC; receives decisions. Better isolation.
3. **Proxy.** All tool invocations route through an authorization
   proxy. Orchestrator needn't know AAB exists directly; the proxy
   intercepts.
4. **Managed service.** Multi-tenant, hosted. Out of scope for v1.0
   self-hosted deployments but explicitly supported by the
   architecture.

The reference implementation (`opus-aab`) is model 2: an MCP server
with JSON-RPC tools:

```
opus-aab/
  tools/
    canonicalize        (input: proposed action → output: CAR)
    evaluate            (input: car + policy_ref → output: decision_artifact)
    record              (input: decision_artifact → output: ledger_ref)
    verify_chain        (input: ledger_range → output: {ok, breaks[]})
    replay              (input: historical car_hash → output: reproduced decision)
  resources/
    policy/<policy_ref>       (read-only policy documents)
    ledger/<ledger_ref>       (read-only ledger entries)
```

---

## 6. Non-primitives (explicit exclusions)

The AAB **does not**:

- Perform agent reasoning.
- Select which Eidolon to invoke. (That is OPUS's Plan phase.)
- Generate alternatives when DENY. (That is the actor's job.)
- Enforce semantic correctness. (Evaluation is policy-mechanical; it
  does not judge whether an action is *right*, only whether it is
  *authorized*.)

The AAB is an **execution boundary**. Semantic correctness is a
property of the Eidolon producing the action. Authorization is a
property of the policy evaluating it. The two concerns stay separate.

---

## 7. Conforming implementation

The reference implementation `opus-aab` exposes the primitives above
over MCP, mirroring the pattern established by `atlas-aci`. Its
enforcement module is the canonical example of how to apply G-1
through G-7 in a Python MCP server.

Implementations that expose any of the following to the actor's
context are **non-conformant**:
- A way to bypass the evaluator (`--force`, `--skip-auth`, etc.).
- A way to mutate decision artifacts after emission.
- A way to truncate or rewrite the provenance ledger.
- Any PERMIT path that does not pass through the pure evaluator.

---

## 8. Relationship to Faramesh

Faramesh (Fatmi, 2026) is the scientific foundation for AAB, CAR, and
the provenance-ledger pattern. OPUS-AAB is not a fork of Faramesh; it
is a **specialization** of the same primitives for the Eidolons
roster and its specific action classes.

The specialization:
- Adds Eidolon-specific action classes (`git-commit`, `scoped-file-edit`
  with path globs, etc.).
- Binds CARs to OPUS run identity (`mission_id`, `plan_car`,
  `checkpoint_id`).
- Integrates with OPUS's Composition Plan as the source of truth for
  policies.

Users who run Faramesh-core alongside `opus-aab` should expect the
two systems to interoperate cleanly (same primitives, same
guarantees).

---

## 9. Versioning

This spec follows semantic versioning. Breaking changes:
- Any change to the CAR schema fields.
- Any addition or removal of an action class.
- Any change to the decision vocabulary (`PERMIT | DEFER | DENY`).
- Any weakening of G-1 through G-7.

Minor changes:
- New optional CAR fields.
- New obligations.
- New deployment models.

Patches:
- Bug fixes in reference implementation.
- Clarifications in prose.

---

*OPUS-AAB spec v1.0.0 — reference implementation: `opus-aab`.*
