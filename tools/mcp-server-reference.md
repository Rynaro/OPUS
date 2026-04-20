# opus-aab — MCP Server Reference Design

> A normative design sketch for the reference implementation of
> `tools/aab-spec.md`. Parallel to the role `atlas-aci` plays for the
> ATLAS ACI specification.
>
> This document specifies the **tool manifest** and **JSON-RPC
> contracts** that a conformant implementation should expose. The
> actual implementation (language, storage backend, transport details)
> is open.

---

## Purpose

The AAB specification (`tools/aab-spec.md`) defines the semantic
guarantees (G-1 through G-7) and primitive shapes (CAR, decision
artifact, policy, provenance ledger). `opus-aab` is the canonical MCP
server that exposes those primitives as tools an orchestrator harness
can call.

A project that wires an orchestrator (Claude Code, Cursor, OpenCode,
raw API) to `opus-aab` gets AAB enforcement for free. The
orchestrator's prompts and flow remain simple; the hard mechanical
invariants live in the MCP server.

---

## Tool manifest

A conformant `opus-aab` server exposes at least these tools, over
JSON-RPC 2.0 or the MCP transport equivalent:

### `canonicalize`

Normalize a proposed action into a deterministic CAR.

**Input:**
```json
{
  "actor": "APIVR-Δ",
  "actor_instance": "APIVR-2026-0417-0a1b2c",
  "target": "src/payment/retry.rb",
  "operation": "write",
  "parameters": {"new_content_hash": "abc123"},
  "state_digest": "def456",
  "mission_id": "MISSION-1a2b3c4d5e6f",
  "plan_car": "7a8b9c0d1e2f",
  "checkpoint_id": "CP-12"
}
```

**Output:**
```json
{
  "car": { /* fields above, sorted and normalized */ },
  "car_hash": "sha256:...",
  "operation_class": "scoped-file-edit"
}
```

**Errors:**
- `MALFORMED_CAR` — missing required field.
- `UNKNOWN_OPERATION` — operation verb not in the vocabulary.
- `UNKNOWN_ACTOR` — actor not in the installed-members manifest.

### `evaluate`

Evaluate a canonicalized action against a policy and state.

**Input:**
```json
{
  "car_hash": "sha256:...",
  "policy_ref": "composition.governance.action_classes[1]",
  "state_ref": "MISSION-1a2b3c4d5e6f#CP-12"
}
```

**Output:**
```json
{
  "decision_id": "AZ-0042",
  "car_hash": "sha256:...",
  "decision": "PERMIT",
  "policy_ref": "composition.governance.action_classes[1]",
  "obligations_satisfied": ["scope: src/payment/**"],
  "approver": null,
  "reason": "within declared scope; balanced policy",
  "ts": "2026-04-17T22:00:00Z"
}
```

**Errors:**
- `UNKNOWN_CAR` — CAR hash not registered via `canonicalize`.
- `UNKNOWN_POLICY_REF` — policy path does not resolve.
- `UNKNOWN_STATE_REF` — state reference not in the execution trace.
- `EVALUATION_FAILED` — evaluator threw. Fail-closed: returns a
  DENY decision artifact as the safe outcome.

### `record`

Append a decision artifact to the hash-chained provenance ledger.

**Input:** a decision artifact (as returned by `evaluate`).

**Output:**
```json
{
  "ledger_ref": "LGR-0042",
  "prev_hash": "sha256:...",
  "entry_hash": "sha256:..."
}
```

**Errors:**
- `LEDGER_WRITE_FAILED` — fatal. The harness must halt the run.
- `LEDGER_CHAIN_BROKEN` — tamper detected on the previous entry.
  Fatal. Security event.

### `verify_chain`

Verify hash-chain integrity over a range of ledger entries.

**Input:**
```json
{
  "from": "LGR-0000",
  "to": "LGR-0042"
}
```

**Output:**
```json
{
  "ok": true,
  "breaks": []
}
```
or on failure:
```json
{
  "ok": false,
  "breaks": [
    {"entry": "LGR-0017", "reason": "prev_hash mismatch"}
  ]
}
```

