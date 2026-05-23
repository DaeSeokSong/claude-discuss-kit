---
name: mem0-templates
description: Mem0 call templates for /discuss — T06 (save consensus) and T07 (search prior discussions, 3-channel batched).
status: ready-0.2.0
---

# Mem0 Call Templates (discuss-kit scope: T06, T07)

> **Load time**: Lazy — load when T06 or T07 trigger fires (see `~/.claude/rules/mem0-auto.md` §2).
> **Scope**: This file contains only T06 and T07. All other templates (T01–T05, T08–T37) are in the host project's `rules-lazy/mem0-templates.md`.
> **Convention**: All templates follow the `mem0-auto.md` §1 metadata convention — text must begin with `[YYYY-MM-DD] [project-name]`.

---

> **Mem0 MCP fallback**: If Mem0 MCP is not connected, fall back to local files at
> `~/.claude/discuss-history/<date>-<topic>.md`.
> The discuss skill auto-detects MCP availability and switches to local-file mode transparently.

---

## T06 — Save discuss consensus (fires after /discuss completes)

**Trigger**: /discuss session ends and a consensus has been reached.

```python
add_memory(
    text="discuss YYYY-MM-DD [project-name] [topic]: consensus=[consensus content]. rationale=[rationale]. dissent=[if any, otherwise omit]",
    metadata={"category": "discuss", "source": "discuss"}
)
```

### Field guide

| Field | Required | Content |
|-------|----------|---------|
| `YYYY-MM-DD` | Yes | Date of the discuss session |
| `[project-name]` | Yes | Project identifier (e.g., `my-project`). Prevents cross-project retrieval contamination. |
| `[topic]` | Yes | Short topic label (kebab-case recommended: `arch-refactor`, `loss-fn-choice`) |
| `consensus` | Yes | Final agreed position, 1–3 sentences |
| `rationale` | Yes | Key evidence or reasoning that drove the consensus |
| `dissent` | Optional | Remaining objections or minority positions, if any |

### Deduplication (MANDATORY before add)

Search for an existing record on the same topic before saving:

```python
# 1. Search for existing record
results = search_memories(
    query="[project-name] [topic] discuss consensus",
    filters={"metadata": {"category": "discuss"}},
    limit=3
)

# 2a. Similar record found → update_memory
update_memory(memory_id="<existing-id>", text="<updated text>")

# 2b. No similar record → add_memory (template above)
```

### Example

```python
add_memory(
    text="discuss 2026-05-24 my-project arch-refactor: consensus=Use adapter pattern to decouple data layer from model core. rationale=Eliminates 3 circular imports found by scout; aligns with existing interface boundaries. dissent=coder raised concern about adapter overhead in hot path — agreed to profile in Phase 2.",
    metadata={"category": "discuss", "source": "discuss"}
)
```

---

## T07 — Search prior discussions before /discuss starts (3-channel batched)

**Trigger**: /discuss session is about to start; main runs this before spawning teammates.

> Reduced from 5 sequential channels to 3 (2 merged + 1 standalone) to minimize context overhead.
> Mem0 does not support OR filters natively; channel merging is approximated via expanded query keywords.

```python
# Channel 1: discuss history + related decisions (merged query)
search_memories(
    query="[project-name] [topic] discussion consensus decision prior",
    filters={"metadata": {"category": "discuss"}},
    limit=5
)

# Channel 2: experiment results + paper evidence (merged query)
search_memories(
    query="[project-name] [topic] experiment result paper baseline metric",
    filters={"metadata": {"category": "experiment"}},
    limit=5
)

# Channel 3: user feedback (standalone)
search_memories(
    query="[project-name] [topic]",
    filters={"metadata": {"category": "feedback"}},
    limit=3
)
```

### Project-name prefix convention (MANDATORY)

Every `search_memories` query must include `[project-name]` as a prefix to prevent results from other projects contaminating the current session.

```python
# Correct — project name scopes the search
search_memories(query="my-project arch-refactor discussion consensus", ...)

# Prohibited — missing project name causes cross-project contamination
search_memories(query="arch-refactor discussion consensus", ...)
```

Cross-project search (intentional) is the only exception — in that case, use other filters (e.g., `source`) to narrow scope.

### Partial failure handling

If one or more channels fail:
- Skip the failed channel; merge results from successful channels only.
- Report at the top of the retrieved context: `[partial: 2/3 channels — feedback failed]`
- Proceed with /discuss if at least 1 channel succeeds.
- On full failure (0/3), stop and notify the user.
- For failed channels, attempt Grep fallback on local discuss-history files:
  `~/.claude/discuss-history/<date>-<topic>.md`

### Retrieved context usage

After running all three channels, pass the merged results to main as a context block:

```
## Prior Context (T07 retrieval)
[partial: 3/3 channels]

### discuss + decision
- [YYYY-MM-DD] consensus on X: ...
- [YYYY-MM-DD] decision on Y: ...

### experiment + paper
- [YYYY-MM-DD] Phase N result: acc=87.3%, ...
- [YYYY-MM-DD] paper Z: key finding ...

### feedback
- [YYYY-MM-DD] user correction: ...
```

Main injects this block into each teammate spawn prompt under `tools / sources`.

### Example

```python
# Channel 1
search_memories(
    query="my-project loss-fn-choice discussion consensus decision prior",
    filters={"metadata": {"category": "discuss"}},
    limit=5
)

# Channel 2
search_memories(
    query="my-project loss-fn-choice experiment result paper baseline metric",
    filters={"metadata": {"category": "experiment"}},
    limit=5
)

# Channel 3
search_memories(
    query="my-project loss-fn-choice",
    filters={"metadata": {"category": "feedback"}},
    limit=3
)
```
