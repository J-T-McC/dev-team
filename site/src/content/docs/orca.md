---
title: Orca runtime
description: Run every role as its own Claude Code session, several in parallel, launched and supervised by Orca from yours.
---

[Orca](https://orca.dev/) is an app for running several coding agents at once, each in its own session. Projects run from Orca can switch to a second runtime. Each role then runs as its own top-level Claude session, a **peer**, never as a subagent. A peer has everything the project gives a normal session: every MCP server, project skill and memory plugin, and Bash. The roles, documents, gates and question docs stay the same.

Your own session becomes the **coordinator**. It routes work, checks gates, keeps `status.md` and takes your approvals. It does no hands-on work, not even a quick fix or a test run, so it's always free to answer you and the peers.

Run the coordinator as an Orca chat: start a Claude agent with Orca's Chat choice, or right-click a coordinator's terminal and choose **Continue in chat**, which keeps the conversation. Peer messages then never touch what you're typing. What you click on the [Owner board](/board/) reaches the coordinator at once, in a chat or a terminal.

## Turn it on

You need [Orca](https://orca.dev/) 1.4.280 or newer. Add one line to the dev-team section of `CLAUDE.md`, in place of its "Run roles in this conversation" rule:

```
- **Runtime: Orca.** Roles run as top-level Orca peers per the dev-team `workflow/orca.md`; never spawn subagents. Team model: opus. Fallback model: sonnet. Peer size limit: 400k. Worktree cards: off.
```

and deny the subagent tool in `.claude/settings.json`, since peers are full sessions and would otherwise have it:

```json
{ "permissions": { "deny": ["Agent"] } }
```

`/dev-team:orca` writes both, and offers the [recommended setup](/orca-recommended/). Without the line the default runtime applies, even inside Orca. Every setting on it is in the [settings reference](/reference/settings/#the-runtime-line).

## Homes and worktrees

Peers live in named homes: `dt-product`, `dt-designer`, `dt-architect`, `dt-reviewer`, and `dt-dev-1`, `dt-dev-2` and so on. Each also gets a random first name, so Orca, the [Owner board](/board/) and the coordinator's reports talk about Bob the developer and Sandra the reviewer. `peer team --rename dt-dev-1 Sandra` changes one.

![Orca running a dev-team project: the sidebar lists the coordinator and nine peers by name and role, each in its own worktree on a branch or the default branch; the conversation and the project name are blurred, and the file tree shows the dev-team workspace folders](../../../../examples/orca/orca-team.png)

A home is made on its first task, or all at once with `peer team --create` if you want the whole team in Orca's sidebar from the start. Setup asks which you want. `--create` makes only the worktrees, so no usage is spent until each home's first task.

Roles that work one after another share the feature's worktree, and only one peer edits a worktree at a time. Independent chains in the task list run as parallel streams, each in its own developer home and child worktree. Streams merge their own work one at a time at the end, then the reviewer starts. A real conflict between them means the plan split the work wrong, so it goes to the principal-engineer as a question.

## A fresh session per task

Every task starts in a new session, so old context can't mislead it, and new MCP servers, settings and plugin updates load. Each home's worktree has its own plugin install, so `peer dispatch` moves it to the main checkout's version first. The new session reads what it needs from the workspace. One measured peer cost about 35k tokens to start, mostly the project's own context ([what it costs](/costs/)).

Closing a session stops the MCP servers it left running and names anything else, such as a dev server, for you to close. A machine-wide service it happened to start, like Docker Desktop, keeps running. `Session caches:` on the Runtime line clears per-session caches as well. `peer sleep <home>` (or `--idle`) closes a session and keeps its worktree for the next dispatch.

## Launch settings

Every launch names its model and effort, so a `/model` typed in another session never reaches a peer.

- `Team model` is an alias such as `opus` or an exact id, with an optional effort (`opus/high`). Peers don't launch without it. Otherwise each role keeps its default effort, and the [Role models](/roles/#models-and-effort) line overrides either, per role.
- A developer's session takes the model and effort in its [task file](/roles/#model-and-effort-per-task). Without a task file it gets the stronger of the project's two developer models, at `xhigh`.
- `Fallback model` is used while the team model is busy or out of usage, until it resets.

Peers launch without Claude Code's advisor, even when your own settings name one: it's [being retired](https://code.claude.com/docs/en/advisor), and stops on January 5, 2027 for subscriptions. An `Advisor:` setting from an older line does nothing, so take it off.

To change the line, edit it and run `peer switch` in the same turn, which moves the live peers over. `DEV_TEAM_CLAUDE` adds flags of your own, such as a permission mode, to every peer's `claude` command.

## The coordinator's loop

The coordinator runs the team through `peer`, a helper around Orca's commands. Between turns it does nothing: Orca wakes it when a peer sends a message. Beside that it keeps `peer watch` running, which costs no tokens and wakes it when a peer needs help: stopped on an error or a usage limit, past its size limit, or working with an unchanged screen for 20 minutes. A failing check or a conflict on a team PR whose owner is idle wakes it too, and goes back to that owner. Plugin hooks keep the coordinator from going idle while anything is unhandled. It never holds its turn on a wait: launches and closes run in the background, so it can keep answering you.

## Sharing the machine

Several peers can use up a machine's memory, so the coordinator puts idle ones to sleep when their role has nothing coming. You don't have to manage this. Test runs, builds, browser runs and other heavy jobs take turns through `slot run <label> -- <command>`: two at a time machine-wide by default, critical path first. Long-lived containers use a separate pool, so they never block tests.

## Remote peers

A home can run on a connected Orca server with `peer dispatch <home> <role> <spec> --on <environment> --worktree <selector>`. The coordinator stays on your machine, and messages, the watcher and the guard hooks work the same. A remote launch takes only the model and effort, though, so the fallback model and `DEV_TEAM_CLAUDE` don't apply there.

You can also run a whole team on each machine, for different projects or for the same one. [Orca's sidebar](/board/orca-sidebar/) can then show every team's Owner board in one place.

## Worktree cards and the browser

`Worktree cards: on` mirrors `status.md` onto Orca's worktree cards and flags a card when you're needed. It's a lighter view than the [Owner board](/board/), and the two can run together. UI checks and mockup snapshots use Orca's built-in browser instead of Playwright, except keyboard and focus checks: its page never has window focus, so those still run in Playwright.

[Check-ins](/checkins/) are the other Orca extra: scheduled runs that keep work moving.

Full rules: [workflow/orca.md](https://github.com/J-T-McC/dev-team/blob/main/workflow/orca.md).
