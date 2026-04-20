# EIIS-1.0 Conformance Verify — OPUS

**Date:** 2026-04-20

---

## §1 File Existence Checklist

| Check | Status | Notes |
|-------|--------|-------|
| `AGENTS.md` | ✅ PASS | — |
| `CLAUDE.md` | ✅ PASS | Consumer usage section appended |
| `.github/copilot-instructions.md` | ✅ PASS | Created |
| `README.md` | ✅ PASS | — |
| `INSTALL.md` | ✅ PASS | Created |
| `CHANGELOG.md` | ✅ PASS | Unreleased section prepended |
| `DESIGN-RATIONALE.md` | ✅ PASS | — |
| `agent.md` | ✅ PASS | Present; token budget flagged separately |
| `OPUS.md` | ✅ PASS | — |
| `install.sh` | ✅ PASS | Patched to EIIS §2 contract |
| `hosts/claude-code.md` | ✅ PASS | — |
| `hosts/copilot.md` | ✅ PASS | — |
| `hosts/cursor.md` | ✅ PASS | — |
| `hosts/opencode.md` | ✅ PASS | — |
| `evals/canary-missions.md` | ✅ PASS | — |
| `skills/open/SKILL.md` | ✅ PASS | — |
| `skills/plan/SKILL.md` | ✅ PASS | — |
| `skills/unfold/SKILL.md` | ✅ PASS | — |
| `skills/seal/SKILL.md` | ✅ PASS | — |
| `templates/mission.md` | ✅ PASS | — |
| `schemas/install.manifest.v1.json` | ✅ PASS | Created |

## §2 install.sh Interface Contract

| Check | Status | Notes |
|-------|--------|-------|
| `bash install.sh --help` exits 0 | ✅ PASS | EIIS flag table printed |
| `--target DIR` with default `./agents/opus` | ✅ PASS | Default set |
| `--hosts LIST` (auto, all, csv) | ✅ PASS | auto-detects; expands `all` |
| `--force` | ✅ PASS | — |
| `--dry-run` | ✅ PASS | — |
| `--non-interactive` | ✅ PASS | Added |
| `--manifest-only` | ✅ PASS | Added |
| `--version` → `1.0.0` | ✅ PASS | — |
| `-h, --help` | ✅ PASS | — |
| Idempotency check | ✅ PASS | Reads manifest version before overwrite |
| `install.manifest.json` emission | ✅ PASS | Written to `<target>/agents/opus/` |
| Token count print | ✅ PASS | Warns at 1,125 > 1,000 |
| Smoke test banner | ✅ PASS | Printed at end |
| `--dry-run --target /tmp/... --hosts claude-code` succeeds | ✅ PASS | All actions logged |

## §3 install.manifest.v1.json Schema

| Check | Status | Notes |
|-------|--------|-------|
| File present at `schemas/install.manifest.v1.json` | ✅ PASS | Created |
| `$schema` is draft 2020-12 | ✅ PASS | — |
| All required fields present | ✅ PASS | eidolon, version, methodology, installed_at, target, hosts_wired, files_written |
| `files_written` items have path/sha256/role | ✅ PASS | — |
| Optional sections present | ✅ PASS | handoffs_declared, token_budget, security |

## §5 AGENTS.md Frontmatter

| Check | Status | Notes |
|-------|--------|-------|
| `name: opus` | ✅ PASS | — |
| `version: 1.0.0` | ✅ PASS | Added |
| `methodology: OPUS` | ✅ PASS | — |
| `methodology_version: "1.0.0"` | ✅ PASS | Corrected from `"1.0"` |
| `role: Orchestrator — coordinates the roster under governance` | ✅ PASS | — |
| `handoffs.upstream: []` | ✅ PASS | Restructured |
| `handoffs.downstream: [atlas, spectra, apivr-delta, forge, idg]` | ✅ PASS | Restructured |

## §6 Token Budget

| Check | Status | Notes |
|-------|--------|-------|
| `agent.md` tokens measured | ✅ PASS | 1,125 estimated tokens |
| Within ≤1,000 limit | ⚠ WARN | 1,125 > 1,000; GAP-07 flagged; human decision required |
| `install.sh` warns (not hard-fails) in `--non-interactive` | ✅ PASS | By design per plan |

---

## Overall

**EIIS-1.0 conformance: PARTIAL — 1 item flagged (GAP-07 agent.md token budget)**

All install surface requirements met. The single open item (`agent.md` token budget) requires a methodology-content decision by the spec owner.
