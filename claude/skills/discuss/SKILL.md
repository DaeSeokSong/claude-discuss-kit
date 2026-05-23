---
name: discuss
description: Multi-agent discussion skill — auto topic decomposition, agent assignment, and consensus loop with recommendation-first team setup and optional 4-stage customization.
status: ready-0.2.0
---

# /discuss — Multi-Agent Discussion

Auto-decomposes a topic, assigns agents optimally, and drives internal consensus.
**Hierarchical team structure** + **Subagent/Teammate hybrid** — execution mode determined automatically by role and context conditions.

## Auto-trigger conditions

- Keywords: "discuss", "review", "validate", "critically evaluate", "compare approaches"
- Two or more viable implementation approaches exist
- New architecture design or modification is requested

---

## § Hierarchical Team Structure (MANDATORY)

**Leader**: spawned as a teammate. Analyzes assigned sub-items, calls assistants, synthesizes opinions, reports to main.
**Assistant**: a sub-agent spawned directly by the leader.

| Assistant type | Spawn tool | When to use |
|---------------|------------|-------------|
| **subagent** | `Agent(subagent_type=...)` | Short lookup, one-way result return |
| **teammate** | `Agent(team_name=..., name=...)` | Assistants need cross-reference or iterative feedback |

**Assistant model constraint (MANDATORY)**: assistants must use a strictly lower-tier model than the leader.

| Leader model | Allowed assistant models |
|-------------|--------------------------|
| opus | sonnet, haiku |
| sonnet | haiku |
| haiku | no assistants permitted |

---

## § Mandatory critic — researcher (MANDATORY)

`researcher` participates in every discussion. Only the role label differs.
- **Research discussions**: default role — critical research reviewer.
- **Non-research discussions**: labeled `critic(researcher)`. Include this block at the top of the spawn prompt:

```
researcher acts as a critical research reviewer; in this discussion the role is **critical evaluator**.
Focus on mathematical flaws, logical contradictions, and infeasible assumptions.
```

