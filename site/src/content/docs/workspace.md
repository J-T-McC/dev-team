---
title: Workspace
description: Where the team keeps its documents, what each one is for, how they're named, and guest mode for projects you don't own.
---

Everything the team writes goes in one workspace inside your project. Each feature gets its own folder. Shared material sits at the root.

```
dev-team/                 workspace root
  status.md               work in flight: phase, role, blockers, approvals
  status-done.md          finished work, newest first
  triage.md               requests only a person can do
  friction-log.md         what slowed the team down, still open
  friction-done.md        friction entries that are finished or aged out
  architecture/           ADRs: adr-001-session-storage.md
  backlog/                index.md, archive.md, B001-bulk-import.md
  fixes/                  2026-10-18-login-timeout.md
  standards/  stack/
  features/               (can live anywhere)
    user-auth/            brief.md or prd.md, discovery.md, design.md, mockups/,
                          plan.md, tasks/, questions/, review.md, owner-test.md
```

## What each document is for

| Document | Written by | What it's for |
|---|---|---|
| Brief (`brief.md`) | product-manager | Most ticket work: what's asked, what's out of scope, and how review will know it's done. |
| PRD, product requirements document (`prd.md`) | product-manager | Bigger work: the problem, who it's for, the goals, what's in and out of scope, and the acceptance criteria. It says what to build and why, never how. |
| Discovery (`discovery.md`) | product-manager, designer or principal-engineer | A time-boxed look into something that blocks a decision, ending in a recommendation. |
| Design spec and mockups (`design.md`, `mockups/`) | designer | UI work only: flows, screens, states, components and accessibility. |
| Plan (`plan.md`) | principal-engineer | How it gets built: architecture, data model, interfaces and risks, tied to the acceptance criteria. |
| ADR, architecture decision record (`architecture/`) | principal-engineer | One significant technical decision: the question, the options, what was chosen and why, and when. A later ADR can supersede it, but the reasoning stays on file. |
| Tasks (`tasks/`) | principal-engineer; the senior-developer adds completion notes | One buildable step each, with its own acceptance criteria and tests. |
| Question (`questions/`) | the role that's stuck; the owning role answers | A gap asked and answered in writing instead of guessed at. |
| Review (`review.md`) | reviewer | Findings against the acceptance criteria, plan and standards, with a recommended decision. |
| Owner test (`owner-test.md`) | orchestrator | What you said while [trying the feature](/dev-team/trying-it/), and where each point went. |
| Fix record (`fixes/`) | senior-developer | A bug or chore: what broke, why, and the fix. |
| Backlog item (`backlog/`) | product-manager, principal-engineer or senior-developer; the product-manager orders them | Work deferred for later: scope cuts, tech debt, known bugs. |
| Status (`status.md`, `status-done.md`) | orchestrator | Each piece of work in flight: its phase, who has it, blockers and gates passed. Finished work moves to `status-done.md`. |

The team reviews and refines the planning documents before anyone writes code, and keeps them in the workspace when the work is done. A document with a [gate](/dev-team/pipeline/) records who signed it off and when. A sample feature, filled in: its [PRD](https://github.com/J-T-McC/dev-team/blob/main/examples/workspace/features/user-authentication/prd.md) and [ADR](https://github.com/J-T-McC/dev-team/blob/main/examples/workspace/architecture/adr-001-session-storage.md).

## The Workspace line

One line in the dev-team section sets the layout:

```
- **Workspace:** `dev-team` · features `dev-team/features` · folders `slug` · committed
```

| Setting | Values | Default |
|---|---|---|
| root (first value) | any folder | `dev-team` (guest mode: `.dev-team`) |
| `features` | any folder, inside the root or not | `<root>/features` |
| `folders` | `slug` for small projects, `F###-slug` for large ones, `<ticket>-slug` for work from tickets | `slug` |
| committed | `committed`, `not committed` | `committed` |
| `just me` | there or not | not there |

A project with no Workspace line uses `docs`, so older projects keep working. Change a setting only together with a move. `/dev-team:sync` moves the files, and also moves an old type-first layout (`docs/product/`, `docs/plans/`) into feature folders.

## Whose project

Setup's first question fills the line in. For a shared project of yours, the section goes in `CLAUDE.md` and the workspace is committed with your code. For one that's yours alone for now (`just me`) or someone else's ([guest mode](#guest-mode)), it goes in `CLAUDE.local.md`, and the workspace keeps its own history outside the repository. With "just me" the conventions are yours. When you want the team in, ask to share dev-team and the workspace moves into your code.

## Small files on purpose

Agents re-read the live files all the time, so finished work moves out to `status-done.md`, `backlog/archive.md` and `friction-done.md`. A live brief, plan or design stays under about 25 KB (`standards/documentation.md` § Size and reading). Past that, a hook warns the agent. Edits replace old text instead of piling up below it, because git keeps the history.

In a features folder shared with other people, the team writes only in folders it created.

## Guest mode

This is for a project you don't own, where the team doesn't use dev-team and mustn't see it. The section goes in `CLAUDE.local.md` and the plugin is installed at local scope. Their `CLAUDE.md`, `.gitignore` and `.claude/settings.json` are never edited. By default the workspace is `.dev-team/`, a hidden folder their agents' searches skip.

Their conventions win, from commits to test commands, and nothing the team writes in their repository or tracker mentions dev-team.

The workspace is listed in `.git/info/exclude` and is a git repository of its own, which a Stop hook commits whenever it changes. Give it a remote (`git -C .dev-team push -u origin HEAD`) and the hook pushes too, so your other machines can pull the specs. Keep feature folders inside the root, or they get no history.

Full rules: [workflow/workspace.md](https://github.com/J-T-McC/dev-team/blob/main/workflow/workspace.md).
