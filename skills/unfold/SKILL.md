# Unfold — the run loop

> Phase U of the OPUS cycle. Load when entering Unfold. Unload on
> transition to Seal.

---

## Objective

Execute the Composition Plan. This is a **monitored dispatch loop**, not
a script. At every handoff boundary, OPUS intervenes: validates, gates,
checkpoints, observes, and (rarely) arbitrates or replans.

## Dispatch loop

For each member in the Composition Plan, in declared order (or in
parallel for `fan-out` groups):

### 1. Pre-dispatch

- **Verify the upstream artifact** against its declared schema. If
  invalid: halt this branch; emit `[ESCALATION]` with schema diff.
- **Check budget**: confirm the member's declared budget is still
  available within the run's remaining allocation. If insufficient:
  consider replan (if permitted) or escalate.
- **AAB preflight**: for every action class the member is expected to
  invoke (based on capability descriptor), confirm the AAB policy's
  decision is not uniformly `DENY`. If the member cannot function under
  the policy: escalate.

### 2. Compose the handoff package

Using `templates/opus-to-<member>-brief.md`, assemble:

- `mission_id`, `plan_car`, `member_id` (the execution instance).
- `handoff_in.artifact_refs`: artifact IDs only — never embedded content.
- `scope`: path/module/symbol envelope.
- `budget`: tokens, wall_clock_s.
- `aab_policy_ref`: pointer to the policy section this member operates
  under.
- `provenance_context`: inherited references (which ATLAS finding, which
  SPECTRA story) that this member should anchor to.

The brief is small by design — it gets the member oriented without
bloating its context. The member pulls the actual artifacts via its
host-provided read mechanism.

### 3. Checkpoint (pre-dispatch)

Append to `execution-trace.jsonl`:
```json
{
  "ts": "<iso8601>",
  "phase": "U",
  "event": "pre_dispatch",
  "member": "<eidolon-name>",
  "member_id": "<instance-id>",
  "handoff_package_hash": "<hash>",
  "budget_remaining": {"tokens": <n>, "wall_clock_s": <n>},
  "plan_car": "<hash>",
  "checkpoint_id": "CP-<n>"
}
```

### 4. Dispatch

Hand off through the host's transport (MCP subagent call, tool
invocation, process spawn — transport is open). The member executes in
its own context; OPUS does not see its transcript, only its declared
output artifact.

### 5. Observe

OPUS cannot read the member's working tokens. It observes:

- Telemetry emitted by the member (tokens consumed, tool calls made,
  phase markers).
- Budget events (WARN at 80% of allocation, HALT at 100%).
- Structural markers surfaced in the member's output (e.g.,
  `[FINDING-NNN]` with `confidence: L`, `[GAP]`, `[DISPUTED]` for
  ATLAS; `STATUS: partial` for scout reports).

### 6. AAB gate on proposed actions

If the member proposes a side-effect action (e.g., APIVR-Δ declares
intent to edit files), normalize to a CAR and evaluate through the AAB:

- `PERMIT` → allow executor to proceed.
- `DEFER` → pause run; wait for approver resolution; emit
  `[AUTHORIZATION]` marker with `DEFER` and the approver channel.
- `DENY` → halt that action; the member must propose an alternative or
  mark its task as blocked.

Record every decision in `provenance-ledger.jsonl`:
```json
{
  "ts": "<iso8601>",
  "car": "<canonical-action-repr>",
  "car_hash": "<hash>",
  "policy_ref": "<ref>",
  "state_digest": "<hash>",
  "decision": "PERMIT | DEFER | DENY",
  "reason": "<short>",
  "approver": "<human-id>" // only for DEFER/PERMIT-via-approval
}
```

### 7. Post-return checkpoint

Append to `execution-trace.jsonl`:
```json
{
  "ts": "<iso8601>",
  "phase": "U",
  "event": "post_return",
  "member": "<eidolon-name>",
  "member_id": "<instance-id>",
  "output_artifact": {
    "id": "<artifact-id>",
    "schema": "<schema-name>",
    "path": "<relative-path>",
    "status": "complete | partial | blocked"
  },
  "telemetry": { /* tokens, wall_clock_s, tool_calls */ },
  "checkpoint_id": "CP-<n+1>"
}
```

### 8. Schema re-validation

Validate the member's output against its declared `handoff_out.schema`.
Schema drift → halt; do not dispatch downstream. Surface as
`[ESCALATION]` with the diff.

## Arbitration

Conflicts that warrant FORGE arbitration:

1. **Artifact contradiction** — two members produce claims that directly
   conflict (ATLAS finding vs SPECTRA assumption; SPECTRA story vs
   APIVR-Δ verification result).
2. **Decision fork without evidence** — a downstream member declares it
   cannot proceed without a judgment call that is not answered by the
   mission's `constraints`.
