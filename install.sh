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

TARGET=""
HOST="generic"
MEMBERS="opus"
DRY_RUN=0
FORCE=0

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OPUS_SRC="${SCRIPT_DIR}"

ALL_EIDOLONS="opus atlas spectra apivr-delta forge idg"
SUPPORTED_HOSTS="claude-code cursor copilot opencode generic"

# -----------------------------------------------------------------------------
# Helpers
# -----------------------------------------------------------------------------

err() {
    echo "error: $*" >&2
    exit 1
}

log() {
    echo "opus-install: $*"
}

run() {
    if [[ $DRY_RUN -eq 1 ]]; then
        log "DRY-RUN: $*"
    else
        log "$*"
        eval "$@"
    fi
}

# -----------------------------------------------------------------------------
# Argument parsing
# -----------------------------------------------------------------------------

while [[ $# -gt 0 ]]; do
    case "$1" in
        --target)
            TARGET="$2"
            shift 2
            ;;
        --host)
            HOST="$2"
            shift 2
            ;;
        --members)
            MEMBERS="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN=1
            shift
            ;;
        --force)
            FORCE=1
            shift
            ;;
        -h|--help)
            sed -n '2,30p' "$0"
            exit 0
            ;;
        *)
            err "unknown flag: $1"
            ;;
    esac
done

[[ -z "$TARGET" ]] && err "--target is required"
[[ ! -d "$TARGET" ]] && err "target directory does not exist: $TARGET"

# Validate host
if ! echo " $SUPPORTED_HOSTS " | grep -q " $HOST "; then
    err "unsupported host: $HOST (supported: $SUPPORTED_HOSTS)"
fi

# Validate members
IFS=',' read -ra MEMBER_LIST <<< "$MEMBERS"
for m in "${MEMBER_LIST[@]}"; do
    if ! echo " $ALL_EIDOLONS " | grep -q " $m "; then
        err "unknown member: $m (valid: $ALL_EIDOLONS)"
    fi
done

# OPUS must be in the member list (OPUS installs itself)
if ! echo "${MEMBER_LIST[*]}" | grep -q "opus"; then
    err "--members must include 'opus' (this installer is for OPUS)"
fi

# -----------------------------------------------------------------------------
# Installation plan
# -----------------------------------------------------------------------------

log "OPUS installer v1.0.0"
log "target:  $TARGET"
log "host:    $HOST"
log "members: $MEMBERS"
[[ $DRY_RUN -eq 1 ]] && log "mode:    DRY RUN (no changes will be made)"

# Where OPUS package files go in the target
case "$HOST" in
    claude-code)
        OPUS_DEST="$TARGET/.claude/agents/opus"
        ;;
    cursor)
        OPUS_DEST="$TARGET/opus"
        ;;
    copilot)
        OPUS_DEST="$TARGET/opus"
        ;;
    opencode)
        OPUS_DEST="$TARGET/.opencode/agents/opus"
        ;;
    generic)
        OPUS_DEST="$TARGET/.opus"
        ;;
esac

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
# Host-specific wiring
# -----------------------------------------------------------------------------

case "$HOST" in
    claude-code)
        # Set up MCP config if not present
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

        # Top-level CLAUDE.md pointer
        CLAUDE_MD="$TARGET/CLAUDE.md"
        if [[ ! -f "$CLAUDE_MD" ]]; then
            if [[ $DRY_RUN -eq 0 ]]; then
                cat > "$CLAUDE_MD" <<'EOF'
# Agent roster

This project uses the Eidolons multi-agent methodology. When the user
asks for work that spans multiple capability classes, invoke OPUS.
OPUS lives in `.claude/agents/opus/`.

For single-capability tasks, the user may address a specific Eidolon
directly (ATLAS for scouting, SPECTRA for planning, etc.).
EOF
            fi
            log "wrote $CLAUDE_MD"
        fi
        ;;

    cursor)
        # Generate .cursor/rules/opus.mdc from agent.md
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
        # Use top-level AGENTS.md and .github/copilot-instructions.md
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
OPUS lives at \`$OPUS_DEST\`. Entry: \`agent.md\`. Spec: \`OPUS.md\`.

OPUS enforces an Action Authorization Boundary. Every side-effect
action passes through a PERMIT/DEFER/DENY evaluator. See
\`$OPUS_DEST/tools/aab-spec.md\`.
EOF
            fi
            log "wrote $COPILOT_INSTR"
        fi
        ;;

    opencode)
        # MCP config
        OPENCODE_MCP_DIR="$TARGET/.opencode/mcp"
        run "mkdir -p '$OPENCODE_MCP_DIR'"
        if [[ $DRY_RUN -eq 0 ]]; then
            cat > "$OPENCODE_MCP_DIR/opus-aab.json" <<'EOF'
{
  "name": "opus-aab",
  "command": "opus-aab",
  "args": ["--project", "${workspaceFolder}"],
  "transport": "stdio"
}
EOF
        fi
        log "wrote $OPENCODE_MCP_DIR/opus-aab.json"
        ;;

    generic)
        log "generic host — no host-specific wiring written"
        ;;
esac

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
# Post-install summary
# -----------------------------------------------------------------------------

log "---"
log "OPUS v1.0.0 installed at $OPUS_DEST"
log "Installed Eidolons (declared): $MEMBERS"
log ""
log "Next steps:"
log "  1. Install the siblings you listed via their own install scripts."
log "  2. (Recommended) Install opus-aab: pip install opus-aab  OR  npm install -g @eidolons/opus-aab"
log "  3. Verify: cd '$TARGET' && test -f .opus/installed-members.yaml && echo OK"
log ""
log "Documentation: $OPUS_DEST/README.md"
log "Spec: $OPUS_DEST/OPUS.md"
log "Host wiring: $OPUS_DEST/hosts/$HOST.md"
