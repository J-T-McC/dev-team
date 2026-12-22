# Friction log

Problems with how the team works, logged as they happen and fixed as maintenance, so the same mistake does not come back and the Owner does not have to stop work to correct it. The log is `<ws>/friction-log.md`, which holds open entries only; finished ones move to `<ws>/friction-done.md`. This file is the canonical home of their rules. `${CLAUDE_PLUGIN_ROOT}/bin/friction` does the bookkeeping, so nobody reads the whole log for it.

## What counts

- **Instructions** — `CLAUDE.md`, skills, the plugin and its templates, memories, specs: wrong, stale, contradictory, or missing.
- **How the team runs** — handoffs, reviews, dispatch, CI, test runs, previews, helpers that do not do what they should.
- **Slowdowns** — waits, reruns, stalled jobs, steps that take longer than they should.
- **Token burns** — long reads, repeated work, costly loops, output nobody needed, a session start made heavy by project context no role uses (`CLAUDE.md`, skills, MCP servers, hook output).
- **Repeated problems in the product work** — the same kind of UX miss, bug, wrong assumption, or review finding again.
- **Course corrections** — any time the Owner stops work to correct it.

## Logging

- **Any role logs friction in the same turn it hits it.**
- **Head a new entry with the id `bin/friction id` prints,** from any worktree: the time and four random characters, made without reading the log, so roles writing at the same moment never share one. When an open entry already covers it (`grep '^## ' <ws>/friction-log.md` lists them), raise that entry's count and add one line instead. A problem a done entry covers that comes back is a new entry naming it (`261130-0915-x2mb is back`): its fix did not hold. Entries from before ids keep their numbers (`## 12. `).
- **Each entry gives:** the area (from the list above), what happened, what it cost (the Owner's time, tokens, a delay), the cause in the workflow, how many times, and what changed — or `open`.
- **Every report ends with one line:** `Friction: none`, or what was logged (`Friction: logged 261209-1432-k4qx; +1 on #7`).

```
## 261209-1432-k4qx — A plan named a test helper that does not exist
- **Area:** instructions (plan and task files)
- **What happened:** T02 said to use `UserFactory`; there is none, and the developer wrote one.
- **Cost:** one failed run, about 20k tokens.
- **Cause:** the plan named the helper without opening it.
- **Times:** 2
- **Changed:** open
```

## Fixing

Fixing is maintenance, done by the orchestrator (the coordinator under the Orca runtime): between features, or when the Owner asks, pick the entry that stands out — it keeps repeating, or it costs the most — and change the workflow so it stops: a rule in the project's `CLAUDE.md` or `CLAUDE.local.md`, a spec template, a helper script, a memory. Record the change in the entry, move it with `bin/friction done <id>`, and tell the Owner in one line.

- **Finished entries move to `<ws>/friction-done.md`, whole and newest first:** one whose change is made, and one closed without a change (a duplicate, or not ours to fix: its Changed line says why). `bin/friction closed` lists those whose Changed line is no longer `open`; `bin/friction done <id>…` moves them without passing their text through anyone's context.

- Changes to checked-in files that agents load (`CLAUDE.md`, `AGENTS.md`, project skills) go to the Owner first: they reach everyone on the repository.
- A fix that belongs in the dev-team plugin itself goes to the Owner as a suggestion for it.
- Token burns are measured, not guessed: `/dev-team:audit` (`${CLAUDE_PLUGIN_ROOT}/commands/audit.md`) finds what the team's sessions pay to read files and load at start, and records each run here as one entry.
- What the Owner has to chase, repeat or correct is found the same way: `/dev-team:retro` (`${CLAUDE_PLUGIN_ROOT}/commands/retro.md`) reads what they typed in a week, and records each run the same way.
