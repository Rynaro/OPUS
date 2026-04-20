# EIIS-1.0 Scout Report — OPUS

**Date:** 2026-04-20
**Mode:** Fresh audit (no prior `.eidolons-audit/` or `install.manifest.json` found)

---

## §A — Identity

- **Canonical name:** `opus` (lowercase slug)
- **Version:** `1.0.0` (from `CHANGELOG.md` `## [1.0.0] — 2026-04-17`, `install.sh` banner `v1.0.0`, `agent.md` footer)
- **Methodology:** `OPUS` (uppercase)
- **Methodology version:** `1.0` (from `agent.md` frontmatter `methodology_version: "1.0"`)
- **Role:** `Orchestrator — coordinates the roster under governance`
- **No EIIS_VERSION file found** — no version pinning conflict, proceed normally.

---

## §B — EIIS §1 File Inventory

| Path | Exists? | Notes |
|------|---------|-------|
| `AGENTS.md` | ✅ | Frontmatter gaps (see §C) |
| `CLAUDE.md` | ✅ | Dev-guide content; missing EIIS load-order section and consumer usage |
| `.github/copilot-instructions.md` | ❌ | Only `.github/ISSUE_TEMPLATE/` found |
| `README.md` | ✅ | — |
| `INSTALL.md` | ❌ | Absent |
| `CHANGELOG.md` | ✅ | Keep-a-Changelog format confirmed |
| `DESIGN-RATIONALE.md` | ✅ | — |
| `agent.md` | ✅ | Token budget concern (see §D) |
| `OPUS.md` | ✅ | — |
| `install.sh` | ✅ | Contract gaps (see §E) |
| `hosts/claude-code.md` | ✅ | — |
| `hosts/copilot.md` | ✅ | — |
| `hosts/cursor.md` | ✅ | — |
| `hosts/opencode.md` | ✅ | — |
| `evals/canary-missions.md` | ✅ | Six scenarios confirmed in CHANGELOG |
| `skills/open/SKILL.md` | ✅ | — |
| `skills/plan/SKILL.md` | ✅ | — |
| `skills/unfold/SKILL.md` | ✅ | — |
| `skills/seal/SKILL.md` | ✅ | — |
| `templates/mission.md` | ✅ | — |
| `templates/composition.v1.yaml` | ✅ | — |
| `templates/run-report.v1.md` | ✅ | — |
| `schemas/install.manifest.v1.json` | ❌ | Required by EIIS §3; absent |

**Missing files:** `.github/copilot-instructions.md`, `INSTALL.md`, `schemas/install.manifest.v1.json`

---

## §C — AGENTS.md Frontmatter Audit (vs EIIS §5)

Current frontmatter in `AGENTS.md`:
```yaml
---
name: opus
description: ...
when_to_use: ...
methodology: OPUS
methodology_version: "1.0"
role: Orchestrator — coordinates the roster under governance
handoffs: [atlas, spectra, apivr-delta, forge, idg]
---
```

EIIS §5 requires:
```yaml
---
name: <eidolon-name>           ✅ present
version: <semver>              ❌ MISSING
methodology: <METHODOLOGY>     ✅ present
methodology_version: <semver>  ✅ present (value "1.0" — not full semver "1.0.0")
role: <class> — <description>  ✅ present
handoffs:
  upstream: [...]              ❌ MISSING (flat list, not upstream/downstream split)
  downstream: [...]            ❌ MISSING
---
```

**[FINDING-001]** `AGENTS.md` frontmatter missing `version` field — evidence: `AGENTS.md:1-9`
**[FINDING-002]** `AGENTS.md` frontmatter `handoffs` is a flat list, not upstream/downstream split — evidence: `AGENTS.md:8`
**[FINDING-003]** `AGENTS.md` frontmatter `methodology_version: "1.0"` is not full semver; should be `"1.0.0"` — evidence: `AGENTS.md:6` (minor)

---

## §D — agent.md Token Budget

- Word count: 844 words (`wc -w`)
- BPE estimate (word_count / 0.75): **1,125 tokens**
- EIIS §6 limit: ≤ 1,000 tokens
- **[FINDING-004]** `agent.md` exceeds EIIS §6 token budget by ~125 tokens — evidence: `agent.md` (methodology file; cannot edit without human decision)
- Note: `CLAUDE.md` says "≤1,100 tokens" and README says "~1,100 tokens" — both acknowledge the size; EIIS tightens this to 1,000

---

## §E — install.sh Contract Audit (vs EIIS §2)

Existing flags:
- `--target DIR` ✅ present (but **no default** — EIIS requires default `./agents/opus`)
- `--host HOST` ❌ wrong name/type — EIIS wants `--hosts LIST` (comma-separated; default `auto`)
- `--members LIST` — extra flag not in EIIS contract (acceptable extension, but `--hosts` is missing)
- `--dry-run` ✅ present
- `--force` ✅ present
- `-h, --help` ✅ present
- `--non-interactive` ❌ MISSING
- `--manifest-only` ❌ MISSING
- `--version` ❌ MISSING

Additional behavioral gaps:
- **[FINDING-005]** No default for `--target`; script errors if omitted — evidence: `install.sh:89`
- **[FINDING-006]** `--host HOST` (single value) should be `--hosts LIST` (comma-separated + `auto`) — evidence: `install.sh:62-66`
- **[FINDING-007]** Missing `--non-interactive` flag — evidence: absent
- **[FINDING-008]** Missing `--manifest-only` flag — evidence: absent
- **[FINDING-009]** Missing `--version` flag — evidence: absent
- **[FINDING-010]** No `install.manifest.json` emission (writes `.opus/installed-members.yaml` instead) — evidence: `install.sh:288-304`
- **[FINDING-011]** No token count print for `agent.md` on success — evidence: absent
- **[FINDING-012]** No smoke-test banner at end — evidence: absent

---

## §F — `.github/copilot-instructions.md`

- **[FINDING-013]** File absent; only `.github/ISSUE_TEMPLATE/` subdirectory exists — evidence: `ls .github/`

---

## §G — CLAUDE.md

- Content: comprehensive dev guide referencing `agent.md`, `OPUS.md`, skills, templates.
- **[FINDING-014]** Missing "Consumer project usage" section explaining `bash install.sh` consumer-side dispatch — evidence: `CLAUDE.md:1-108`
- Otherwise functional as a Claude Code pointer to methodology.

---

## §H — schemas/install.manifest.v1.json

- **[FINDING-015]** File absent; must be created matching EIIS §3 JSON Schema draft 2020-12 — evidence: `ls schemas/`

---

## Summary

- Total findings: 15
- Missing files: 3 (`.github/copilot-instructions.md`, `INSTALL.md`, `schemas/install.manifest.v1.json`)
- Files needing patch: 3 (`AGENTS.md`, `install.sh`, `CLAUDE.md`)
- Flagged (methodology-adjacent, no-edit): 1 (`agent.md` token budget)
