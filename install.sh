#!/usr/bin/env bash
# install.sh — OPUS installer
#
# Idempotent install of the OPUS package into a target project, with
# support for partial-team deployments via --members.
#
# Usage:
#   ./install.sh --target /path/to/project
#   ./install.sh --target /path/to/project --host claude-code
#   ./install.sh --target /path/to/project --members opus,atlas,idg
#   ./install.sh --target /path/to/project --dry-run

set -euo pipefail

# -----------------------------------------------------------------------------
# Defaults
# -----------------------------------------------------------------------------

EIDOLON_NAME="opus"
EIDOLON_VERSION="1.0.0"
METHODOLOGY="OPUS"

TARGET="./agents/${EIDOLON_NAME}"
HOST="generic"
HOSTS="auto"
MEMBERS="opus"
DRY_RUN=0
FORCE=0
NON_INTERACTIVE=0
MANIFEST_ONLY=0

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OPUS_SRC="${SCRIPT_DIR}"

ALL_EIDOLONS="opus atlas spectra apivr-delta forge idg"
SUPPORTED_HOSTS="claude-code cursor copilot opencode generic"
EIIS_HOSTS="claude-code copilot cursor opencode all"

# -----------------------------------------------------------------------------
# Helpers
# -----------------------------------------------------------------------------

sha256_file() {
    local f="$1"
    if command -v sha256sum &>/dev/null; then
        sha256sum "$f" | cut -d' ' -f1
    elif command -v shasum &>/dev/null; then
        shasum -a 256 "$f" | cut -d' ' -f1
    else
        openssl dgst -sha256 "$f" | awk '{print $NF}'
    fi
}

detect_hosts() {
    local detected=()
    [[ -f "CLAUDE.md" || -d ".claude" ]] && detected+=("claude-code")
    [[ -d ".github" ]]                    && detected+=("copilot")
    [[ -d ".cursor" || -f ".cursorrules" ]] && detected+=("cursor")
    [[ -d ".opencode" ]]                  && detected+=("opencode")
    printf "%s\n" "${detected[@]:-}"
}

usage() {
    cat <<EOF
Usage: bash install.sh [OPTIONS]

Options:
  --target DIR          Target install dir (default: ./agents/${EIDOLON_NAME})
  --hosts LIST          claude-code,copilot,cursor,opencode,all (default: auto)
  --members LIST        Eidolons to declare installed (default: opus)
  --force               Overwrite existing install
  --dry-run             Print actions, no writes
  --non-interactive     No prompts; fail on ambiguity (meta-installer mode)
  --manifest-only       Only emit install.manifest.json
  --version             Print Eidolon version
  -h, --help            Show help
EOF
}

err() { echo "error: $*" >&2; exit 1; }
log() { echo "opus-install: $*"; }
run() {
    if [[ $DRY_RUN -eq 1 ]]; then log "DRY-RUN: $*"
    else log "$*"; eval "$@"; fi
}

# -----------------------------------------------------------------------------
# Argument parsing
# -----------------------------------------------------------------------------

while [[ $# -gt 0 ]]; do
    case "$1" in
        --target)          TARGET="$2"; shift 2 ;;
        --hosts)           HOSTS="$2"; shift 2 ;;
        --host)            HOST="$2"; HOSTS="$2"
                           echo "warning: --host is deprecated; use --hosts" >&2
                           shift 2 ;;
        --members)         MEMBERS="$2"; shift 2 ;;
        --dry-run)         DRY_RUN=1; shift ;;
        --force)           FORCE=1; shift ;;
        --non-interactive) NON_INTERACTIVE=1; shift ;;
        --manifest-only)   MANIFEST_ONLY=1; shift ;;
        --version)         echo "${EIDOLON_VERSION}"; exit 0 ;;
        -h|--help)         usage; exit 0 ;;
        *)                 err "unknown flag: $1" ;;
    esac
done

