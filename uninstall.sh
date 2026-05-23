#!/usr/bin/env bash
# uninstall.sh — remove claude-discuss-kit files installed into ~/.claude/
#
# Usage:
#   bash uninstall.sh                    # remove only the files this kit ships
#   bash uninstall.sh --dry-run          # show what would be removed
#   bash uninstall.sh --restore BACKUP   # also restore files from a backup dir
#   bash uninstall.sh --target DIR       # uninstall from DIR instead of ~/.claude/
#
# This script only removes files that exist in the source tree (claude/<subdirs>).
# It will NOT touch unrelated files in your ~/.claude/ directory.

set -euo pipefail

DRY_RUN=0
RESTORE_DIR=""
TARGET="${HOME}/.claude"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run) DRY_RUN=1; shift ;;
        --restore) RESTORE_DIR="$2"; shift 2 ;;
        --target)  TARGET="$2"; shift 2 ;;
        -h|--help)
            sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *) echo "Unknown argument: $1" >&2; exit 2 ;;
    esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_ROOT="${SCRIPT_DIR}/claude"

log()  { printf "[uninstall] %s\n" "$*"; }
ok()   { printf "[uninstall] \033[32m%s\033[0m\n" "$*"; }
warn() { printf "[uninstall] \033[33m%s\033[0m\n" "$*"; }
err()  { printf "[uninstall] \033[31m%s\033[0m\n" "$*" >&2; }

if [[ ! -d "$SOURCE_ROOT" ]]; then
    err "Source tree missing at $SOURCE_ROOT. Cannot determine which files to remove."
    exit 1
fi

mapfile -t FILES_TO_REMOVE < <(cd "$SOURCE_ROOT" && find . -type f | sed 's|^\./||')
log "Found ${#FILES_TO_REMOVE[@]} kit files. Checking target ${TARGET}/ ..."

REMOVED=0
MISSING=0
for rel in "${FILES_TO_REMOVE[@]}"; do
    if [[ -e "${TARGET}/${rel}" ]]; then
        if [[ $DRY_RUN -eq 1 ]]; then
            log "would remove: ${TARGET}/${rel}"
        else
            rm -- "${TARGET}/${rel}"
        fi
        REMOVED=$((REMOVED+1))
    else
        MISSING=$((MISSING+1))
    fi
done

if [[ $DRY_RUN -eq 1 ]]; then
    log "Dry-run: ${REMOVED} files would be removed, ${MISSING} not present."
    exit 0
fi
ok "Removed ${REMOVED} files (${MISSING} were not present)."

# Clean up empty dirs we ship (best-effort, ignore failures)
for d in agents skills commands rules rules-lazy; do
    [[ -d "${TARGET}/${d}" ]] && rmdir --ignore-fail-on-non-empty "${TARGET}/${d}" 2>/dev/null || true
done

if [[ -n "$RESTORE_DIR" ]]; then
    if [[ ! -d "$RESTORE_DIR" ]]; then
        err "Restore directory not found: $RESTORE_DIR"
        exit 1
    fi
    log "Restoring backup from $RESTORE_DIR ..."
    cp -a "$RESTORE_DIR"/. "$TARGET"/
    ok "Backup restored."
fi

ok "Uninstall complete."
