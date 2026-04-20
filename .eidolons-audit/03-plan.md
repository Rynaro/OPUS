# EIIS-1.0 Conformance Plan — OPUS

**Date:** 2026-04-20
**Gaps addressed:** GAP-01 through GAP-07 (GAP-07 flagged)

---

## 1. Summary

OPUS v1.0.0 is a well-structured Eidolon repo with strong methodology coverage: all four phase skills, all four host docs, all templates, and most schemas are present. The gap between current state and EIIS-1.0 conformance is purely in the install surface — the repo was not originally authored to the EIIS standard. After this plan executes, OPUS will have a complete EIIS-1.0 install surface: `.github/copilot-instructions.md` for Copilot auto-discovery, `INSTALL.md` for human guidance, `schemas/install.manifest.v1.json` as the manifest contract, a compliant `AGENTS.md` frontmatter, and a patched `install.sh` implementing the full §2 interface contract with manifest emission, token measurement, and smoke test. The one explicit out-of-scope item is `agent.md` content: it is a methodology file and its token budget (1,125 estimated tokens) exceeds the EIIS §6 ≤1,000 limit; the human must decide whether to trim it.

---

## 2. File Change List

### GAP-01 — CREATE `.github/copilot-instructions.md`

The `.github/` directory exists (has `ISSUE_TEMPLATE/`). Create a new file at `.github/copilot-instructions.md`.

Content outline:
- Header: `# GitHub Copilot — OPUS methodology`
- Intro paragraph: one-sentence summary of OPUS as coordination-class Eidolon
- `## What OPUS is` — one-paragraph description lifted from README.md intro
- `## Non-negotiable rules` — the six excerpt rules from `AGENTS.md` body (no-domain-output, AAB non-bypassable, checkpoint-at-handoff, bounded self-correction, FORGE through OPUS only, memory is meta)
- `## Phase pipeline` — table with four rows: Open/Plan/Unfold/Seal, artifact column, skill file column
- `## Full spec` — pointer to `OPUS.md` and `agent.md`

### GAP-02 — CREATE `INSTALL.md`

Create `INSTALL.md` at repo root. Content outline:
- Header: `# OPUS — Install Guide`
- `## Quick install` — one-liner using `install.sh`
- `## Options` — table mirroring EIIS §2 flags
- `## Claude Code` — step-by-step: clone/copy, run `install.sh --hosts claude-code`, verify pointer in `CLAUDE.md`
- `## GitHub Copilot` — step-by-step: run `install.sh --hosts copilot`, verify `.github/copilot-instructions.md`
- `## Cursor` — step-by-step: run `install.sh --hosts cursor`, verify `.cursor/rules/opus.mdc`
- `## OpenCode` — step-by-step: run `install.sh --hosts opencode`, verify `.opencode/agents/opus.md`
- `## Manual install` — copy file list for hosts that can't run the script
- `## Verification` — smoke test prompt
- `## Uninstall` — how to remove

### GAP-03 — CREATE `schemas/install.manifest.v1.json`

Create the exact JSON Schema from EIIS §3 (JSON Schema draft 2020-12). This is a verbatim schema creation — no methodology decisions involved. Required fields: `eidolon`, `version`, `methodology`, `installed_at`, `target`, `hosts_wired`, `files_written`.

### GAP-04 — PATCH `AGENTS.md` frontmatter

Minimal anchored replace of the frontmatter block only (lines 1–9). Changes:
1. Add `version: 1.0.0` field after `name`
2. Change `methodology_version: "1.0"` → `methodology_version: "1.0.0"`
3. Replace `handoffs: [atlas, spectra, apivr-delta, forge, idg]` with structured:
   ```yaml
   handoffs:
     upstream:   []
     downstream: [atlas, spectra, apivr-delta, forge, idg]
   ```
   OPUS has no upstream Eidolons; all five roster members are downstream.

No changes to body content.

### GAP-05 — PATCH `install.sh`

Multi-step patch to the existing `install.sh`. Preserves all existing copy-files and host-wiring logic. Four discrete patches:

**Patch A — Defaults block** (lines 19–25): Add `EIDOLON_VERSION`, `EIDOLON_NAME`, default for `TARGET`, `HOSTS`, `NON_INTERACTIVE`, `MANIFEST_ONLY` variables. Rename `HOST` → `HOST_LEGACY` for backward compatibility.

