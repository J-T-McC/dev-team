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

Every agent makes mistakes, and long sessions drift, so each role treats its own output and every input as possibly wrong. Before handing off, it checks its work against the assignment and says what it couldn't verify. It questions incoming work that looks off, though deciding stays with the owner. And it never fakes a step it can't do: missing access, or a step that needs a person, marks the work blocked on you with the exact ask.

## Evidence

A claim about existing code names the file and line it came from, and an unchecked claim is written as an assumption. Nothing goes into scope without proof that it happens, such as a reproduction or a log. Plans propose the smallest thing that does the job, with any extra as one optional line and its cost.

A task that doesn't need an outside service runs with outbound calls blocked, and one that does carries a request cap. Paid jobs run once or twice, on your go.

## Talking to you

Whoever reports to you answers you first, and a question you ask gets an answer, not an action. Real decisions (product, money, real accounts or people, production) come to you, and work agents can do is done, not asked about. Questions come in the chat, never a pop-up.

Agents can look up anything they once said, and you can't, so every message to you makes sense on its own. It says what a piece of work is in plain words, not just its ticket number, where it came from and where it stands, and it links what you'd want to look at. A question adds what a person sees today, what the choice changes, and what the team recommends. If you have a part in a longer plan, you get the whole plan first.

When you're waiting for something, such as a deploy or a build, you're told what time it should be done, and you hear back at that time whether it's done or late. You shouldn't have to ask where it is.

Anything shown to you lists what it adds or removes beyond what you asked, marked as the team's addition. A reply that leaves anything open ends with a numbered **Waiting on you** list, asked again until each item is answered; a peer's news while you're reading gets one short line saying what's still open, not the list again. Your answers reach other roles word for word. When a check needs your hands, you get exact steps.

## Going live

Approving a feature doesn't ship it. When you ask for a deploy or a store build, the team follows your project's release checklist, and writes one during the first release if there isn't any. It covers what has to change along with the code, such as store screenshots and descriptions, help pages, settings, or a server the app needs. You get the whole list, with your own steps marked, before anything reaches people. Asking for the release is your go: the team stops only for a step that's yours or a problem it finds.

## The friction log

Any role that's slowed down or sent the wrong way logs it in `friction-log.md`, and every report ends with `Friction: none` or what was logged. Each entry has how often it happened, the first and last day, and a best guess at its impact:

- **High:** it reached you, or it did harm or nearly did. Fixed first, and never ages out.
- **Medium:** work was redone, or half an hour or more was lost. Stays until it's fixed.
- **Low:** a few minutes. The third time makes it medium. If it doesn't come back in seven days the team worked, it leaves the log.

Between features the orchestrator changes the workflow to stop what costs the most, and brings you any change to files every agent loads, such as `CLAUDE.md`, first. Entries that are finished or aged out move to `friction-done.md`. If one happens again, it comes back with its count. Token burns are measured with `/dev-team:audit` ([what it checks](/dev-team/costs/#the-audit)).

## The retro

`/dev-team:retro` looks back over a week of what you typed to the team. It finds what you shouldn't have had to: asking where something is, saying a thing twice, correcting the same mistake. Then it looks at what the team had said just before, to find the cause.

You get a report of about ten lines: what got finished, how many messages it took next to the week before, whether last week's changes worked, and at most three new ones. The team makes the small ones itself and asks you about the rest. It reads the sessions stored on this machine, in your own Claude Code session, and shares them with nobody else.

Run it whenever you like, or turn on the weekly [check-in](/dev-team/checkins/).

Full rules: [handoffs](https://github.com/J-T-McC/dev-team/blob/main/workflow/handoffs.md), [communication](https://github.com/J-T-McC/dev-team/blob/main/workflow/communication.md), [friction](https://github.com/J-T-McC/dev-team/blob/main/workflow/friction.md).
