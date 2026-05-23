# Changelog

All notable changes to claude-discuss-kit will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.0] — 2026-05-24

### Added — First functional release

- **`claude/skills/discuss/SKILL.md`** (~790 lines) — full multi-agent discussion logic:
  recommendation-first team setup, Stage 0 auto-generation, Stage 1–4 customization wizard
  (pool / team / persona / critique mode), SKILL_DEPTH=1 recursion guard, hierarchical team
  structure with leader/assistant model tiering, hybrid subagent/teammate execution mode,
  meeting-log format, _workspace data transfer convention, runtime auto-switch, no-compact
  guard, shutdown sequence, Mem0 T06/T07 wiring with local fallback.
- **`claude/commands/discuss.md`** — thin command wrapper that delegates to `SKILL.md`.
- **`claude/agents/`** — 9 agent definitions extracted, English-translated, and sanitized:
  researcher, planner, coder, qa, scout, searcher, designer, docs, gitops. Each with
  frontmatter (`name`, `description`, `model`, `tools`, `status`), role boundaries, tool
  allowlist, persona slot, critique-mode slot, cross-agent collaboration patterns.
  Total ~1245 lines.
- **`claude/agents/INDEX.md`** — 58-line catalog of all 9 agents (name, model, tool count, role).
- **`claude/rules/agent-routing.md`** (~169 lines) — `/discuss`-relevant routing only:
  TeamCreate vs Agent decision matrix, SendMessage protocol, SKILL_DEPTH propagation,
  spawn-prompt 4-element rule. Non-discuss routing entries (paper-read, experiment,
  workflow, ralph-loop, parallel-dispatch, loop, goal, commit, etc.) dropped.
- **`claude/rules/agent-personas.md`** (~192 lines) — full 27-persona catalog
  (9 agents × 3 personas: conservative / innovative / balanced) + 4 critique modes
  (cooperative / standard / critical / devil's-advocate) + auto-assignment rules
  + spawn prompt integration with `[TEAM] / [ROLE] / [PERSONA] / [CRITIQUE_MODE]` headers.
- **`claude/rules-lazy/mem0-templates.md`** (~171 lines) — only T06 (save discuss consensus)
  and T07 (search prior discussions, 3-channel batched). All other T-numbered templates
  dropped. Local fallback (`~/.claude/discuss-history/`) documented.

### Sanitization applied during extraction

- Korean prose translated to terse technical English across all 14 extracted files
  (~3000 source lines → ~2700 distributed lines).
- Project names removed (NeuroPlast, glom_ff, brain_inspired, msk-foundation-model, etc.)
  and replaced with neutral placeholders.
- User-specific absolute paths normalized (`/home/dssong/` → `~/`).
- Personal info, internal Confluence/Jira URLs, Korean cultural references stripped.
- Cross-references rewritten to the kit's canonical layout.

### Changed

- README: status badge `skeleton-0.1.1` → `ready-0.2.0`.
- README: Heads-up box removed (placeholders are now real files).
- README: "What gets installed" section updated to reflect real 15-file payload.
- Roadmap: 0.2.0 marked complete; 0.3.0 scope shifted to examples + history viewer.
- `.claude-plugin/marketplace.json`: version 0.1.1 → 0.2.0, status `skeleton-0.1.1` → `ready-0.2.0`, `INDEX.md` added to agents list.

### Removed

- `claude/agents/README.md`, `claude/rules/README.md`, `claude/rules-lazy/README.md`
  (0.1.1 placeholders — superseded by real content).

## [0.1.1] — 2026-05-24

### Added
- `install.sh` Bash ≥ 4.0 version check (rejects macOS default Bash 3.2 with actionable message)
- README Quickstart heads-up box: 0.1.0 installs placeholders only
- README platform requirements box: Bash 4+, macOS Homebrew path, WSL2 for Windows

### Changed
- README dependency table: Bash row now points to `brew install bash` for macOS users

## [0.1.0] — 2026-05-23

### Added
- Repository skeleton (directory tree, license, gitignore, changelog)
- Apache 2.0 license + NOTICE
- `install.sh` bootstrap with backup / dry-run / dependency check
- `uninstall.sh` with restore from backup
- `tests/smoke-test.sh` for frontmatter and presence checks
- Claude Code plugin manifest stub (`.claude-plugin/marketplace.json`)
- Placeholder directories for skills / agents / rules / examples / docs
- README with quickstart, persona catalog reference, and dependency table

### Notes
- This is the skeleton release. Actual `skills/discuss/SKILL.md`, agent
  definitions, and rule extracts ship in 0.2.0.
- No Mem0 calls are wired yet. Local fallback (`~/.claude/discuss-history/`)
  is documented as the default for 0.1.0.
