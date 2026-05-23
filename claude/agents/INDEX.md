# Agent Index

This directory contains the 9 agent definitions shipped with **claude-discuss-kit v0.2.0**.

Each agent file follows the structure:
- YAML frontmatter: `name`, `description`, `model`, `tools`, `mcpServers`, `status`
- Role boundary (what it does / does not do)
- Tool restrictions
- Collaboration patterns with other agents
- Mem0 auto-trigger references (see `~/.claude/rules-lazy/mem0-templates.md`)

---

## Agent Table

| Agent | Model | Tools | Role |
|-------|-------|-------|------|
| [researcher](researcher.md) | opus | Read, Write, Edit | Paper authoring, experiment analysis, critical evaluation of experimental designs. Validates planner proposals. |
| [planner](planner.md) | opus | Read, Glob, Grep | Architecture design, experiment planning, workflow construction. Read-only codebase access; no code modification. |
| [coder](coder.md) | sonnet | Read, Write, Edit, Glob, Grep, Bash | Code writing, modification, and review. Receives scout reconnaissance; runs surgical, minimal changes. |
| [qa](qa.md) | sonnet | Read, Grep, Glob, Bash | Code verification, testing, call-site impact analysis. Runs structural + mathematical checks first. Includes pre-run experiment checks. |
| [scout](scout.md) | haiku | Glob, Grep, Read, Bash | Codebase reconnaissance for coder and qa. Locates files, functions, and call sites. No code modification. |
| [searcher](searcher.md) | sonnet | WebSearch, WebFetch, Read + 5 MCP servers | Internet search, paper retrieval, API doc lookup, citation reliability (scite). All other agents must delegate search to this agent. |
| [designer](designer.md) | sonnet | Read, Write, Edit, Bash, Glob, Grep | Figure generation: TikZ diagrams and matplotlib plots. Performs UX/UI review after generation. |
| [docs](docs.md) | sonnet | Read, Write, Edit + Confluence MCP | Confluence page and Jira issue management. Requires 3-step user confirmation before any page modification. |
| [gitops](gitops.md) | sonnet | Read, Grep, Bash | Git operations: commit, branch, diff, log. Never runs push/pull directly — provides commands for user to run. |

---

## Cross-agent Collaboration Patterns

```
Code modification workflow:
  main → scout (reconnaissance) → coder (implement) → scout (QA recon) → qa (verify)

Experiment design workflow:
  main → planner (design) → researcher (Go/NoGo verdict) → coder (implement) → qa (verify)

Literature-backed decision:
  researcher/planner/coder → dispatch searcher → receive results → proceed

Documentation workflow:
  main → docs (Confluence/Jira) | gitops (git commit)
```

## Persona and Critique Mode Slots

Each agent supports:
- **3 personas**: Conservative / Innovative / Balanced — defined in `~/.claude/rules/agent-personas.md`.
- **4 critique modes**: cooperative / standard / critical / devil's-advocate — defined in the same file.

Persona assignment is performed at spawn time via the `~/.claude/skills/discuss/SKILL.md` Step 0.6 flow.

## Routing

Full routing table and dispatch rules: `~/.claude/rules/agent-routing.md`.

Spawn prompt 4-element requirement (objective / output_format / tools / task_boundary) applies to all agent spawns — see `~/.claude/rules/agent-routing.md` § Spawn prompt 4-element rule.
