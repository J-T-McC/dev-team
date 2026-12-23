---
title: On your phone
description: The claude.ai version of the Owner board, for your phone or for sharing.
---

The Owner board only opens on your computer. For one you can open on your phone or share, ask `/dev-team:board` for the claude.ai version. It's a private artifact that shows what's waiting for you and the work in flight. You can't answer on it, so reply in the conversation instead.

A project uses one version or the other. This one needs Claude Code's `Artifact` and `ArtifactData` tools. In an Orca chat, turn on Orca's **Claude's Artifact tool** setting.

## What the states mean

| State | Meaning |
|---|---|
| `planning` | requirements through technical design |
| `building` | being built |
| `review` | in review |
| `fixing` | fixing review findings or a failed check |
| `ready` | reviewed, checks green |
| `owner` | waiting on you, with a matching question at the top |
| `blocked` | blocked on something the team must clear |
| `queued` | not started yet |
| `held` | you said to wait. Shown muted, and nobody asks again |
| `done` | finished. It stays until you've seen it, then goes |

Full rules: [workflow/board-claude-ai.md](https://github.com/J-T-McC/dev-team/blob/main/workflow/board-claude-ai.md).
