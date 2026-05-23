#!/usr/bin/env bash
# install.sh — claude-discuss-kit bootstrap
#
# Usage:
#   bash install.sh              # interactive install
#   bash install.sh --dry-run    # show planned actions, change nothing
#   bash install.sh --yes        # skip prompts (overwrite existing files)
#   bash install.sh --target DIR # install into DIR instead of ~/.claude/
#
# Behavior:
#   1. Check Claude Code CLI is installed and >= minimum version.
#   2. Detect optional dependencies (Mem0 MCP, tmux). Report status, do not fail.
#   3. Back up existing ~/.claude/ entries that would be overwritten.
#   4. Copy claude/<subdirs>/<files> into ~/.claude/<subdirs>/<files>.
#   5. Run tests/smoke-test.sh to verify install.
#
# Exit codes:
#   0  success
#   1  missing required dependency
#   2  user aborted
#   3  smoke test failed after install

set -euo pipefail

# ---------------------------------------------------------------- args
DRY_RUN=0
ASSUME_YES=0
TARGET="${HOME}/.claude"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run) DRY_RUN=1; shift ;;
        --yes|-y)  ASSUME_YES=1; shift ;;
        --target)  TARGET="$2"; shift 2 ;;
        -h|--help)
            sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "Unknown argument: $1" >&2
            exit 2
            ;;
    esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_ROOT="${SCRIPT_DIR}/claude"
BACKUP_DIR="${TARGET}.backup-$(date +%Y%m%d-%H%M%S)"

# ---------------------------------------------------------------- helpers
log()  { printf "[install] %s\n" "$*"; }
ok()   { printf "[install] \033[32m%s\033[0m\n" "$*"; }
warn() { printf "[install] \033[33m%s\033[0m\n" "$*"; }
err()  { printf "[install] \033[31m%s\033[0m\n" "$*" >&2; }

confirm() {
    [[ $ASSUME_YES -eq 1 ]] && return 0
    local prompt="$1"
    read -r -p "[install] ${prompt} [y/N] " ans
    [[ "$ans" =~ ^[Yy] ]]
}

# ---------------------------------------------------------------- step 1: dep check
log "Step 1/5 — checking required dependencies"

# bash >= 4.0 required (mapfile, ${BASH_VERSINFO}).
# macOS ships bash 3.2 at /bin/bash. Users must install bash 4+ via Homebrew
# and run with that interpreter, e.g.:  /opt/homebrew/bin/bash install.sh
if [[ -z "${BASH_VERSINFO+x}" ]] || (( BASH_VERSINFO[0] < 4 )); then
    err "Bash >= 4.0 is required, but found Bash ${BASH_VERSION:-unknown}."
    err "macOS users: install with 'brew install bash' and run: /opt/homebrew/bin/bash install.sh"
    err "Linux users: most distros ship bash 4+. Check your \$SHELL or update bash."
    exit 1
fi
ok "Bash ${BASH_VERSION} (>= 4.0 required)"

if ! command -v claude >/dev/null 2>&1; then
    err "Claude Code CLI not found. Install from https://docs.claude.com/en/docs/claude-code"
    exit 1
fi

CLAUDE_VERSION="$(claude --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1 || echo "0.0.0")"
MIN_VERSION="2.0.0"
ver_ge() {
    [[ "$(printf '%s\n%s' "$1" "$2" | sort -V | head -1)" == "$2" ]]
}
if ! ver_ge "$CLAUDE_VERSION" "$MIN_VERSION"; then
    err "Claude Code $CLAUDE_VERSION found, but >= $MIN_VERSION required."
    exit 1
fi
ok "Claude Code $CLAUDE_VERSION (>= $MIN_VERSION required)"

# ---------------------------------------------------------------- step 2: optional dep detection
log "Step 2/5 — detecting optional dependencies"
if command -v claude >/dev/null 2>&1 && claude mcp list 2>/dev/null | grep -qi mem0; then
    ok "Mem0 MCP detected (T06/T07 history triggers will be active)"
    MEM0_PRESENT=1
else
    warn "Mem0 MCP not detected — discussion history will fall back to local files (~/.claude/discuss-history/)"
    MEM0_PRESENT=0
fi
if command -v tmux >/dev/null 2>&1; then
    ok "tmux detected (panel visualizations available)"
else
    warn "tmux not detected — panel features disabled (discuss still works)"
fi

# ---------------------------------------------------------------- step 3: plan changes
log "Step 3/5 — planning file installation into ${TARGET}"
if [[ ! -d "$SOURCE_ROOT" ]]; then
    err "Source tree missing at $SOURCE_ROOT. Did you clone the repo correctly?"
    exit 1
fi

mapfile -t FILES_TO_COPY < <(cd "$SOURCE_ROOT" && find . -type f | sed 's|^\./||')
if [[ ${#FILES_TO_COPY[@]} -eq 0 ]]; then
    warn "No files in claude/ — this is a skeleton-only release. Nothing to install yet."
    log "Skeleton install complete (no-op). Re-run after 0.2.0 or later."
    exit 0
fi

CONFLICTS=()
for rel in "${FILES_TO_COPY[@]}"; do
    [[ -e "${TARGET}/${rel}" ]] && CONFLICTS+=("$rel")
done

log "Files to install: ${#FILES_TO_COPY[@]}"
log "Existing files that will be overwritten: ${#CONFLICTS[@]}"
if [[ ${#CONFLICTS[@]} -gt 0 ]]; then
    printf '   - %s\n' "${CONFLICTS[@]}"
fi

if [[ $DRY_RUN -eq 1 ]]; then
    log "Dry-run complete. No changes made."
    exit 0
fi

if [[ ${#CONFLICTS[@]} -gt 0 ]]; then
    if ! confirm "Backup conflicting files to ${BACKUP_DIR}/ and continue?"; then
        warn "User aborted."
        exit 2
    fi
fi

# ---------------------------------------------------------------- step 4: backup + copy
log "Step 4/5 — backing up and copying files"
mkdir -p "$TARGET"
if [[ ${#CONFLICTS[@]} -gt 0 ]]; then
    mkdir -p "$BACKUP_DIR"
    for rel in "${CONFLICTS[@]}"; do
        mkdir -p "$(dirname "${BACKUP_DIR}/${rel}")"
        cp -a "${TARGET}/${rel}" "${BACKUP_DIR}/${rel}"
    done
    ok "Backup saved to ${BACKUP_DIR}/"
fi

for rel in "${FILES_TO_COPY[@]}"; do
    mkdir -p "$(dirname "${TARGET}/${rel}")"
    cp -a "${SOURCE_ROOT}/${rel}" "${TARGET}/${rel}"
done
ok "Copied ${#FILES_TO_COPY[@]} files into ${TARGET}/"

# ---------------------------------------------------------------- step 5: smoke test
log "Step 5/5 — running smoke test"
if [[ -x "${SCRIPT_DIR}/tests/smoke-test.sh" ]]; then
    if bash "${SCRIPT_DIR}/tests/smoke-test.sh" "$TARGET"; then
        ok "Smoke test passed"
    else
        err "Smoke test failed. Install may be incomplete."
        err "Restore previous state with: bash uninstall.sh --restore ${BACKUP_DIR}"
        exit 3
    fi
else
    warn "Smoke test script not executable. Skipping."
fi

ok "Install complete."
log "Try it: open a new Claude Code session and type:  /discuss"
log "Docs:  https://github.com/DaeSeokSong/claude-discuss-kit#quickstart"
