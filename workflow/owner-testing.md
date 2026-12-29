# Owner testing

How a change that people can see or use gets tried before release. First the Reviewer uses it like a person and sends back what is broken. Then the Owner tries it, for what only a person can judge. How to run this project for a person is in `<ws>/standards/owner-testing.md`; this file is the canonical home of everything else.

## When

| The change | What the Owner gets |
|---|---|
| A feature with something people see or use, once its review recommends approval | an offer to try it, with the release decision |
| A small fix | one line in the report: where to go, what to do, what should happen |
| Nothing anyone sees or uses (a refactor, internal work) | nothing |
| Anything else, any time the Owner asks to try it | a session (§ The session) |

It is an offer, not a gate: "skip" is a full answer, and is never asked about again for that change. Under *autonomous* the release doesn't wait: the offer goes in the Done report. An Owner who says to stop offering is taken at their word: the Orchestrator sets **Offer: off** in `<ws>/standards/owner-testing.md`, and a session then starts only when they ask. The Reviewer's own use of the change (§ Use it like a person) is never switched off.

## Use it like a person

The Reviewer does this on every change people can see or use, whatever the tier, on the reviewed commit in its own checkout. Do the job the change is for, start to finish, as someone who hasn't read the spec. Then do what people do and specs forget, whichever could apply: press it twice or too early, leave and come back later, lose the connection, use real content (none, one, many, very long), and arrive as another role, on another platform, or as two people at once. Try a fix with the reporter's own steps, device and data. Read every word as someone who doesn't know how it is built.

A break is a finding with the steps that show it. A screenshot or recording in the review is the Reviewer's own: the developer's shows what the developer checked. What could not be tried goes in the review as **Not tried**, with why, and becomes part of what the Owner is asked to look at.

## The setup

The first time a change needs it, the Reviewer works out how a person runs this project and saves it in `<ws>/standards/owner-testing.md`, so the next session starts in minutes. The answers come from `<ws>/stack/stack.md`, the repository's scripts, and the project's own skills: a script or skill that already starts a preview wins over a new one. Run it start to finish before saving it. Four questions:

1. **What does a person touch?**
2. **Where can it run for them,** without touching the copy they use? Never replace, quit or upgrade that one.
3. **What must be there when they arrive?** Signed in, on the right screen, with a record ready to act on.
4. **What costs money, reaches a real person, or touches real data?** Use a stand-in, or ask first (`workflow/handoffs.md` § Autonomy, the floor).

The usual shapes. Pick the cheapest that shows the change honestly, and add a second only for what the first can't show:

| What it is | How the Owner tries it |
|---|---|
| Website or web app | a local or preview address opened on the changed page, signed in to a test account |
| Phone app | a web build or simulator for flow; a test build on the Owner's phone for touch, purchases, notifications, sensors |
| Desktop app | a development run of the branch beside the installed app, with its own data folder and sample files |
| Command-line tool, library, API | the commands to paste, on sample input, with the output to expect |
| Background job, email, message | trigger it once on test data, and show what arrived |
| Anything needing a second person (a game, a call, a chat) | the agent plays the other side |

**Its own checkout.** The session outlives the task, so it runs from a worktree of its own (`owner-test`, detached at the reviewed commit), unless the project's preview already does that. No other task then moves the code under it.

## The session

With the Owner board on this machine, the session runs on its Testing page (`workflow/board.md` § Testing): the test waiting there is the offer and the invite, its rounds are what needs a person, and the result comes back when they finish. Write what they said into `owner-test.md` from that result, then go on from step 4.

1. **Offer.** What it is, in one line, and the release decision beside it. On a yes, the Reviewer starts the setup and checks the first screen loads.
2. **Invite.** One link, or the one thing to open. One line on what changed. Up to five things that need a person: how it feels, how it reads, whether it is what they had in mind, and anything **Not tried**. Nothing an agent can check.
3. **While they try it,** each thing they call out gets a one-line reply, and goes word for word into `<feature>/owner-test.md` (`${CLAUDE_PLUGIN_ROOT}/templates/owner-test.md`). A question gets its answer. Ask back only when you can't tell what they mean. Fix at once only what stops them going on; the rest waits, so the app doesn't change under them.
4. **When they say done,** answer with one numbered list in four groups, so they can move an item by its number:
   - **Fixing now:** breaks a criterion, or is small and inside the approved scope.
   - **Needs its own ticket or backlog item:** changes or adds scope.
   - **Already known:** with where it is tracked.
   - **Meant to work that way:** with why, in one line.
5. **Fixes come back to the same setup.** Once the Reviewer has checked them, move the setup to the new commit and say in one line what to look at again.
6. **It stays up until the Owner says they are finished.** Under Orca, its servers run in a terminal of their own (`workflow/orca.md`, "A server that is needed later"): one started from a chat ends with it. Then stop everything it started and remove its checkout.

Something the Owner found that the Reviewer could have found is a friction entry (`workflow/friction.md`) naming the check that would have caught it.

**Who does what.** The Orchestrator runs the session and writes `owner-test.md`; the Reviewer owns the setup, and starts, moves and stops it (under Orca, a `--keep` follow-up to the reviewer that wrote the review, or a fresh one). The Senior Developer fixes. New scope goes to the Product Manager.
