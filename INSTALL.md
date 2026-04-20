# OPUS — Install Guide

This guide covers installing OPUS into a consumer project for each supported
host environment. The installer is idempotent — running it twice is safe.

---

## Quick install

```bash
# Auto-detects host from consumer project structure
bash install.sh --target /path/to/your/project

# Explicit host(s)
bash install.sh --target /path/to/your/project --hosts claude-code
bash install.sh --target /path/to/your/project --hosts claude-code,copilot

# All supported hosts
bash install.sh --target /path/to/your/project --hosts all
```

---

## Options

| Flag | Default | Description |
|------|---------|-------------|
| `--target DIR` | `./agents/opus` | Target install directory |
| `--hosts LIST` | `auto` | `claude-code,copilot,cursor,opencode,all` |
| `--force` | off | Overwrite an existing install |
| `--dry-run` | off | Print actions without writing files |
| `--non-interactive` | off | No prompts; fail on ambiguity (meta-installer mode) |
| `--manifest-only` | off | Only emit `install.manifest.json` |
| `--version` | — | Print OPUS version and exit |
| `-h, --help` | — | Show usage |

---

## Claude Code

### Install

```bash
bash install.sh --target /path/to/project --hosts claude-code
```

The installer:
1. Copies methodology files to `.claude/agents/opus/`
2. Creates or updates root `CLAUDE.md` with an `@agents/opus/agent.md` pointer
3. Writes `agents/opus/install.manifest.json`

### Verify

```bash
test -f .claude/agents/opus/agent.md && echo "OK"
grep -q "agents/opus/agent.md" CLAUDE.md && echo "pointer OK"
```

### Smoke test

Open Claude Code in the project and send:
> "OPUS, what is the current composition plan?"

OPUS should respond that no run is active and prompt for a mission.

---

## GitHub Copilot

### Install

```bash
bash install.sh --target /path/to/project --hosts copilot
```

The installer:
1. Copies `AGENTS.md` to the project root
2. Creates `.github/copilot-instructions.md` pointing at `agent.md` and `OPUS.md`
3. Writes `agents/opus/install.manifest.json`

### Verify

```bash
test -f .github/copilot-instructions.md && echo "OK"
grep -q "OPUS" .github/copilot-instructions.md && echo "pointer OK"
```

### Smoke test

In a Copilot Chat session:
> "@workspace What methodology governs multi-agent runs in this project?"

Copilot should reference OPUS and its four phases.

---

## Cursor

### Install

```bash
bash install.sh --target /path/to/project --hosts cursor
```

The installer:
1. Creates `.cursor/rules/opus.mdc` from `agent.md` with Cursor frontmatter
2. Writes `agents/opus/install.manifest.json`

### Verify

```bash
test -f .cursor/rules/opus.mdc && echo "OK"
head -5 .cursor/rules/opus.mdc  # should show YAML frontmatter
```

### Smoke test

In Cursor with the project open:
> "Which Eidolon handles orchestration in this project?"

---

## OpenCode

### Install

```bash
bash install.sh --target /path/to/project --hosts opencode
```

The installer:
1. Creates `.opencode/agents/opus.md` from `agent.md`
2. Creates `.opencode/mcp/opus-aab.json` (MCP server config)
3. Writes `agents/opus/install.manifest.json`

### Verify

```bash
test -f .opencode/agents/opus.md && echo "OK"
```

---

## Manual install (no shell script)

If you cannot run `install.sh`, copy these files into your project:

| Source (this repo) | Destination (consumer project) | Purpose |
|--------------------|-------------------------------|---------|
| `agent.md` | `agents/opus/agent.md` | Entry point |
| `OPUS.md` | `agents/opus/OPUS.md` | Full spec |
| `AGENTS.md` | `agents/opus/AGENTS.md` | Host alias |
| `skills/` | `agents/opus/skills/` | Phase skills |
| `templates/` | `agents/opus/templates/` | Artifact templates |
| `schemas/` | `agents/opus/schemas/` | Validators |

Then, add a pointer to your project's `CLAUDE.md`:

```markdown
## Agent roster

See `agents/opus/agent.md` for the OPUS orchestration methodology.
```

---

## Verification (any host)

After installing, confirm the manifest was written:

```bash
cat agents/opus/install.manifest.json | grep '"eidolon"'
# Should print: "eidolon": "opus"
```

---

## Uninstall

```bash
rm -rf agents/opus/
# Then remove any pointers added to CLAUDE.md, AGENTS.md, etc.
```

---

## Per-host wiring details

Full step-by-step wiring docs live in the `hosts/` directory:

- `hosts/claude-code.md`
- `hosts/copilot.md`
- `hosts/cursor.md`
- `hosts/opencode.md`

---

*OPUS v1.0.0*
