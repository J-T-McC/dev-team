# dev-team

A [Claude Code](https://code.claude.com) plugin that runs feature work the way a small software team does. Six roles take a request from requirements to reviewed code and write everything down in your repo as they go. You choose which steps need your approval.

**Docs: [dev-team.tysonmccarney.com](https://dev-team.tysonmccarney.com/)**

## Install

```
/plugin marketplace add J-T-McC/dev-team
/plugin install dev-team@dev-team
```

Run both inside your project and pick **Install for you, in this repo only (local scope)**. User scope would load the plugin into every session in every project. Then ask Claude to `set up dev-team in this project` ([Get started](https://dev-team.tysonmccarney.com/getting-started/)).

You need macOS or Linux (WSL on Windows) and git. Orca, the Owner board, check-ins, the audit and the retro also need Python 3.9+, and Orca (1.4.280 or newer) needs the GitHub CLI (`gh`).

## How it works

A request moves from the product manager to the designer (UI work only), the principal engineer, a senior developer and the reviewer, routed by an orchestrator. Each hands off through a document in your repo, such as a PRD (product requirements document: what to build and why) or an ADR (architecture decision record: one technical decision and why it was made). The team reviews the plan before anyone writes code. The documents stay in your repo, so you or an agent can look up later how something works, why it was built that way and who approved it ([What each document is for](https://dev-team.tysonmccarney.com/workspace/#what-each-document-is-for)). Small work takes a shorter path, and bugs go straight to a developer ([Pipeline](https://dev-team.tysonmccarney.com/pipeline/)).

Before a feature is released, the reviewer uses it like a person would, and you can try it yourself from a link ([Trying it yourself](https://dev-team.tysonmccarney.com/trying-it/)).

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="examples/agentic-workflow/standard-dark.svg">
  <img alt="Swimlane diagram of one feature on the Orca runtime, with a column for each role. You ask for a notification centre, say what it should have, approve the PRD, a change to it and the design, accept the ADR, try the result, approve the release and say when it goes live. The agents write the documents, build, review and fix it in between." src="examples/agentic-workflow/standard-light.svg">
</picture>

The diagram shows a bigger feature at the `standard` level, with your part in orange. [What is an agentic workflow?](https://dev-team.tysonmccarney.com/agentic-workflow/) explains it and shows the same feature at the `autonomous` level.

You decide how often the team asks you: at every step, or only for what's irreversible, risky or costly. You also decide whether it starts new work on its own ([Autonomy](https://dev-team.tysonmccarney.com/autonomy/)).

## Two ways to run it

By default every role runs in your own Claude Code conversation, one at a time, and a separate agent starts only when it's worth the extra tokens. On the [Orca runtime](https://dev-team.tysonmccarney.com/orca/), every role is its own session in [Orca](https://orca.dev/), and several developers can build at once while your session coordinates. That costs more, because every task starts a fresh session. Either way, each session loads your project's own setup, so trim what the roles don't use ([What your project costs](https://dev-team.tysonmccarney.com/costs/)).

![Orca running a dev-team project: the sidebar lists the coordinator and nine peers by name and role, each in its own worktree on a branch or the default branch; the conversation and the project name are blurred, and the file tree shows the dev-team workspace folders](examples/orca/orca-team.png)

## Extras

Off until you set them up.

- [Orca runtime](https://dev-team.tysonmccarney.com/orca/) (`/dev-team:orca`), with a [recommended setup](https://dev-team.tysonmccarney.com/orca-recommended/) sized for your Claude plan.
- [Owner board](https://dev-team.tysonmccarney.com/board/) (`/dev-team:board`): a page for answering the team's questions, testing what they built, and seeing who is working on what. It works with either runtime.
- [Check-ins](https://dev-team.tysonmccarney.com/checkins/) (`/dev-team:checkins`): Orca automations that keep work moving on a schedule. An idle project costs nothing.
- [Ticket systems](https://dev-team.tysonmccarney.com/tickets/) (`/dev-team:tickets`): Linear, Jira, GitHub Issues or Projects as the source of work. Only what you allow goes back to the tracker.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="examples/board/board-dark.png">
  <img alt="Owner board with sample data: ten teammates drawn as faces, four questions with quick answers and two things to try, today's events with the next two due times, and the work in flight with its progress." src="examples/board/board-light.png">
</picture>

## Update

```
/plugin marketplace update dev-team
/plugin update dev-team@dev-team
```

Every commit is a new version, and merged features and fixes are also tagged as [releases](https://github.com/J-T-McC/dev-team/releases). Updates don't change the files setup copied into your project. Run `/dev-team:sync` afterwards to see what's new and choose what to add ([Updating](https://dev-team.tysonmccarney.com/updating/)).

## Develop the framework locally

```
/plugin marketplace add /path/to/dev-team    # local checkout as a second marketplace
# after edits:
/plugin marketplace update dev-team
/reload-plugins
```

Validate with `claude plugin validate .` and run `tests/*.sh`.

## Layout

| Path | What | Updated by the plugin |
|---|---|---|
| `agents/`, `skills/` | The six roles (the orchestrator is skill-only), the setup skill and the investigate skill | yes |
| `commands/` | `/dev-team:sync`, `tickets`, `checkins`, `board`, `orca`, `audit` and `retro` | yes |
| `templates/`, `workflow/` | Document templates; the pipeline, handoff and communication rules | yes |
| `bin/` | Check-in triggers and the coordinator lock; `peer` and `slot` for the Orca runtime; `board` for the Owner board; `board-drift` for the status table and a claude.ai board; `seed-drift` and `migrate-layout` for sync; `token-audit` for the audit; `retro` for the retro | yes |
| `hooks/` | Session start; the coordinator's guard hooks; the Stop hook that commits an uncommitted workspace; the edit hook that flags a workspace document past the size limit | yes |
| `seeds/` | Files setup and sync copy into a project | no: the project owns its copy |
| `examples/` | A worked workspace, the workflow diagram, the Owner board's screenshots, and an Orca screenshot | yes |
| `site/` | The docs site, built with Astro Starlight and published to GitHub Pages | not used by projects |
