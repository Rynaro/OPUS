# EIIS-1.0 Gap Analysis — OPUS

**Date:** 2026-04-20
**Source:** `01-scout.md`

---

## Gap Table

| Gap ID | File | Class | Severity | Reason | Proposed Action |
|--------|------|-------|----------|--------|-----------------|
| GAP-01 | `.github/copilot-instructions.md` | CREATE | blocker | Required by EIIS §1; Copilot host cannot auto-discover Eidolon without it | Create from EIIS template: pointer to `AGENTS.md`, P0 rules, phase table |
| GAP-02 | `INSTALL.md` | CREATE | major | Required by EIIS §1 as human cross-host install guide | Create: covers all four hosts, `install.sh` usage, manual fallback |
| GAP-03 | `schemas/install.manifest.v1.json` | CREATE | blocker | Required by EIIS §3; installer must validate manifest against this schema | Create the exact JSON Schema from EIIS §3 |
| GAP-04 | `AGENTS.md` (frontmatter) | PATCH | major | Missing `version` field; flat `handoffs` list instead of `upstream`/`downstream`; `methodology_version` not full semver | Append/replace frontmatter block: add `version: 1.0.0`, restructure `handoffs` to `upstream`/`downstream`, fix `methodology_version` to `"1.0.0"` |
| GAP-05 | `install.sh` (flags + behavior) | PATCH | blocker | Missing `--hosts LIST`, `--non-interactive`, `--manifest-only`, `--version`; no default for `--target`; no manifest emission; no token print; no smoke test | Patch arg-parsing block, add manifest emission, add token print, add smoke test banner |
| GAP-06 | `CLAUDE.md` | PATCH | minor | Missing "Consumer project usage" section per EIIS template | Append section describing consumer-side dispatch after `bash install.sh` |
| GAP-07 | `agent.md` (token budget) | FLAG | major | 1,125 estimated tokens exceeds EIIS §6 ≤1,000 limit; methodology file — cannot edit per EIIS rule 3 | Human decision required: trim agent.md OR accept non-interactive failure for budget check; install.sh patch will measure and warn but not enforce hard failure |

---

## Classification Notes

### GAP-01 — CREATE `.github/copilot-instructions.md`
Severity **blocker**: without this file, Copilot hosts in consumer projects get no Eidolon instructions. The `.github/` directory already exists (has `ISSUE_TEMPLATE/`), so only the file needs to be created. Content lifted from EIIS template with OPUS-specific P0 rules and phase pipeline.

### GAP-02 — CREATE `INSTALL.md`
Severity **major**: the README mentions `install.sh` but there is no standalone human-readable cross-host guide. EIIS §1 requires it. Consumer developers need step-by-step instructions for each host.

### GAP-03 — CREATE `schemas/install.manifest.v1.json`
Severity **blocker**: the `install.sh` PATCH (GAP-05) must emit `install.manifest.json` that validates against this schema. The schema must exist in the repo for downstream validators and the meta-installer. Content is the exact JSON Schema specified in EIIS §3.

### GAP-04 — PATCH `AGENTS.md`
Severity **major**: The `version` field is required by EIIS §5 for meta-installer composition (`eidolons-init` reads this to detect version drift). The `handoffs` structure must split into `upstream`/`downstream` for graph topology discovery. This is a frontmatter-only change — no body content modification needed. The `handoffs` semantic: OPUS has no upstream Eidolons (it is the top-level orchestrator); downstream = all five roster members.

### GAP-05 — PATCH `install.sh`
Severity **blocker**: the install surface is the primary mechanism for consumer integration. Missing `--non-interactive` breaks meta-installer composition (`eidolons-init` requires it). Missing `--manifest-only` breaks manifest-diff workflows. Missing `--version` breaks version checks. Missing manifest emission means consumers cannot verify what was installed. The existing copy-files logic and host-specific wiring will be preserved — only the arg-parsing preamble, manifest block, token-count block, and smoke-test block need patching.

Strategy: patch in layers:
1. Add `--hosts LIST` alongside existing `--host HOST` (both honored; `--hosts` takes precedence; `--host` becomes a legacy alias with deprecation notice)
2. Add `--non-interactive`, `--manifest-only`, `--version` to arg parser
3. Add default for `--target` → `./agents/opus`
4. Add manifest emission block after existing copy logic
5. Add token count measurement and print
6. Add smoke test banner

### GAP-06 — PATCH `CLAUDE.md`
Severity **minor**: EIIS template expects a "Consumer project usage" section. Current CLAUDE.md is a dev guide and lacks this. Append only — do not modify existing development guidance sections.

### GAP-07 — FLAG `agent.md`
Cannot edit methodology file. Two options for human:
1. Trim `agent.md` to ≤1,000 tokens (requires methodology content decision).
2. Accept that `install.sh --non-interactive` will print a warning but not hard-fail (we'll implement it as a warning in the script, not an exit 4, leaving the enforcement decision to the human).
Recommendation: leave token budget enforcement as a warning-only in the script until the spec owner decides whether to trim or raise the limit.
