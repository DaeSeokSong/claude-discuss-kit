#!/usr/bin/env bash
# smoke-test.sh — verify that claude-discuss-kit files were installed correctly.
#
# Usage:
#   bash tests/smoke-test.sh                  # check ~/.claude/
#   bash tests/smoke-test.sh /path/to/dir     # check custom target
#
# Checks (non-destructive):
#   - Required directories exist under target
#   - All files this kit ships are present at target
#   - Markdown files have non-empty frontmatter or content
#   - JSON files parse with python3 if available
#
# Exit codes:
#   0  all checks passed
#   1  one or more checks failed

set -uo pipefail

TARGET="${1:-${HOME}/.claude}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_ROOT="${SCRIPT_DIR}/../claude"

pass()  { printf "  \033[32m✓\033[0m %s\n" "$*"; }
fail()  { printf "  \033[31m✗\033[0m %s\n" "$*"; FAILS=$((FAILS+1)); }
info()  { printf "[smoke] %s\n" "$*"; }

FAILS=0

info "Target: $TARGET"
[[ -d "$TARGET" ]] || { fail "target directory does not exist"; exit 1; }

if [[ ! -d "$SOURCE_ROOT" ]]; then
    info "Source tree missing at $SOURCE_ROOT (skeleton install?). Skipping file presence checks."
    info "Smoke test summary: 0 failures (skeleton mode)."
    exit 0
fi

info "Checking installed files ..."
mapfile -t FILES < <(cd "$SOURCE_ROOT" && find . -type f | sed 's|^\./||')
if [[ ${#FILES[@]} -eq 0 ]]; then
    info "claude/ directory in source has no files yet (skeleton). Skipping presence checks."
    info "Smoke test summary: 0 failures."
    exit 0
fi

for rel in "${FILES[@]}"; do
    if [[ -e "${TARGET}/${rel}" ]]; then
        pass "present: ${rel}"
    else
        fail "missing: ${rel}"
    fi
done

info "Checking markdown content (non-empty) ..."
for rel in "${FILES[@]}"; do
    case "$rel" in
        *.md)
            path="${TARGET}/${rel}"
            if [[ -s "$path" ]]; then
                pass "non-empty: ${rel}"
            else
                fail "empty file: ${rel}"
            fi
            ;;
    esac
done

info "Checking JSON syntax (if any) ..."
if command -v python3 >/dev/null 2>&1; then
    for rel in "${FILES[@]}"; do
        case "$rel" in
            *.json)
                if python3 -c "import json,sys; json.load(open(sys.argv[1]))" "${TARGET}/${rel}" 2>/dev/null; then
                    pass "valid JSON: ${rel}"
                else
                    fail "invalid JSON: ${rel}"
                fi
                ;;
        esac
    done
else
    info "python3 not found, skipping JSON syntax checks."
fi

info "----"
if [[ $FAILS -eq 0 ]]; then
    info "Smoke test summary: ALL PASS (${#FILES[@]} files checked)"
    exit 0
else
    info "Smoke test summary: $FAILS FAILURES out of ${#FILES[@]} files"
    exit 1
fi
