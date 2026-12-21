---
title: Roles
description: The six roles, what each one owns, and how to choose their models.
---

A role is a set of rules, not a separate program: a skill, `dev-team:<role>`, and for the five working roles an agent that loads it. A role runs in your conversation unless its agent pays for itself, such as for parallel work. Every role has your full toolset and uses your project's own skills: the lead engineer names the ones each task needs (a testing skill, say), and the developer and reviewer open those first. No role does another's job.

| Role | What it does |
|---|---|
| orchestrator | routes work between phases, checks gates and keeps `status.md`; ask it "what's next?" |
| product-manager | owns requirements: briefs and PRDs (product requirements documents), whether a feature has UI, answers to requirement questions, design approval, and the backlog's order |
| designer | UI work only: one committed concept, mockups of the key screens, and a spec of flows, states, components, interactions and accessibility. Avoids the looks and phrases AI tools fall back on, unless your brand uses them |
| principal-engineer | owns technical design: the plan, ADRs (architecture decision records) for significant decisions, and the task list |
| senior-developer | builds one task at a time, with tests, and takes fast-path bugs and chores |
| reviewer | the independent check: compares the change with the acceptance criteria, plan, design spec and standards, [uses it like a person would](/dev-team/trying-it/), rates each finding by severity, and recommends a decision |

Each document they write, and what it's for: [Workspace](/dev-team/workspace/#what-each-document-is-for).

A review always runs in a fresh context, never in the conversation that wrote the code. Under the [Orca runtime](/dev-team/orca/), the orchestrator is your own session, called the coordinator. With a design tool connected through MCP (Figma, Penpot or similar, named in `standards/design.md`), the designer builds mockups there, on your existing components. Otherwise they're HTML files. If you have creativity, design or writing skills installed, the designer opens them before the concept and before writing any product text.

## Models and effort

The plugin pins no model. Roles use the conversation's model inline, your default subagent model as agents, and the project's Team model under Orca. Default effort:

| Role | Effort |
|---|---|
| product-manager, designer, principal-engineer, reviewer | `xhigh` |
| senior-developer | `high` |
| orchestrator (your session) | start it with `claude --effort xhigh` |

These suit any model. On Claude Opus 5.6, coding gains little above `medium`, so the [recommended Orca setup](/dev-team/orca-recommended/#models) runs developers there to save usage.

Override any role with one line in `CLAUDE.md`:

```
- **Role models:** designer: opus/high; senior-developer: sonnet; reviewer: high
```

Each entry is `<role>: <model>[/<effort>]` or `<role>: <effort>`, and roles left out keep their defaults. A model is an alias (`opus`, `sonnet`, `haiku`), or under Orca an exact id such as `claude-opus-5-6`. The line applies when a role runs as an agent or Orca peer, not inline.

### Effort follows the task

Those levels are where a role starts. A developer building from a finished plan doesn't need much more thinking, but one chasing a bug does. So the level changes with the task:

- The lead engineer marks a task `Effort: xhigh` when its hard part is still open.
- Work handed over as a goal with no steps, bugs nobody has explained, investigations and risky work start at `xhigh`. A thinking role's small errands run at `medium`.
- A developer who hits a failure they can't explain uses the `dev-team:investigate` skill, which raises effort for the rest of that turn and works through the possible causes in order.