# Resolve auto host detection
if [[ "$HOSTS" == "auto" ]]; then
    mapfile -t _detected < <(detect_hosts)
    if [[ ${#_detected[@]} -eq 0 ]]; then
        HOSTS="none"
    else
        HOSTS="$(IFS=,; echo "${_detected[*]}")"
    fi
fi

# Expand "all"
if [[ "$HOSTS" == "all" ]]; then
    HOSTS="claude-code,copilot,cursor,opencode"
fi

# Idempotency check
if [[ -f "${TARGET}/install.manifest.json" && "$FORCE" -eq 0 ]]; then
    EXISTING_VER=$(grep -o '"version":"[^"]*"' "${TARGET}/install.manifest.json" 2>/dev/null | cut -d'"' -f4 || true)
    if [[ "$NON_INTERACTIVE" -eq 1 ]]; then
        log "Existing install v${EXISTING_VER} at ${TARGET}. Pass --force to overwrite."
        exit 3
    fi
    read -rp "Existing install v${EXISTING_VER} at ${TARGET}. Overwrite? [y/N] " _confirm
    [[ "$_confirm" =~ ^[Yy]$ ]] || { echo "Aborted."; exit 0; }
fi

# Validate members
IFS=',' read -ra MEMBER_LIST <<< "$MEMBERS"
# Keep the legacy dispatcher and its installed-members keys unchanged.
for i in "${!MEMBER_LIST[@]}"; do
    case "${MEMBER_LIST[$i]}" in
        locke) MEMBER_LIST[$i]=atlas ;;
        ignis) MEMBER_LIST[$i]=forge ;;
        orran) MEMBER_LIST[$i]=idg ;;
    esac
    m="${MEMBER_LIST[$i]}"
    if ! echo " $ALL_EIDOLONS " | grep -Fq " $m "; then
        err "unknown member: $m (valid: $ALL_EIDOLONS locke ignis orran)"
    fi
done

# OPUS must be in the member list (OPUS installs itself)
if ! echo "${MEMBER_LIST[*]}" | grep -q "opus"; then
    err "--members must include 'opus' (this installer is for OPUS)"
fi

# -----------------------------------------------------------------------------
# Installation plan
# -----------------------------------------------------------------------------

log "OPUS installer v${EIDOLON_VERSION}"
log "target:  $TARGET"
log "hosts:   $HOSTS"
log "members: $MEMBERS"
[[ $DRY_RUN -eq 1 ]] && log "mode:    DRY RUN (no changes will be made)"

# Primary methodology destination (host-agnostic copy of methodology files)
OPUS_DEST="$TARGET/agents/opus"
log "opus package destination: $OPUS_DEST"

# -----------------------------------------------------------------------------
# Pre-flight checks
# -----------------------------------------------------------------------------

if [[ -e "$OPUS_DEST" && $FORCE -eq 0 ]]; then
    err "$OPUS_DEST already exists; use --force to overwrite"
fi

# -----------------------------------------------------------------------------
# Install OPUS package
# -----------------------------------------------------------------------------

run "mkdir -p '$OPUS_DEST'"

# Copy core files
for f in OPUS.md agent.md AGENTS.md CLAUDE.md README.md CHANGELOG.md DESIGN-RATIONALE.md; do
    if [[ -f "$OPUS_SRC/$f" ]]; then
        run "cp '$OPUS_SRC/$f' '$OPUS_DEST/$f'"
    fi
done

# Copy directories
for d in skills templates schemas tools hosts evals; do
    if [[ -d "$OPUS_SRC/$d" ]]; then
        run "cp -r '$OPUS_SRC/$d' '$OPUS_DEST/$d'"
    fi
done

# -----------------------------------------------------------------------------
# Host-specific wiring  (iterates over comma-separated $HOSTS)
# -----------------------------------------------------------------------------

wire_host() {
    local h="$1"
    case "$h" in
        claude-code)
            MCP_JSON="$TARGET/.claude/mcp.json"
            if [[ ! -f "$MCP_JSON" ]]; then
                run "mkdir -p '$TARGET/.claude'"
                if [[ $DRY_RUN -eq 0 ]]; then
                    cat > "$MCP_JSON" <<'EOF'
{
  "mcpServers": {
    "opus-aab": {
      "command": "opus-aab",
      "args": ["--project", "${workspaceFolder}"],
      "env": {
        "OPUS_LEDGER_PATH": "${workspaceFolder}/artifacts/OPUS/_ledger"
      }
    }
  }
}
EOF
                fi
                log "wrote $MCP_JSON"
            else
                log "$MCP_JSON exists; not overwriting. Ensure opus-aab is registered."
            fi
            CLAUDE_MD="$TARGET/CLAUDE.md"
            if [[ ! -f "$CLAUDE_MD" ]]; then
                if [[ $DRY_RUN -eq 0 ]]; then
                    cat > "$CLAUDE_MD" <<EOF
