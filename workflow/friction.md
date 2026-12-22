# Friction log

Problems with how the team works, logged as they happen and fixed as maintenance, so the same mistake does not come back and the Owner does not have to stop work to correct it. The log is `<ws>/friction-log.md`, which holds open entries only; finished ones move to `<ws>/friction-done.md`. This file is the canonical home of their rules. `${CLAUDE_PLUGIN_ROOT}/bin/friction` does the bookkeeping, so nobody reads the whole log for it. Entries from before ids keep their numbers (`## 12. `).

## What counts

- **Instructions** — `CLAUDE.md`, skills, the plugin and its templates, memories, specs: wrong, stale, contradictory, or missing.
- **How the team runs** — handoffs, reviews, dispatch, CI, test runs, previews, helpers that do not do what they should.
- **Slowdowns** — waits, reruns, stalled jobs, steps that take longer than they should.
- **Token burns** — long reads, repeated work, costly loops, output nobody needed, a session start made heavy by project context no role uses (`CLAUDE.md`, skills, MCP servers, hook output).
- **Repeated problems in the product work** — the same kind of UX miss, bug, wrong assumption, or review finding again.
- **Course corrections** — any time the Owner stops work to correct it.

**Not friction:** a mistake that the check meant for it caught (a review finding, a failing test), until the same kind comes back; and a slip or an outside hiccup that was over at once.

## Impact

A best guess, from what it cost this time. What it might have cost counts only for a real near miss.

| Impact | What it cost | What happens to it |
|---|---|---|
| **high** | It reached the Owner (their time, a correction, something wrong they were shown), or did harm or nearly did: lost work or data, a leaked secret, real money, a live system, a real person | fixed first; stays until it is fixed |
| **medium** | Work redone, or half an hour or more | fixed when it stands out; stays until it is fixed |
| **low** | A few minutes or a few steps | waits to see whether it comes back: the third time makes it medium, and one not seen again in seven days the team worked (days with something logged) leaves the log |

## Logging

- **Any role logs friction in the same turn it hits it, starting with `bin/friction find <words>`,** from any worktree: a few words for what went wrong. It searches the open and the finished entries, so nobody opens either file to look, and prints those that match and a blank entry with its id.
- **An entry covers it, open or finished:** `bin/friction again <id>`. It raises the count, sets the day it was last seen, and brings a finished entry back into the log. Add a line to the entry only for what is new this time, and raise the impact (`bin/friction grade`) when this time cost more.
- **None does:** fill in the blank entry and add it to the log. A low one is its impact, its times and one line on what happened; the others also give the area (from the list above), what it cost, the cause in the workflow, and what changed — or `open`.
- **Every report ends with one line:** `Friction: none`, or what was logged (`Friction: logged 261209-1432-k4qx (medium); again #7`).

```
## 261209-1432-k4qx — A plan named a test helper that does not exist
- **Impact:** medium
- **Times:** 2, 2026-12-09 to 2026-12-14
- **What happened:** T02 said to use `UserFactory`; there is none, and the developer wrote one, then removed it.
- **Area:** instructions (plan and task files)
- **Cost:** about 40 minutes of work redone.
- **Cause:** the plan named the helper without opening it.
- **Changed:** open
```

## Fixing

Fixing is maintenance, done by the orchestrator (the coordinator under the Orca runtime): between features, or when the Owner asks, run `bin/friction tidy`. It moves out the low entries that did not come back, lists what to fix first — by impact, then by how often — and names entries with no impact yet: grade those. Then pick from the top and change the workflow so it stops: a rule in the project's `CLAUDE.md` or `CLAUDE.local.md`, a spec template, a helper script, a memory. Record the change in the entry, move it with `bin/friction done <id>`, and tell the Owner in one line.

- **Finished entries move to `<ws>/friction-done.md`, whole and newest first:** one whose change is made, one closed without a change (a duplicate, or not ours to fix: its Changed line says why), and a low one that aged out (`tidy` moves it). `bin/friction closed` lists those whose Changed line is no longer `open`; `bin/friction done <id>…` moves them without passing their text through anyone's context.

- Changes to checked-in files that agents load (`CLAUDE.md`, `AGENTS.md`, project skills) go to the Owner first: they reach everyone on the repository.
- A fix that belongs in the dev-team plugin itself goes to the Owner as a suggestion for it.
- Token burns are measured, not guessed: `/dev-team:audit` (`${CLAUDE_PLUGIN_ROOT}/commands/audit.md`) finds what the team's sessions pay to read files and load at start, and records each run here as one entry.
- What the Owner has to chase, repeat or correct is found the same way: `/dev-team:retro` (`${CLAUDE_PLUGIN_ROOT}/commands/retro.md`) reads what they typed in a week, and records each run the same way.
