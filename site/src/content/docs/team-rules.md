---
title: Team rules
description: How the roles ask questions, check their work, back up their claims, talk to you, and learn from what goes wrong.
---

These rules apply to every role, at every autonomy level. Everything the team writes, from documents to commit messages, is short and plain, and code comments explain only what the code can't, such as the reason for a non-obvious choice.

## Questions go to the owner

A role missing information checks the workspace and past decisions, then asks the role that owns the answer, and only then asks you. It never invents an answer. Each question is its own file in the feature folder, and only the work waiting on it pauses.

| Topic | Who answers |
|---|---|
| requirements, scope, priorities, UX direction | product-manager |
| screens, states, components, interactions | designer |
| architecture, technology, task scope and order | principal-engineer |
| implementation detail | senior-developer |
| process, routing, status | orchestrator |
| new business decisions, major decisions, releases, anything unowned | you |

## Assume mistakes

Agents make mistakes, and long sessions drift, so each role treats its own output and every input as possibly wrong. Before handing off, it checks its work against the assignment and says what it couldn't verify. It questions incoming work that looks off, but the owner decides. If it can't do a step because it lacks access or the step needs a person, it marks the work as blocked on you and says exactly what it needs.

## Evidence

A claim about existing code names the file and line it came from, and an unchecked claim is written as an assumption. Nothing goes into scope without proof that it happens, such as a reproduction or a log. Plans propose the smallest thing that does the job, with any extra as one optional line and its cost.

A task that doesn't need an outside service runs with outbound calls blocked, and one that does carries a request cap. Paid jobs run once or twice, on your go.

## Talking to you

Whoever reports to you answers your questions first, and asking about something doesn't start work on it. Decisions about the product, money, production, and real accounts or people come to you. Agents do the work they can do without asking you about it. Questions come in the chat or on the [Owner board](/dev-team/board/), never as a pop-up.

You shouldn't need to remember an earlier chat to follow a message. Each one is short, in full sentences, and says what the work is and where it stands, with links to anything worth opening. The team writes for a developer: a new `.env` variable is called that and you see its name, and a missing permission check is called that too. If you aren't one, say so in the project's `CLAUDE.md` and the team also explains what each thing does. A question starts with what someone does and what happens then. After that it says why the team needs you and what they recommend. If you have a part in a longer plan, you get the whole plan first.

When you're waiting for something, such as a deploy or a build, you're told what time it should be done, and you hear back at that time whether it's done or late.

Anything shown to you lists what the team added or removed beyond what you asked for. A reply that leaves something open ends with a numbered **Waiting on you** list, repeated until each item is answered. If a peer's news arrives while you're reading, you get one short line about what's still open instead of the whole list. Your answers reach other roles word for word. When a check needs your hands, you get exact steps.

## Going live

Approving a feature doesn't ship it. When you ask for a deploy or a store build, the team follows your project's release checklist, and writes one during the first release if there isn't any. It covers what has to change along with the code, such as store screenshots and descriptions, help pages, settings, or a server the app needs. You get the whole list, with your own steps marked, before anything reaches people. Once you've asked for the release, the team stops only for one of your steps or a problem it finds.

## The friction log

Any role that's slowed down or sent the wrong way logs it in `friction-log.md`, and every report ends with `Friction: none` or what was logged. Each entry has how often it happened, the first and last day, and a best guess at its impact:

- **High:** it reached you, or it did harm or nearly did. Fixed first, and never ages out.
- **Medium:** work was redone, or half an hour or more was lost. Stays until it's fixed.
- **Low:** a few minutes. The third time makes it medium. If it doesn't come back in seven days the team worked, it leaves the log.

Between features the orchestrator changes the workflow to stop what costs the most, and brings you any change to files every agent loads, such as `CLAUDE.md`, first. Entries that are finished or aged out move to `friction-done.md`. If one happens again, it comes back with its count. Token use is measured with `/dev-team:audit` ([what it checks](/dev-team/costs/#the-audit)).

## The retro

`/dev-team:retro` looks back over a week of what you typed to the team. It looks for things you shouldn't have had to do, such as asking where something is, repeating yourself or correcting the same mistake. Then it reads what the team said just before, to find the cause.

You get a report of about ten lines: what got finished, how many messages it took next to the week before, whether last week's changes worked, and at most three new ones. The team makes the small ones itself and asks you about the rest. It reads the sessions stored on this machine, in your own Claude Code session, and shares them with nobody else.

Run it whenever you like, or turn on the weekly [check-in](/dev-team/checkins/).

Full rules: [handoffs](https://github.com/J-T-McC/dev-team/blob/main/workflow/handoffs.md), [communication](https://github.com/J-T-McC/dev-team/blob/main/workflow/communication.md), [friction](https://github.com/J-T-McC/dev-team/blob/main/workflow/friction.md).