**Patch B — Argument parsing** (lines 57–87): Add cases for `--hosts LIST`, `--non-interactive`, `--manifest-only`, `--version`. Keep existing `--host HOST` as a deprecated alias that sets `HOST_LEGACY` and prints a deprecation warning. Add `--target` default so it's no longer required.

**Patch C — Manifest emission block** (after line 310, before post-install summary): After existing copy logic completes, emit `<TARGET>/install.manifest.json`. Use `date -u +%Y-%m-%dT%H:%M:%SZ` for `installed_at`. Compute `sha256` for each key file using `shasum -a 256` (macOS) or `sha256sum` (Linux) with fallback.

**Patch D — Token count + smoke test banner** (lines 315–328, replacing post-install summary): After all writes, print `agent.md` token estimate with budget status; if >1,000 and `NON_INTERACTIVE=true` print warning (not hard fail per GAP-07 decision). Then print smoke test banner.

### GAP-06 — PATCH `CLAUDE.md`

Append to `CLAUDE.md` (after line 107). New section:

```markdown
## Consumer project usage

After installing OPUS into a consumer project:

```bash
bash install.sh --target /path/to/project --hosts claude-code
```

Claude Code will find the installed agent at `agents/opus/agent.md`.
The `CLAUDE.md` at the consumer project root will contain a pointer:
`@agents/opus/agent.md`.

See `INSTALL.md` for per-host instructions and `hosts/claude-code.md`
for the full wiring reference.
```

### GAP-07 — FLAG `agent.md`

No edits. The `agent.md` file is 1,125 estimated tokens (word_count=844 / 0.75). EIIS §6 limit is ≤1,000. This is a methodology file; the spec owner must decide. The `install.sh` patch (GAP-05 Patch D) will print a warning when token count exceeds 1,000 but will not exit with code 4 in `--non-interactive` mode until the human resolves this.

---

## 3. Risk Register

| Risk | Mitigation |
|------|-----------|
| `install.sh` patch breaks existing `--host HOST` callers | Treat `--host` as a deprecated alias; warn but honor it |
| `AGENTS.md` frontmatter PATCH touches a file with complex YAML parsing (some hosts use the frontmatter) | Minimal targeted replace of only the frontmatter block; verify post-write |
| `install.manifest.json` SHA-256 computation may differ between macOS (`shasum -a 256`) and Linux (`sha256sum`) | Add platform detection with fallback: try `sha256sum`, fall back to `shasum -a 256`, fall back to `openssl dgst -sha256` |
| `agent.md` token budget violation causes `--non-interactive` to fail silently | Print explicit warning to stderr with count; document in INSTALL.md |
| GAP-07 unresolved means install.sh cannot fully pass the §6 non-interactive check | Acceptable; flagged for human resolution; script warns rather than exits |

---

## 4. Token Budget Estimate

- `agent.md` current: ~1,125 tokens (over budget; flagged)
- No changes to `agent.md` content — token count unchanged after this plan
- Consumer-side always-loaded budget impact: `agent.md` + `CLAUDE.md` pointer ≈ 1,125 + ~30 = ~1,155 tokens
- The plan does not worsen the token situation

---

## 5. Rejected Alternatives

**Alternative: Full `install.sh` rewrite from EIIS skeleton**
Rejected per EIIS operating rule (§5 Important note): existing substantial content must be PATCHed, not replaced. The existing `install.sh` has valuable host-specific wiring (MCP JSON generation, cursor `.mdc` synthesis, AGENTS.md copy, `.opus/installed-members.yaml` generation) that would need to be reconstructed from scratch. Patching preserves this while adding the EIIS contract surface.

**Alternative: Merge `--host` and `--hosts` into a single new flag, break backward compat**
Rejected in favor of backward compatibility. The existing `--host HOST` callers (e.g., scripts in consumer projects) would break. Keeping `--host` as a deprecated alias costs one additional `if` branch.

**Alternative: Edit `agent.md` to trim to ≤1,000 tokens**
Rejected per EIIS operating rule 3 (preserve methodology content). The token budget violation is flagged for human decision rather than silently trimmed.