### `replay`

Deterministically reproduce a historical decision given the original
CAR, policy, and state. Used for audit and regression testing.

**Input:**
```json
{
  "car_hash": "sha256:...",
  "policy_ref": "composition.governance.action_classes[1]",
  "state_ref": "MISSION-1a2b3c4d5e6f#CP-12"
}
```

**Output:** the reproduced decision artifact. Must be byte-identical
to the originally recorded decision for the same inputs.

**Errors:**
- `NON_DETERMINISTIC_REPLAY` — reproduction diverged. Fatal
  security event; implies either a broken evaluator or tampered
  input.

---

## Server layout (suggested)

```
opus-aab/
├── pyproject.toml             # or equivalent for target language
├── src/opus_aab/
│   ├── server.py              # MCP/JSON-RPC server entry point
│   ├── canonicalize.py        # Pure canonicalization
│   ├── evaluator.py           # Pure policy evaluator
│   ├── ledger.py              # Append-only hash-chained storage
│   ├── policies.py            # Policy document loading & validation
│   ├── enforcement.py         # The mechanical invariants (G-1..G-7)
│   ├── telemetry.py           # Span emission
│   └── schemas/               # Local copies of OPUS schemas for fast validation
├── tests/
│   ├── test_determinism.py    # Same inputs → same outputs
│   ├── test_fail_closed.py    # Every ambiguity → DENY/DEFER
│   ├── test_chain_integrity.py
│   └── test_conformance.py    # Runs against the canary missions
└── README.md
```

The reference implementation should follow `atlas-aci`'s pattern:
pure functions at the core, enforcement decorators around them,
structured logging, and an explicit non-bypassable entry point
(`assert_authorized()`-style function that is the only way to reach
the executor).

---

## Deployment modes

Per `tools/aab-spec.md` §5:

1. **SDK-embedded** — link `opus-aab` as a library.
2. **MCP server / sidecar** — run `opus-aab` as a separate process.
   Recommended default.
3. **Proxy** — intercept all tool invocations from the orchestrator.
4. **Managed service** — hosted; out of scope for v1.0 self-hosted.

For mode 2, the MCP manifest looks like:

```json
{
  "name": "opus-aab",
  "version": "1.0.0",
  "tools": [
    "canonicalize",
    "evaluate",
    "record",
    "verify_chain",
    "replay"
  ],
  "resources": [
    "policy/*",
    "ledger/*"
  ]
}
```

Resources are read-only. Policies are loaded from the project's
`composition.v1.yaml` and any `.opus/config.yaml` overlays. Ledger
entries are served from whatever backend the implementation chose
(SQLite, append-only file, cloud blob store).

---

## Observability

The reference implementation should emit OpenTelemetry spans for every
tool call, with attributes:
- `opus.mission_id`
- `opus.plan_car`
- `opus.checkpoint_id`
- `opus.car_hash`
- `opus.decision`
- `opus.policy_ref`
- `opus.actor`
- `opus.operation_class`

These spans, plus the provenance ledger, are the two primary sources
for run reconstruction.

---

## Non-conformant behaviors (forbidden)

An implementation is **non-conformant** if it:
- Provides a `--force` / `--skip-auth` / `--bypass` flag or
  equivalent.
- Accepts raw action descriptors without canonicalization.
- Allows mutation of decision artifacts after emission.
- Allows truncation or rewriting of ledger entries.
- Returns PERMIT on ambiguity instead of DENY/DEFER.
- Evaluates policies non-deterministically (e.g., with LLM-as-a-judge
  inside the evaluator).

---

## Relationship to Faramesh

`faramesh/faramesh-core` is a more general implementation of the same
primitives. A conformant OPUS system may use Faramesh directly if the
operator configures it with the Eidolons action class vocabulary and
policy references. `opus-aab` exists as an Eidolons-native
implementation for the same reasons `atlas-aci` exists: tight coupling
to the roster's conventions, guaranteed schema compatibility, and a
shorter upgrade path when the spec evolves.

---

*opus-aab reference design v1.0 — normative for OPUS v1.0 spec.*
