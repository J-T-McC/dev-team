---
title: Roles
description: The six roles, what each one owns, and how to choose their models.
---

Each role is a skill, `dev-team:<role>`, and the five working roles also have an agent that loads it. A role runs in your conversation unless a separate agent is worth the extra tokens, for example for parallel work. Every role has your full toolset and uses your project's own skills: the lead engineer names the ones each task needs (a testing skill, say), and the developer and reviewer open those first. No role does another's job.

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
| product-manager, designer, principal-engineer, senior-developer, reviewer | `xhigh` |
| orchestrator (your session) | start it with `claude --effort xhigh` |

Override any role with one line in `CLAUDE.md`:

```
- **Role models:** designer: opus/high; reviewer: high
```

Each entry is `<role>: <model>[/<effort>]` or `<role>: <effort>`, and roles left out keep their defaults. A model is an alias (`opus`, `sonnet`, `haiku`), or under Orca an exact id such as `claude-opus-5-6`. The line applies when a role runs as an agent or Orca peer, not inline.

### Model and effort per task

A developer starts at `xhigh` because most work reaches them with something still to work out. When the lead engineer has written a plan and broken it into tasks, each task file says which model and effort to build it with, and why:

| The developer's task | Model | Effort |
|---|---|---|
| Nothing is left to decide: the plan gives the files, the interfaces, the approach and the tests | `sonnet` | `medium` |
| The solution is settled, but fitting it into the code takes judgment | `opus` | `medium` |
| Part of the solution is open, or the work is risky: permissions, moving existing data, changing a public interface | `opus` | `xhigh` |
| There's no task file: a bug, a chore, a brief, an investigation, fixes after a review | `opus` | `xhigh` |

To use two other models, name them for the developer on the Role models line, strongest first: `senior-developer: fable, opus`. The task files then choose between those. With one model there, such as `senior-developer: opus`, developers always use it. If the line says nothing about developers and your Team model isn't Opus, the Team model takes Opus's place. Without Orca, your session's model does.

The orchestrator passes the choice on and never picks a weaker one. You can, by telling it which model to use.

If a developer on Sonnet hits a failure they can't explain, they stop and write down what they found, and a new session continues the task on Opus at `xhigh`. The same goes for fixes when the review asks for changes. On Opus, the developer keeps the task and uses the `dev-team:investigate` skill, which raises effort for the rest of that turn and works through the possible causes in order.

The other roles run at their own level, apart from small errands such as a one-line edit, which run at `medium`. A task built in your conversation uses the conversation's model and effort, whatever its file says.
