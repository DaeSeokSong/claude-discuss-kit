---
name: discuss
description: Thin command wrapper that delegates to skills/discuss/SKILL.md — multi-agent discussion, recommendation-first team setup, optional 4-stage customization wizard.
status: ready-0.2.0
---

# /discuss

This command is a thin wrapper. All workflow logic lives in `~/.claude/skills/discuss/SKILL.md`.

## Usage

```
/discuss <topic>
/discuss              ← auto-detects topic from current context
```

## What happens when you invoke /discuss

1. `skills/discuss/SKILL.md` is loaded.
2. The topic is decomposed into sub-items (Step 0.5).
3. A recommended team setup is auto-generated and displayed (Step 0.6 Stage 0).
4. User chooses: **proceed as-is** or **customize** (4-stage wizard: pool / team / persona / critique mode).
5. Agents are spawned via `TeamCreate` (teammate mode) or `Agent` (subagent mode), depending on context conditions.
6. Structured rounds run until consensus or escalation.
7. Meeting log is written; Mem0 T06 saves the consensus; team is cleaned up.

For full details — preconditions, state-file format, spawn-prompt template, persuasion-defense rules — read `~/.claude/skills/discuss/SKILL.md`.