**Team-wide debate rules (MANDATORY)**: listen (quote the opponent's argument verbatim) → acknowledge (revise position if the critique is valid) → rebut (provide specific counter-evidence if not) → converge (reach a compromise or declare deadlock).

---

## § _workspace Hybrid Data Transfer (MANDATORY)

| Data size | Transfer method |
|-----------|----------------|
| ≤ 200 chars | Embed directly in `SendMessage` |
| > 200 chars | Save to `_workspace/{agent}_{topic}.md`; pass only the path |

**Path convention**:
```
${LONG_TERM_ROOT:-~/.claude/long-term}/<project>/meetings/<YYYY>/<MM>/<DD>/<meeting-title>/_workspace/
```

---

## § Meeting-log + _workspace Unified Path (MANDATORY)

```
${LONG_TERM_ROOT:-~/.claude/long-term}/<project>/meetings/<YYYY>/<MM>/<DD>/<meeting-title>/
├── meeting-log.md
└── _workspace/
    └── {agent}_{topic}.md
```

- `<project>`: project name derived from cwd
- `<YYYY>/<MM>/<DD>`: meeting date
- `<meeting-title>`: topic converted to snake_case

---

## § Meeting-log Format (MANDATORY)

5W1H header + chat-log body.

```markdown
# {Meeting title}

## Who · When · Where · What · Why · How

| Field | Value |
|-------|-------|
| **Who** | {agent (role), ...} |
| **When** | {YYYY-MM-DD} |
| **Where** | {meeting-log path} |
| **What** | {topic, 1 line} |
| **Why** | {background, 1–2 lines} |
| **How** | {team structure summary} |

---

## Discussion log

### Round 1

> **planner**: {design proposal + rationale, 1–3 sentences}
> **researcher**: {rebuttal + evidence}
> **coder**: {implementation perspective}

**Round 1 conclusion**: {consensus reached / open issues}

### Round 2
...

---

## Final consensus
- {consensus items}

## Open issues
- {list, or "none"}

## _workspace references
- [{agent}_{topic}.md](_workspace/{agent}_{topic}.md)
```

**Format rule**: each utterance uses `> **agent-name**: {content}`. Speaker order: proposer → critic → verifier → explorer. Subagent results use the same format.

---

## § Agent Execution Mode — Subagent vs Teammate

| Persona | Actual agent | Default mode | Rationale |
|---------|-------------|--------------|-----------|
| A (moderator) | main | — | Always handled by main |
| B (status analysis) | scout + coder perspective | **subagent** | Codebase lookup and report; one-way |
| C (solution design) | planner | **teammate** | Proposal → critique → revised proposal cycle |
| D (critical review) | researcher / critic(researcher) | **teammate** | Rebuttal → immediate verification → counter-rebuttal |
| E (code validation) | qa | **teammate** | Implementation error detection, questions, rebuttals |
| F (evidence gathering) | searcher | **subagent** | External source collection and report; one-way |

> B and F are always subagents. C, D, E are assessed individually (see § Assignment criteria below).

---

## § Teammate vs Subagent Assignment Criteria (MANDATORY)

### Preconditions (force all-subagent)

```
Condition 0. SKILL_DEPTH=1 → TeamCreate forbidden → force all-subagent
             (≤3 agents, each prompt ≤200 chars of core context, ≤1 round)
Condition 1. Context < 50% not met → force all-subagent (50% pre-gate)
             At 70%+ context usage → runtime auto-switch (see § Runtime auto-switch)
Condition 2. discuss-state.md initialization confirmed
```

### Per-role individual assessment (MANDATORY)

| Criterion | teammate | subagent |
|-----------|----------|----------|
| Interaction | Must react to other agents' opinions | Independent opinion submission sufficient |
| Rounds | 2+ exchanges expected | Single opinion collection sufficient |
| Role relationship | Opposing sides (proposer vs critic) | Parallel analyses (independent viewpoints) |
| Data dependency | Agent A's analysis must be verified by Agent B | Each works from independent data |

**Assignment rule**: if 2 or more of the 4 criteria match teammate → use teammate; otherwise → subagent.

**Assignment example**:
```
Architecture discussion:
  planner (teammate)    — proposes design, receives critique, re-proposes [interaction✓ rounds✓ opposing✓]
  researcher (teammate) — rebuts planner, validates assumptions [interaction✓ opposing✓ data-dep✓]
  coder (subagent)      — independent implementation-difficulty assessment [1 report]
  scout (subagent)      — existing code impact scan [1 report]
```

**Team composition report must include assignment rationale (MANDATORY)**:

```
| Agent      | Role             | Mode      | Rationale |
|------------|------------------|-----------|-----------|
| planner    | design proposal  | teammate  | interaction✓ rounds✓ opposing✓ (3/4) |
| researcher | critical review  | teammate  | interaction✓ opposing✓ data-dep✓ (3/4) |
| coder      | impl assessment  | subagent  | 1 independent report (0/4) |
```

---

## § Teammate Runtime Auto-Switch (teammate → subagent)

```
Triggers:
  1. No SendMessage response (2 consecutive) → replace that teammate with a subagent
     → inject full discuss-state.md contents into the subagent prompt
  2. TeamCreate / teammate spawn failure → switch all to subagent
  3. 5 rounds exceeded without consensus → escalate to main with open-issue list

On any switch: confirm discuss-state.md is saved → use Subagent Spawn Prompt template → report 1 line to user
```

---

## § No-Compact Guard + Shutdown Sequence (MANDATORY)

**Compaction is forbidden while a discuss session is active.**
If compaction occurs mid-round, reload discuss-state.md and restart from the last completed round.

**Shutdown sequence (MANDATORY)**:

```
1. Write meeting log (per § Meeting-log Format above)
   1.5. Save Mem0 consensus (MANDATORY): see mem0-auto.md T06
        Fallback: record in meeting-log.md "## Final consensus" section
        Local fallback (no Mem0 MCP): append to ~/.claude/discuss-history/{team_name}-{date}.md
2. SendMessage(target="all", message="discuss complete — clear")
3. bash ~/.claude/scripts/tmux-panels.sh purge   # only if tmux panels were used
4. TeamDelete
```

---

## Core Architecture Principles

**State file** — **append immediately after every SendMessage exchange**:
`~/.claude/teams/{team_name}/discuss-state.md`

- 1 SendMessage = 1 append (do not wait until the round is complete)
- At round end: add `### Round N end` separator + consensus status
- On session resume: continue from the last append point

**Subagent mode**: `Agent` tool + `subagent_type`. Inject the full prior-round log into the prompt. Agent exits immediately after returning.
**Teammate mode**: `TeamCreate` → `Agent(team_name, name)`. Save discuss-state.md at each round end. Follow `~/.claude/rules/agent-routing.md` § Duplicate-teammate prevention.

---

## Execution Flow

Parse `$ARGUMENTS`, then proceed in order:

1. **Check for existing teams (MANDATORY)**: scan `~/.claude/teams/` for active teams
   - Same-purpose team + state exists → ask user whether to resume
   - Same-purpose team (no state) → reuse (TeamCreate forbidden)
   - Different-purpose team → TeamDelete, then create new team
   - No active team → proceed to step 2

1.5. **Cross-validation check**: if topic involves papers or research evidence:
   ```
   Run paper cross-validation first? (Y/N)
   ```
   - Y: run `/paper-read --consensus` → inject results into agent prompts
   - N: proceed to step 2
   - Auto-prompt: show question when keywords include "paper", "research", "evidence", "prior work", "validation"
   - Skip condition: pure code/architecture discussion, or user says "no papers"

1.6. **Mem0 cross-channel pre-search (MANDATORY)**: see `~/.claude/rules-lazy/mem0-templates.md` T07
   Compile results as "## Prior context" → inject into leader spawn prompt.
   Mem0 unavailable: use Grep over long-term/ and short-term/ as fallback.
   Local fallback: read `~/.claude/discuss-history/` for previous sessions on the same topic.

2. **Topic decomposition** (see § Step 0.5)
2.5. **Customization wizard** (see § Step 0.6) — discussion mode / team composition / personas / critique modes
3. **Agent assignment** — confirm researcher/critic(researcher) is included + apply Step 0.6 results
4. **Execution mode decision** (§ Assignment criteria) — per-role individual assessment
5. **Team composition report** → user approval (show Step 0.6 integrated result)
6. Initialize `~/.claude/teams/{team_name}/discuss-state.md`
7. Create meeting-log directory + `_workspace/`
8. **Run Round 1** (see § Discussion process)
9. Unanimous consensus → **execute § Shutdown sequence** / Deadlock → escalate to user

---

## § Step 0.5 — Topic Decomposition (MANDATORY)

| Dimension | Example sub-items |
|-----------|------------------|
| Theory / math | Mathematical basis, convergence conditions, complexity |
| Implementation | Code change scope, dependencies, interfaces |
| Performance / efficiency | FLOPs, memory, latency |
| Experimental evidence | Paper results comparison, ablation studies |
| Biological plausibility | Neuroscience mechanism correspondence (omit if irrelevant) |
| Codebase status | Applicability of existing code, conflict risk |
| Risk | Failure scenarios, rollback feasibility |

Output format:
```
Topic decomposition:
1. [Item A] — owner: {agent} — key question: ...
2. [Item B] — owner: {agent} — key question: ...

Proceed with this structure?
```

---

## § Step 0.6 — Recommendation-first + Optional Customization (MANDATORY)

> **Purpose**: immediately after Step 0.5, auto-generate and display a recommended setup, then let the user choose "proceed as-is" or "customize". Customization follows a 4-stage sequential wizard: agent pool → team structure → per-agent persona → per-agent critique mode.
> **Timing**: runs immediately after Step 0.5 (topic decomposition) and before § Agent assignment. **Cannot be skipped by a shortcut command** — always runs.
> **Fast path**: if the user responds "as-is", "Y", or "recommended" after seeing Stage 0, apply the recommendation immediately. The 4-stage wizard only activates on an explicit "customize" response.

---

### [Stage 0] Auto-generate + display recommended setup (MANDATORY — always runs)

main auto-generates the recommendation from Step 0.5 results without waiting for user input.

#### Recommendation generation rules

| Dimension | Rule |
|-----------|------|
| **Agent pool** | Agents assigned in Step 0.5 + researcher (always required) — do not add others automatically |
| **Team structure** | Single team (`main`); leader auto-selected by priority: planner > researcher > coder |
| **Personas** | Apply `~/.claude/rules/agent-personas.md § Auto-assignment rules` (default balanced persona + 1 contrasting persona for diversity) |
| **Critique modes** | All `standard` + 1 `devil's-advocate` auto-assigned (for teams ≥ 3 agents; devil's advocate defaults to researcher) |

#### Recommended-setup output format (MANDATORY)

```
Step 0.6 — Recommended discussion setup (auto-generated)

| Team   | Agent    | Role   | Persona      | Critique mode     |
|--------|----------|--------|--------------|-------------------|
| main   | {leader} | leader | {persona_id} | {critique_mode}   |
| main   | {agent1} | member | {persona_id} | {critique_mode}   |
| main   | {agent2} | member | {persona_id} | devil's-advocate  |

Proceed?
  - **Y / "as-is" / "recommended"** → apply recommendation and start discussion
  - **"customize" / "modify"** → enter 4-stage sequential customization wizard
  - **Specific change** (e.g., "change researcher persona only") → jump to that stage only
```

#### Branch logic

| User response | Next step |
|--------------|-----------|
| `Y` / `as-is` / `recommended` / `proceed` | Apply recommendation → start discussion (skip 4-stage wizard) |
| `customize` / `modify` / `change` | Enter [1/4] sequentially |
| `change {agent} persona` | Jump to [3/4] for that agent, then confirm |
| `change {agent} critique mode` | Jump to [4/4] for that agent, then confirm |
| `change team structure` | Start from [2/4] |
| `add agent` / `remove agent` | Start from [1/4] |

> Stage 0 output **cannot be skipped**. The user must see the recommended setup at least once before the discussion starts.

---

### 4-Stage Customization Wizard (runs only when user responds "customize" or requests a specific change)

---

#### [1/4] Agent pool selection

Default recommended agents are derived from Step 0.5 results. The user may add more.

```
[1/4] Agent pool

Default recommended agents (from topic decomposition):
- {agent1}    [{assigned item}]
- {agent2}    [{assigned item}, mandatory critic]
- {agent3}    [{assigned item}]

Additional available agents:
- designer  (figures and diagrams)
- docs      (documentation)
- qa        (validation and testing)
- searcher  (web and paper search)
- scout     (codebase reconnaissance)
- gitops    (git operations)

Add any agents? (list names / "none" / "as recommended")
```

Response handling:
- "none" / "as recommended" → use default recommendation
- Agent names listed → extend pool with those additions

> **Constraint**: `researcher` (or `critic-researcher`) is always included per § Mandatory critic — cannot be removed.

---

#### [2/4] Team structure

Once the agent pool is confirmed, choose single team / multiple teams / single team with custom leader.

```
[2/4] Team structure

Options:
1. Single team (default) — all agents in one team; leader auto-selected
2. Multiple teams — split by sub-topic; specify leaders and members
3. Single team + custom leader selection
```

##### Option 2 (multiple teams) procedure

```
→ How many teams?
[user] N

→ Team 1 name?
[user] {team1-name}
→ Team 1 ({team1-name}) leader — select:
  1) {agent1}  2) {agent2}  ...  N) {agentN}
[user] {number}
→ Team 1 ({team1-name}) members (multi-select from remaining agents):
  1) ...  2) ...
[user] {numbers}

→ Team 2 name?
... (repeat for all N teams)
```

##### Team structure confirmation output (MANDATORY)

```
Team structure confirmed:
| Team    | Leader   | Members    |
|---------|----------|------------|
| {team1} | {leader} | {members}  |
| {team2} | {leader} | {members}  |
```

##### Options 1 and 3

- Option 1: auto team name (e.g., `main`); leader selected by priority: planner > researcher > coder
- Option 3: single team; user selects leader; output immediately

---

#### [3/4] Per-agent persona assignment (iterate over each agent)

After team structure is confirmed, present persona choices for each agent one at a time. No auto-assignment — each must be explicitly selected.

```
[3/4] Per-agent personas

▶ {agent1} ({team} {role})
   1) {persona from agent-personas.md}  — {creed summary}
   2) {persona from agent-personas.md}  — {creed summary}
   3) {persona from agent-personas.md}  — {creed summary}

   Select?
[user] {number}
  → {persona_id} applied

▶ {agent2} ({team} {role})
... (repeat for all agents)
```

> Persona option text (creed, priorities, output style) is loaded from `~/.claude/rules/agent-personas.md` and printed verbatim.
> Shortcut: if user says "default personas" or "auto" → apply `agent-personas.md § Auto-assignment rules` in bulk.

---

#### [4/4] Per-agent critique mode assignment (iterate over each agent)

After persona assignment, present critique mode choices for each agent one at a time.

```
[4/4] Critique modes — per-agent

▶ {agent1} ({team} {role})
   1) cooperative      — accelerate consensus; minimize opposing views
   2) standard         — balanced mode; raise well-reasoned opinions
   3) critical         — demand evidence for every claim; actively surface risks
   4) devil's-advocate — intentionally oppose dominant views

   Select?
[user] {number}

▶ {agent2} ({team} {role})
... (repeat for all agents)
```

> Shortcut: if user says "all critical", "all standard", "all cooperative", etc. → skip per-agent iteration and apply in bulk.

---

### Integrated final output (MANDATORY)

After all 4 stages, print the complete configuration. The user may change individual items:

```
Final discussion configuration:

| Team    | Agent    | Role   | Persona      | Critique mode   |
|---------|----------|--------|--------------|-----------------|
| {team1} | {agent1} | leader | {persona_id} | {critique_mode} |
| {team1} | {agent2} | member | {persona_id} | {critique_mode} |
| {team2} | {agent3} | leader | {persona_id} | {critique_mode} |
| ...     | ...      | ...    | ...          | ...             |

Proceed? (Y / specify change)
```

Change handling:
- "Y" → start discussion
- "change researcher persona" → return to [3/4] for that agent and re-select
- "change qa critique mode" → return to [4/4] for that agent and re-select

---

## § Agent Assignment Reference

A–F are defaults. **Include only what is needed; add what is missing.** D is always mandatory.

| Persona | Actual agent | Role | Include when |
|---------|-------------|------|-------------|
| A | main | moderate discussion, drive consensus, detect deadlock | always |
| B | scout + coder perspective | codebase status, technical feasibility | code/implementation discussion |
| C | planner | architecture draft, overall design direction | design/structure discussion |
| D | researcher / critic(researcher) | flag mathematical/logical flaws | **always mandatory** |
| E | qa | detect implementation errors, assess testability | code changes involved |
| F | searcher | gather recent papers and case studies | external evidence needed |

**Exclusion rules**: pure theory discussion (no code changes) → exclude B, E / no paper evidence needed → exclude F (D cannot be excluded)
**Model assignment**: opus (critical review, validity, math) / sonnet (design, exploration, implementation) / haiku (quick validation, simple edits)

---

## § Discussion Process

**Principle**: run internally until all participating agents reach consensus. Apply § _workspace rules for data transfer.

### [Subagent mode] Round execution

```
Round N:
  1. Spawn participating agents as subagents (Agent tool, subagent_type specified)
  2. Each prompt includes: role, assigned sub-items, full context, prior-round summary
     (from discuss-state.md), instruction to return opinion
  3. Immediately append to discuss-state.md upon return (speaker + opinion summary)
  4. After all subagents have returned: add `### Round N end` + consensus status
  5. Check consensus
```

### Subagent Spawn Prompt Template (MANDATORY)

> Based on Step 0.6 results, auto-inject headers:
> `[TEAM: ...]` `[ROLE: ...]` `[PERSONA: ...]` `[CRITIQUE_MODE: ...]`
> Persona creed and critique mode guidance come from `~/.claude/rules/agent-personas.md`.

```
[SKILL_DEPTH: 1]
[TEAM: {team_name}]
[ROLE: {leader|member}]
[PERSONA: {persona_id}]
Persona creed: {copied from agent-personas.md}
Priorities: {from agent-personas.md priorities field}
Output style: {from agent-personas.md output-style field}

[CRITIQUE_MODE: {cooperative|standard|critical|devil's-advocate}]
{Mode-specific behavior guidance — see agent-personas.md § Critique mode table}

You are {name} ({leader|member}) in team {team_name} discussing {discuss_topic}.
Team members: {list of other agents in the same team, with their persona and critique mode summary}
Discussion topic: {topic}
Assigned sub-items: {item list}

{# Non-research discuss only #}
researcher acts as a critical research reviewer; in this discussion the role is **critical evaluator**.
Focus on mathematical flaws, logical contradictions, and infeasible assumptions.

{# Teams of 3 or more agents — devil's advocate assignment (MANDATORY) #}
Because the team has 3 or more agents, explicitly assign 1 agent as **devil's advocate**.
The devil's advocate intentionally opposes dominant views to prevent premature convergence and sycophantic agreement.
Rationale: ACL 2025 "Voting or Consensus: How to Improve LLM's Performance on Factual Questions?" —
without role diversity, LLM multi-agent debates exhibit sycophantic convergence.
Assignment format: "[devil's advocate: {name}] — raise intentional counter-arguments to dominant consensus; demand evidence"

=== Prior round log ===
{full contents of discuss-state.md}
=======================

Instructions:
- Write your Round {N} opinion. Format: [Round N — {name}] / Opinion: ... / Evidence: ... / Consensus: agree or disagree (state issue)
- No code changes — analysis and opinion only.
- Data > 200 chars: save to _workspace/{name}_{topic}.md and return path only.
- Exit immediately after returning result.
```

**Devil's advocate assignment example** (3+ agents):
```
Team:
  planner (teammate)            — design proposal
  researcher (teammate)         — critical review
  [devil's advocate: coder] (subagent) — intentionally opposes design proposal
  scout (subagent)              — codebase status scan
```

### [Teammate mode] Round execution

```
Prerequisite: TeamCreate({team_name}) → confirm team created

Round N:
  1. Spawn with Agent(team_name, name, subagent_type). Include [SKILL_DEPTH: 1] at top of prompt.
  2. Express opinion → exchange via SendMessage
     → ≤200 chars: send directly / >200 chars: save to _workspace, pass path
     → **Append to discuss-state.md immediately after each SendMessage** (MANDATORY)
  3. Round end: add `### Round N end` + consensus status
  4. Check consensus. Context ≥70% → execute § Runtime auto-switch
```

**Duplicate teammate prevention**: follow `~/.claude/rules/agent-routing.md` § Duplicate-teammate prevention.

### Consensus check flow (common to both modes)

```
Round N result
  → all agree → consensus → report to user → execute § Shutdown sequence
  → disagreement → identify disagreeing pair → Round N+1 (spawn only the disagreeing pair)
    prompt: each agent's Round N position + the other's position + "find common ground" instruction
    → re-check consensus → repeat if disagreeing pairs remain
    → same pair, same issue, 5 rounds → escalate

Escalation format:
Issue: {content}
{Agent A} position: ...
{Agent B} position: ...
Please make the final decision.
```

---

## § Persuasion-Attack Defense (MANDATORY — Scientific Reports 2026)

Empirically demonstrated: when one agent uses a strong persuasive tone in multi-agent debate, others tend to agree without verifying evidence. To prevent consensus poisoning:

### Round operation rules
- **Hard round cap**: ≤ 3
- **Dominance detection**: strip speaking rights from an agent that meets any of:
  - Utterance length > 2× the round average
  - Repeats conclusory statements with no citations
  - Dismisses another agent's evidence without examining it

### Additional consensus rules
- **Unanimity ≠ reliability**: even on unanimous consensus, verify that the devil's advocate held their position for at least 1 round
- 1-round unanimity → suspect premature convergence → force 1 additional round
- Consensus failure → judge (main) rewrites the prompt and runs Round N+1 (CONSENSAGENT pattern)

### Consensus quality indicators
| Indicator | Threshold | Reliability |
|-----------|-----------|-------------|
| Rounds completed | ≥ 2 | high |
| Devil's advocate utterances | ≥ 1 | high |
| Evidence citation rate | ≥ 70% | high |
| 1-round unanimity | — | **low — additional verification required** |

References: Scientific Reports 2026 "Persuasion driven adversarial influence in multi-agent LLM debate"; ACL 2025 "Voting or Consensus: How to Improve LLM's Performance on Factual Questions?"

---

## § Prompt Rewrite on Consensus Failure (CONSENSAGENT Pattern)

If all rounds ≤ 3 fail to reach consensus:
1. judge (main) extracts the core contested issue (most frequent disagreement)
2. Converts the issue to an explicit question → rewrites spawn prompt
3. Runs Round N+1 — total rounds remain ≤ 4
4. Still unresolved after 4 rounds → main makes the final call (request user decision)

Reference: CONSENSAGENT (2025) — disagreement signals a prompt deficiency; prompt rewriting outperforms simply adding rounds.

---

## § State File Format

`~/.claude/teams/{team_name}/discuss-state.md`:

```markdown
# {team_name} discussion state

## Topic
{topic}

## Sub-items
1. {item} — owner: {agent}

## Participating agents
- {persona}: {role} ({model}) [teammate/subagent]

## Execution mode
{teammate / subagent / switch history}

## Round log

### Round 1
{agent}: {opinion summary} / consensus: {agree/disagree}
disagreeing pair: {A} ↔ {B} — issue: {content}

### Round 1 end
Consensus: {yes/no}

## Final consensus
{consensus content or escalation reason}

## _workspace files
- _workspace/{agent}_{topic}.md — {content summary}
```

---

## § Session Resume Protocol

```
1. Check for discuss-state.md under ~/.claude/teams/
2. If found, notify user:
   "Previous discussion interrupted: {team_name}, last progress: Round {N},
    disagreeing pair: {A} ↔ {B}. Resume? (y/n)"
3. y → load state file → run precondition check → resume teammate/subagent
4. n → delete state file → start new discussion
```

---

## § Team Composition Report Format

```
Team composition report:
┌────────────────────────────────────────────────────────────┐
│ Discussion topic: {topic}                                   │
│ Sub-items: N                                               │
│ Current context: N% → execution mode: {teammate/subagent}  │
│ Discuss type: {research/non-research} → D role: {researcher/critic} │
├────────────────────────────────────────────────────────────┤
│ Members:                                                    │
│  ✅ A (moderator): main                                     │
│  ✅ {persona}: {agent} ({model}) [teammate] — reason        │
│  ✅ D (critical review): researcher ({model}) [teammate]    │
│  ❌ {persona}: excluded — reason                            │
├────────────────────────────────────────────────────────────┤
│ Meeting log: ${LONG_TERM_ROOT:-~/.claude/long-term}/        │
│   <project>/meetings/<YYYY>/<MM>/<DD>/<title>/meeting-log.md│
│ State file: ~/.claude/teams/{name}/discuss-state.md        │
└────────────────────────────────────────────────────────────┘
Proceed with this configuration?
```

---

## § Recursive Invocation (SKILL_DEPTH=1 enforced)

`/discuss` may be called again from within a running `/discuss` session — but TeamCreate is forbidden (all-subagent mode forced), ≤ 3 agents, ≤ 1 round, prompt ≤ 200 chars.
Details: `~/.claude/rules/agent-routing.md` § /discuss recursive invocation exception.

---

## § Teammate Execution Environment Guide

| Mode | Behavior | Recommended when |
|------|----------|-----------------|
| in-process (auto) | Single Claude session calls all agents turn by turn — synchronous | General discussion and consensus (current default) |
| tmux | Independent Claude session per panel; SendMessage is async | Large discussions (5+ agents), long-running independent tasks |
| bg (daemon) | Background daemon — managed via agents view | Training monitoring, non-interactive automation |

`settings.json` `teammateMode: "auto"` — in-process is the current default.

---

## § Cross-Watch Protocol

See `~/.claude/rules/agent-routing.md` § Cross-Watch.
Auto-applies when an analysis team and a paper team are both active simultaneously.

---

## Skip conditions

- Simple bug or syntax fix
- Cases where a single correct answer is evident
- User explicitly says "proceed immediately"

---

## Usage examples

```
/discuss architecture trade-offs for the new data pipeline
/discuss LoRA vs Adapter performance comparison
/discuss                    ← auto-detects topic from current context
```