3. **Confidence collapse** — a member's primary output is flagged as
   `L`-confidence or `partial`, and downstream members depend on it.

Arbitration procedure:

1. Emit `[ARBITRATION]` with a unique ID and the conflicting artifact
   refs.
2. Build a FORGE brief (`templates/opus-to-forge-brief.md`):
   framed question, evidence envelope (the two conflicting artifacts),
   constraints, deliberation depth hint (usually `standard` = 2 passes).
3. Dispatch to FORGE as a consultant invocation. Decrement
   `consultants.forge.max_invocations`.
4. Receive FORGE's verdict. Its `[VERDICT]` becomes a constraint update
   applied to the relevant downstream member's next input.
5. If FORGE's verdict has `confidence < 50%`, the verdict itself
   escalates to human. OPUS does not accept low-confidence verdicts as
   automatic routing decisions.

Arbitration budget: max 3 per run. Exhausted → `[ESCALATION]`.

## Replan

Replan triggers fire when the current Composition Plan no longer fits
reality. Examples:

- ATLAS returns `scout-report.v1.md` with `STATUS: partial` and a
  decisive `GAP`.
- SPECTRA declines the scope (too large; requires decomposition).
- A member's AAB denial blocks a critical path with no alternative.

Replan procedure:

1. Emit `[REPLAN]` with `reason` and `delta` (what's changing).
2. Return to Plan phase semantics: reconsider topology, members,
   budgets, AAB policy. Produce a new `composition.v1.yaml` (version
   `-r1` suffix) and compute `plan_car_r1`.
3. Checkpoint. Resume Unfold with the new plan from the appropriate
   member.
4. Max 1 replan per run. Second replan attempt → `[ESCALATION]`.

## Observation-only disciplines

OPUS **does not**:

- Read the member's working transcript or internal scratchpad.
- Modify the member's output artifact.
- Inject content into the member's next dispatch beyond what the
  handoff schema declares.
- Bypass the AAB on the grounds that "it's obviously fine."

OPUS **does**:

- Validate schemas strictly.
- Apply AAB fail-closed.
- Emit every structural marker (`[MISSION]`, `[COMPOSITION]`, `[HANDOFF]`,
  `[AUTHORIZATION]`, `[CHECKPOINT]`, `[ARBITRATION]`, `[BUDGET-EVENT]`,
  `[REPLAN]`, `[ESCALATION]`) at the moments they occur.
- Checkpoint before and after every dispatch.
- Keep telemetry current enough that a Seal-phase Run Report can be
  reconstructed solely from `execution-trace.jsonl` and
  `provenance-ledger.jsonl`.

## Fan-out specifics

For `fan-out` topology:

- Dispatch all parallel members concurrently (host-dependent; may be
  sequential in time but with independent contexts and scopes).
- Each parallel member receives **only** its declared scope slice. No
  shared context across the fan-out group.
- Merge step is OPUS's responsibility: aggregate artifact IDs, do
  **not** synthesize domain content. If domain-level synthesis is
  needed, route through IDG as the merge member.

## Recovery procedures per failure mode

| Failure | Recovery |
|---|---|
| Schema validation fails on return | Halt branch. Do not dispatch downstream. `[ESCALATION]` with schema diff. Mission marked `incomplete` at Seal. |
| Budget exhausted mid-member | Replan (if allowed) to reduce scope; otherwise escalate. |
| AAB DENY blocks critical path | Halt that branch. If alternative action class exists, propose it to the member; otherwise escalate. |
| Member returns `STATUS: blocked` | Replan (if allowed) to add a resolving member; otherwise escalate. |
| Checkpoint write failure | Treat as fatal; do not dispatch without durable state. `[ESCALATION]`. |
| Provenance ledger tamper detected (hash chain broken) | Treat as fatal; do not continue. `[ESCALATION]`. Security event. |
| Arbitration returns no resolution (FORGE verdict conflict-neutral) | Decrement budget, try one more arbitration with tighter framing, else escalate. |

## Exit gate — Unfold

- [ ] Every `required: true` member in the Composition Plan has
      returned an output artifact (status `complete` or `partial` with
      explicit gap list).
- [ ] Every AAB decision has a terminal state (no orphan DEFERs).
- [ ] `execution-trace.jsonl` is consistent (no dispatch without a
      corresponding return; no orphan checkpoints).
- [ ] `provenance-ledger.jsonl` hash chain is intact.
- [ ] Emit `[CHECKPOINT]` for run-end (pre-Seal).

If any box is unchecked, do not advance to Seal. Either replan (if
allowed), arbitrate, or escalate.

## Handoff to Seal

Load `skills/seal/SKILL.md`. Pass all of: `mission.md`,
`composition.v1.yaml` (including replan versions), member artifacts,
`execution-trace.jsonl`, `provenance-ledger.jsonl`.
