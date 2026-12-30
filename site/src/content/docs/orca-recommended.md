---
title: Recommended setup
description: One command that sets up an Orca team, with its models, worktrees, git and PR flow, tests and safety rules.
---

This is an [Orca](/dev-team/orca/) configuration that has been used daily for weeks on a Claude Max plan. One command applies it.

## Turn it on

Setup offers it when it finds Orca. In a project that's already set up, ask for it, or run:

```
/dev-team:orca recommended [small | medium | large]
```

Every home draws on your usage limits, so the team's size follows your plan:

| Size | Plan | Homes |
|---|---|---|
| small | Pro | one each: product, designer, architect, reviewer, developer |
| medium | Max 5x | small, plus a second developer |
| large | Max 20x | two reviewers and four developers |

Setup suggests a size from your plan. On Pro it suggests running the team in the conversation instead, because every Orca task starts a fresh session and Pro's limits run out fast.

It shows each change as a diff and writes only what you approve: the Runtime line, a `## Team setup` section of rules in `CLAUDE.md`, and your testing standard's full-suite rule, changed to match. Then it asks for what only you know: the full test command, the outside services the team may use, a spending cap, test accounts and a workspace remote. Anything you skip stays as `⟨…⟩`, and the team asks you before relying on it.

## Models

Every role runs on `claude-opus-5-6`, the strongest model on [Anthropic's coding benchmarks](https://www.anthropic.com/claude-opus-5-6-and-sonnet-5-6). It needs Claude Code 2.1.354 or newer and 30-day data retention, and on Enterprise an admin has to turn it on. Setup checks that your account can use it, and picks `claude-opus-5-5` if it can't.

Every peer runs at `xhigh` effort, with one exception: a developer whose [task file](/dev-team/roles/#model-and-effort-per-task) already settles the solution builds at `medium`. More effort barely changes how well Opus 5.6 codes. On FrontierCode 2.0 it scores between 55.7% and 57.6% at every level. That test doesn't cover planning a feature, though, so work nobody has planned stays at `xhigh`. Start the coordinator with `claude --effort high`.

Developers use Sonnet 5.6 only when the lead engineer's task file says so, because the plan leaves nothing to decide. On the same test, a try at `medium` costs $0.59 against $1.35 for Opus, and scores 46.6% against 56.0%. Raising Sonnet's effort doesn't fix that: at `xhigh` it costs $1.61 and still scores lower than Opus at `medium`. So a Sonnet task that gets stuck, or comes back from review with changes, moves to Opus. We haven't measured whether Sonnet's extra rework cancels the saving. If you'd rather not use it, add `- **Role models:** senior-developer: opus`.

There's no fallback model, since the session and weekly limits are shared by every model. If your team model has a weekly cap of its own, add one without: `claude-fable-5-2` as the team model and `claude-opus-5-6` as the fallback, say. Plans change, so check yours.

## What changes from the defaults

Only these parts differ from how the plugin works by default:

- Each home has its own worktree, and a new home needs your yes.
- Developers start each task on a new branch from the default branch, one PR per ticket to start. The product manager, designer and lead engineer never branch, and their worktrees move to the latest default branch before each task.
- The reviewer runs and uses the reviewed commit in its own worktree, and never touches the developer's branch.
- PRs stay drafts until the reviewer approves. Peers never merge.
- While working, peers test only what changed, then the related suites. The full suite runs when the coordinator says.
- Tests never call paid services, new services and installs need your yes unless the stack names them, and production is read only when an action depends on it.
- The workspace is its own repository, pushed so other machines get the specs, unless yours is already committed with the code.

## Changing it

Edit the Runtime line or a rule in Team setup, or ask: `/dev-team:orca worktree cards on` makes one change at a time. After a model change, `peer switch` moves the live peers over. When the plugin adds a rule later, [`/dev-team:sync`](/dev-team/updating/) reports it and you choose whether to take it.

The reasons are in [`workflow/orca-recommended.md`](https://github.com/J-T-McC/dev-team/blob/main/workflow/orca-recommended.md), and the exact text the command writes is in [`seeds/orca-recommended.md`](https://github.com/J-T-McC/dev-team/blob/main/seeds/orca-recommended.md).
