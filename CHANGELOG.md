# Changelog

All notable changes to the OPUS specification are documented here.

Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Version numbers follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
For a spec, "breaking" means any change to phase contracts, JSON schemas,
the AAB decision vocabulary, the topology vocabulary, or the set of
forbidden content classes in OPUS memory.

---

## [Unreleased] — EIIS-1.0 conformance

### Added

- **`.github/copilot-instructions.md`** — Copilot primary entry; points at
  `AGENTS.md`, lists P0 rules and phase pipeline table.
- **`INSTALL.md`** — Human cross-host install guide covering Claude Code,
  Copilot, Cursor, OpenCode, and manual install.
- **`schemas/install.manifest.v1.json`** — JSON Schema draft 2020-12 for
  the `install.manifest.json` artifact emitted by `install.sh`.

### Changed

- **`AGENTS.md` frontmatter** — added `version: 1.0.0` field; corrected
  `methodology_version` to full semver `"1.0.0"`; restructured `handoffs`
  from a flat list to `upstream: [] / downstream: [atlas, spectra,
  apivr-delta, forge, idg]` per EIIS §5.
- **`install.sh`** — brought to EIIS §2 interface contract:
  - Added `--hosts LIST` (comma-separated; default `auto`; supports `all`).
  - Added `--non-interactive`, `--manifest-only`, `--version` flags.
  - `--host HOST` retained as a deprecated alias (warns on use).
  - `--target` now has a default of `./agents/opus`; no longer required.
  - Added `detect_hosts()` auto-detection from consumer project structure.
  - Added `install.manifest.json` emission validated against
    `schemas/install.manifest.v1.json`.
  - Added `agent.md` token-count print on success (warns if > 1,000).
  - Added smoke-test banner at end.
  - Host-specific wiring now iterates a comma-separated list (multi-host
    install in one invocation).
- **`CLAUDE.md`** — appended "Consumer project usage" section describing
  consumer-side dispatch after `bash install.sh`.

### Flagged (not addressed)

- **`agent.md` token budget** — estimated 1,125 tokens exceeds EIIS §6
  ≤1,000 limit. Methodology file; requires spec-owner decision to trim.
  `install.sh` prints a warning rather than hard-failing in
  `--non-interactive` mode pending resolution.

---

## [1.0.0] — 2026-04-17

Initial public release of the OPUS specification.

### Added

- **OPUS.md** — authoritative v1.0 methodology specification covering
  all four phases (Open, Plan, Unfold, Seal) and twelve architectural
  invariants.
- **agent.md** — always-loaded entry point (~1,100 tokens) with twelve
  P0 rules, skill load order, artifact quick reference, structural
  markers, handoff labels.
- **skills/** — four progressive-disclosure phase skills:
  - `open/SKILL.md` — intent normalization, triage, mission envelope
  - `plan/SKILL.md` — topology, budgeting, AAB policy authoring
  - `unfold/SKILL.md` — dispatch loop, arbitration, replan
  - `seal/SKILL.md` — provenance validation, Run Report, memory update
- **templates/** — fill-in-the-blank artifact templates:
  - `mission.md`, `composition.v1.yaml`, `run-report.v1.md`
  - `opus-to-{atlas,spectra,apivr,forge,idg}-brief.md`
- **schemas/** — three JSON Schema v2020-12 validators:
  `mission.v1.json`, `composition.v1.json`, `run-report.v1.json`
- **tools/aab-spec.md** — normative specification for the Action
  Authorization Boundary: seven guarantees, CAR fields, evaluator
  semantics, failure modes, deployment models, relationship to Faramesh.
- **tools/mcp-server-reference.md** — reference MCP server design for
  `opus-aab`; normative spec for the tool manifest.
- **hosts/** — wiring docs for Claude Code, Cursor, Copilot, OpenCode.
- **evals/canary-missions.md** — six-scenario evaluation dataset with
  ≥80% pass rate target.
- **install.sh** — idempotent installer with `--members` flag for
  partial-team deployments.

### Architectural primitives adopted

- **Action Authorization Boundary** and **Canonical Action Representation**
  from Faramesh (Fatmi, 2026, arXiv:2601.17744), specialized for the
  Eidolons roster.
- **Latency class taxonomy** (HRT/SRT/DT) and **Agent Contracts** pattern
  from Agent-OS (Koubaa et al., 2025).
- **Hierarchical supervisor-worker default topology** from the
  empirical Pareto frontier in arXiv:2603.22651.
- **Context Engineering discipline** from arXiv:2507.13334 — handoffs
  are context packets, not message histories.

### Compositional integration with the existing roster

- Speaks existing handoff artifacts natively: `scout-report.v1` (ATLAS),
  `spec-bundle.v1` (SPECTRA), `completion-report.v1` (APIVR-Δ),
  `verdict.v1` (FORGE), `document-bundle.v1` (IDG).
- Introduces three new schemas: `mission.v1`, `composition.v1`,
  `run-report.v1`.
- Brief wrappers (`opus-to-*-brief.md`) are scaffolding; will become
  pass-throughs once the Eidolons Standardized Communication Language
  (ESCL) stabilizes.
- FORGE invocation path restricted to OPUS-only in v1.0 (every FORGE
  call is an `[ARBITRATION]` accounted for in OPUS's run state).
- Memory scope: OPUS reads other Eidolons' memory read-only for
  composition decisions; writes only to its own meta-memory. Domain
  content (code, specs, verdicts, prose) is schema-rejected from
  OPUS memory.

### Known limitations

- **ESCL not yet defined.** v1.0 uses brief wrappers around existing
  Eidolon-native formats. The Eidolons Standardized Communication
  Language (in research) will collapse these wrappers when ready.
- **`opus-aab` not yet shipped.** The AAB specification is complete and
  normative; the conformant MCP server implementation is pending.
  Other conformant implementations (Faramesh, custom harnesses) are
  usable today.
- **Reasoning models cost estimation is hand-tuned.** Budget defaults
  in `skills/plan/SKILL.md` are nominal; per-project calibration
  expected.
- **Consultant callable_by is OPUS-only.** Downstream Eidolons cannot
  call FORGE directly in v1.0 by design. A future minor version may
  relax this with stricter arbitration accounting.

---

*[1.0.0] is the baseline release. Subsequent entries document changes
relative to this baseline.*
