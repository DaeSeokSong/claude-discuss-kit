---
name: agent-routing
description: Routing rules for the /discuss skill — TeamCreate vs Agent decision, SKILL_DEPTH recursion guard, SendMessage protocol, and spawn-prompt 4-element rule.
status: ready-0.2.0
---

# Agent Routing Rules (discuss-kit scope)

> **Load time**: Always (applies to all conversations using this kit)
> **Core principle**: Match the routing table top-to-bottom; apply the first match.

---

## Agent Roster

| Agent | Role | Model | Core tools | Spawn mode |
|-------|------|-------|-----------|-----------|
| **searcher** | Internet search — papers, technical docs, libraries. Any agent may summon freely. | sonnet | Tavily MCP, WebSearch, WebFetch | Agent (subagent) |
| **scout** | Codebase reconnaissance + full project structure analysis (deepinit mode). Assistant to coder and qa. | haiku | Glob, Grep, Read | Agent (subagent) |
| **planner** | Architecture and experiment design, workflow planning. | opus | Read, Glob, Grep (search → delegate to searcher) | Agent (subagent) |
| **coder** | Code writing, review, modification. | sonnet | Read, Write, Edit, Bash | Agent (subagent) |
| **qa** | Verification, testing, call-site analysis, causal bug tracing (tracer mode). | sonnet | Read, Grep, Bash | Agent (subagent) |
| **researcher** | Paper writing, experiment analysis, critical design evaluation. | opus | Read, Write, Edit (search → delegate to searcher) | solo=subagent / debate=teammate |
| **designer** | Figures, diagrams, visualization. | sonnet | Read, Write, Edit, Bash | Agent (subagent) |
| **docs** | External documentation platforms. | sonnet | Read, Write, Edit, MCP | Agent (subagent) |
| **gitops** | Git — commit, branch, diff, log. | sonnet | Bash(git), Read | Agent (subagent) |

---

## Spawn Tool Selection (MANDATORY)

| Condition | Tool | Notes |
|-----------|------|-------|
| Solo task, return result only | `Agent(subagent_type=...)` | One-way, lightweight |
| Teammates need SendMessage exchange | `TeamCreate` → `Agent(team_name=..., name=...)` | Follow /discuss protocol |
| Debate / cross-watch | `TeamCreate` → `Agent(team_name=..., name=...)` | Broadcast + mutual review |

> **Prohibited**: Calling `Agent(subagent_type=..., team_name absent)` after TeamCreate.
> This creates an independent subagent, not a teammate — SendMessage will fail.

---

## Spawn Prompt 4-Element Rule (MANDATORY — Anthropic official)

Every subagent or teammate spawn prompt must include all four elements:

| Element | Content |
|---------|---------|
| `objective` | One-line task goal — "why is this being done" |
| `output_format` | Response format (word count, sections, tables, etc.) |
| `tools / sources` | Permitted tools, MCP, search scope |
| `task_boundary` | What must NOT be done (no-write / explore-only / etc.) |

Rationale: Anthropic Engineering "Building effective agents" — missing elements cause frequent task duplication and omission across subagents.

---

## Duplicate Teammate Prevention (MANDATORY)

Before calling TeamCreate, always check for existing teams:

```
Pre-TeamCreate checklist:
1. Check the active team list under ~/.claude/teams/
2. Has a team with the same purpose already been created this session?
   YES → TeamCreate forbidden → reuse existing team (continue via SendMessage)
   NO  → proceed to Step 3
3. Is there an active team with a different purpose?
   YES → TeamDelete it, then create a new team
   NO  → TeamCreate
```

| Situation | Action |
|-----------|--------|
| Same-purpose team is active | Reuse — TeamCreate forbidden |
| Different-purpose team is active | TeamDelete, then create new team |
| No active team | TeamCreate |

**Absolute prohibition**: Calling TeamCreate without checking for existing teams.
Creating the same-purpose team twice in one session is forbidden.

---

## /discuss Entry Conditions

Detailed invocation rules: `~/.claude/skills/discuss/SKILL.md`

TeamCreate prerequisites:
- Context window usage < 50%
- Estimated rounds ≤ 3
- SKILL_DEPTH = 0

If any condition fails → force all participants into subagent mode (no TeamCreate).

---

## Routing Table (discuss-kit — MANDATORY)

| Priority | Trigger | Primary | Secondary (if needed) |
|----------|---------|---------|----------------------|
| 9 | "discuss", "review", "critique", "compare", "debate" | **TeamCreate** → teammate spawn | /discuss skill + Spawn Prompt 4-element rule |
| 10 | Simple Q&A / chat | **main direct** | — |

> Other routing entries (code modification, paper search, experiment, figure, git, etc.) are outside the scope of this kit. Refer to the full `agent-routing.md` in the host project if needed.

---

## /discuss Routing Flowchart

```
User request arrives
    │
    ├─ Discuss / debate / review keywords detected?
    │   YES → [main assembles relevant agents as teammates]
    │          e.g., architecture debate: planner + researcher + coder
    │          e.g., design review:      researcher + designer + searcher
    │
    └─ Simple Q&A / chat → [main handles directly]
```

---

## Skill Autonomous Call Rules (agents + teammates)

> Agents may autonomously call skills during work when they pass all four gates.
> Do not pre-define skill chains — each agent judges autonomously based on context.

### 4-Gate Decision (pass all gates in order before calling a skill)

| Gate | Condition | Pass criterion |
|------|-----------|---------------|
| Gate 1 | Whitelist | Skill is listed in this agent's `agents/*.md` allowed-skill list |
| Gate 2 | Necessity | Work cannot be completed or quality degrades significantly without the skill |
| Gate 3 | Quality threshold | Consistency, reproducibility, or accuracy cannot be met without the skill |
| Gate 4 | Context cost | Current context < 60% — if ≥ 60%, delegate skill call to main |

### Depth Limit N=1 (MANDATORY)

- Recursive skill calls during skill execution are **forbidden** (with the /discuss exception below).
- Sequential calls are permitted: skill A completes → skill B may be called.
- Include `SKILL_DEPTH` counter in spawn prompts:

```
SKILL_DEPTH=0 → skill calls permitted (if all 4 gates pass)
SKILL_DEPTH=1 → skill calls forbidden (except /discuss special case)
```

### SKILL_DEPTH Propagation Protocol (MANDATORY)

Include this line at the top of every agent spawn prompt:

```
[SKILL_DEPTH: N]  ← N=0: skill calls allowed / N=1: no skill calls except /discuss
```

- When main spawns an agent directly: `SKILL_DEPTH=0` (default)
- When spawning agents from within a skill: `SKILL_DEPTH=1`
- Agents must read the SKILL_DEPTH at the top of their prompt and decide accordingly.

### /discuss Recursive Call Exception (MANDATORY)

A teammate or subagent spawned by /discuss may call `/discuss` again — **permitted**, but with mandatory constraints:

| Constraint | Detail |
|-----------|--------|
| TeamCreate forbidden | Force subagent-only mode (no teammate spawn) |
| Max participants | ≤ 3 (token budget) |
| Each subagent prompt | Core context only — previous round summary ≤ 200 characters |
| Max rounds | ≤ 1 (collect one round of opinions, then terminate) |