# Agent roster

This project uses the Eidolons multi-agent methodology. When the user
asks for work that spans multiple capability classes, invoke OPUS.

See \`agents/opus/agent.md\` for the entry point.
EOF
                fi
                log "wrote $CLAUDE_MD"
            else
                if ! grep -q "agents/opus/agent.md" "$CLAUDE_MD" 2>/dev/null; then
                    if [[ $DRY_RUN -eq 0 ]]; then
                        printf '\n## OPUS\n\nSee `agents/opus/agent.md` for the OPUS orchestration entry point.\n' >> "$CLAUDE_MD"
                    fi
                    log "appended opus pointer to $CLAUDE_MD"
                fi
            fi
            ;;

        cursor)
            CURSOR_RULES_DIR="$TARGET/.cursor/rules"
            run "mkdir -p '$CURSOR_RULES_DIR'"
            if [[ $DRY_RUN -eq 0 ]]; then
                {
                    cat <<'EOF'
---
description: OPUS — coordination-class Eidolon. Composes and routes the Eidolons roster for multi-agent missions.
globs: ["**/*"]
alwaysApply: false
---

EOF
                    cat "$OPUS_SRC/agent.md"
                } > "$CURSOR_RULES_DIR/opus.mdc"
            fi
            log "wrote $CURSOR_RULES_DIR/opus.mdc"
            ;;

        copilot)
            run "cp '$OPUS_SRC/AGENTS.md' '$TARGET/AGENTS.md'"
            COPILOT_INSTR_DIR="$TARGET/.github"
            run "mkdir -p '$COPILOT_INSTR_DIR'"
            COPILOT_INSTR="$COPILOT_INSTR_DIR/copilot-instructions.md"
            if [[ ! -f "$COPILOT_INSTR" ]]; then
                if [[ $DRY_RUN -eq 0 ]]; then
                    cat > "$COPILOT_INSTR" <<EOF
# Copilot agent instructions

This project uses the OPUS orchestration methodology. When the user
requests work spanning multiple capability classes, invoke OPUS.
Entry: \`agents/opus/agent.md\`. Spec: \`agents/opus/OPUS.md\`.

OPUS enforces an Action Authorization Boundary. Every side-effect
action passes through a PERMIT/DEFER/DENY evaluator. See
\`agents/opus/tools/aab-spec.md\`.
EOF
                fi
                log "wrote $COPILOT_INSTR"
            fi
            ;;

        opencode)
            OPENCODE_AGENTS_DIR="$TARGET/.opencode/agents"
            OPENCODE_MCP_DIR="$TARGET/.opencode/mcp"
            run "mkdir -p '$OPENCODE_AGENTS_DIR' '$OPENCODE_MCP_DIR'"
            if [[ $DRY_RUN -eq 0 ]]; then
                cp "$OPUS_SRC/agent.md" "$OPENCODE_AGENTS_DIR/opus.md"
                cat > "$OPENCODE_MCP_DIR/opus-aab.json" <<'EOF'
{
  "name": "opus-aab",
  "command": "opus-aab",
  "args": ["--project", "${workspaceFolder}"],
  "transport": "stdio"
}
EOF
            fi
            log "wrote $OPENCODE_AGENTS_DIR/opus.md and $OPENCODE_MCP_DIR/opus-aab.json"
            ;;

        none|generic)
            log "host '${h}' — no host-specific wiring written"
            ;;

        *)
            log "warning: unknown host '${h}' — skipping"
            ;;
    esac
}

IFS=',' read -ra HOST_LIST <<< "$HOSTS"
HOSTS_WIRED=()
for _h in "${HOST_LIST[@]}"; do
    wire_host "$_h"
    HOSTS_WIRED+=("\"${_h}\"")
done

# -----------------------------------------------------------------------------
# Partial-team manifest
# -----------------------------------------------------------------------------

MANIFEST_DIR="$TARGET/.opus"
run "mkdir -p '$MANIFEST_DIR'"
if [[ $DRY_RUN -eq 0 ]]; then
    cat > "$MANIFEST_DIR/installed-members.yaml" <<EOF
# Eidolons installed in this project.
# OPUS reads this at Plan phase to determine which members it can dispatch.
installed_members:
$(for m in $ALL_EIDOLONS; do
    if echo "${MEMBER_LIST[*]}" | grep -q "$m"; then
        echo "  $m: {installed: true}"
    else
        echo "  $m: {installed: false}"
    fi
done)
EOF
fi
log "wrote $MANIFEST_DIR/installed-members.yaml"

# -----------------------------------------------------------------------------
# Artifact archive root
# -----------------------------------------------------------------------------

run "mkdir -p '$TARGET/artifacts/OPUS'"

# -----------------------------------------------------------------------------
# EIIS install.manifest.json
# -----------------------------------------------------------------------------

if [[ $DRY_RUN -eq 0 && $MANIFEST_ONLY -eq 0 ]] || [[ $MANIFEST_ONLY -eq 1 ]]; then
    INSTALLED_AT="$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u +%Y-%m-%dT%H:%M:%SZ)"
    HOSTS_WIRED_JSON="[$(IFS=,; echo "${HOSTS_WIRED[*]}")]"

    # Build files_written array for key files
    FILES_WRITTEN_JSON="[]"
    if [[ -f "$OPUS_DEST/agent.md" ]]; then
        _sha=$(sha256_file "$OPUS_DEST/agent.md" 2>/dev/null || echo "")
        FILES_WRITTEN_JSON='[{"path":"agent.md","sha256":"'"$_sha"'","role":"entry-point","mode":"created"}]'
    fi

    cat > "$OPUS_DEST/install.manifest.json" <<EOF
{
  "eidolon": "${EIDOLON_NAME}",
  "version": "${EIDOLON_VERSION}",
  "methodology": "${METHODOLOGY}",
  "installed_at": "${INSTALLED_AT}",
  "target": "${OPUS_DEST}",
  "hosts_wired": ${HOSTS_WIRED_JSON},
  "files_written": ${FILES_WRITTEN_JSON},
  "handoffs_declared": {
    "upstream": [],
    "downstream": ["atlas", "spectra", "apivr-delta", "forge", "idg"]
  },
  "token_budget": {
    "entry": $(wc -w < "${_agent_md_path:-$OPUS_SRC/agent.md}" | awk '{printf "%d", $1/0.75}'),
    "working_set_target": 3000
  },
  "security": {
    "reads_repo": true,
    "reads_network": false,
    "writes_repo": true,
    "persists": ["artifacts/OPUS/"]
  }
}
EOF
    log "wrote $OPUS_DEST/install.manifest.json"
fi

# -----------------------------------------------------------------------------
# Token budget measurement
# -----------------------------------------------------------------------------

_agent_md_path="${OPUS_DEST}/agent.md"
[[ ! -f "$_agent_md_path" ]] && _agent_md_path="${OPUS_SRC}/agent.md"
AGENT_TOKENS=$(wc -w < "$_agent_md_path" | awk '{printf "%d", $1/0.75}')
if [[ "$AGENT_TOKENS" -le 1000 ]]; then
    log "✓ agent.md: ${AGENT_TOKENS} tokens (budget: ≤1000)"
else
    log "⚠ agent.md: ${AGENT_TOKENS} tokens (budget: ≤1000 — over limit; see EIIS §6)"
    if [[ "$NON_INTERACTIVE" -eq 1 ]]; then
        log "  warning: token budget exceeded; proceeding (--non-interactive mode)"
    fi
fi

# -----------------------------------------------------------------------------
# Post-install summary
# -----------------------------------------------------------------------------

log "---"
log "OPUS v${EIDOLON_VERSION} installed at ${OPUS_DEST}"
log "Hosts wired: ${HOSTS}"
log "Eidolons declared: ${MEMBERS}"
log ""
log "Next steps:"
log "  1. Install roster siblings via their own install scripts."
log "  2. (Recommended) Install opus-aab: pip install opus-aab"
log "  3. Verify: test -f '${OPUS_DEST}/install.manifest.json' && echo OK"
log ""
log "Smoke test — send this to the agent:"
log "  \"OPUS, a user wants to add OAuth2 login to this app."
log "   What is the current mission status?\""
log ""
log "Documentation: ${OPUS_DEST}/README.md"
log "Spec:          ${OPUS_DEST}/OPUS.md"
log "Install guide: ${OPUS_DEST}/INSTALL.md"
