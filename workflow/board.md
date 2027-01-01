# Owner Board (optional)

The Project Owner's page: the questions waiting for them, each answered with a click, what there is to try, then who is on what, what happened today, and the work in flight. Once several roles run at once, the coordinator's conversation moves too fast to follow, and the workspace documents are written for agents. The page is there to lower how much the Owner has to read, remember and look up while many agents work at once: one decision at a time, with what it takes to make it. It doesn't lower the level: the Owner is a developer, and technical things keep their names. `<ws>/status.md` stays the source of truth: the page reads it, and no role reads the page for state.

Works under either runtime ("the coordinator" below is the orchestrator under both), and needs Python 3.9+. The page runs on the machine the team runs on and opens only there. For one that opens on a phone or can be shared, and only shows, see `workflow/board-claude-ai.md`. Set up with `/dev-team:board`; it is on when the project's dev-team section has an `**Owner board:** on` line. Under Orca, the trial plugin in `orca-plugin/` shows the boards of every project in Orca's sidebar; what the Owner clicks there reaches the coordinator the same way as from the page. This file is the canonical home of the rules below; `${CLAUDE_PLUGIN_ROOT}/bin/board`, alone, prints its commands and the fields of a question and a test.

## What keeps itself up to date

The coordinator writes three things: questions (§ Questions), tests (§ Testing) and times (§ Times). The rest the page works out:

| On the page | Comes from |
|---|---|
| The team, and what each one is doing | the Orca homes and what Orca says of each; without Orca, the roles whose work is moving |
| Work in flight, and how far each piece is | `<ws>/status.md`'s rows, and the task counts in each `tasks/index.md` |
| Each PR a row names (`#20`, `mobile#7`): draft, checks running, passed or failed, conflict, merged | GitHub, through `gh`, at most once a minute |
| Who is on a row, and since when | the task title of each home (`peer retitle` when it has moved on), and Orca |
| When a row last changed | the board notes it as the row changes |
| Today | the Owner's answers, the team's reports, and what merged |
| What the team may do without asking | the Autonomy, Next work and Hours lines |

**A row says what happens next, and nothing that changes by itself.** "Checks are running" and "Remy is looking at it" are wrong within minutes, and the page shows both already. Write the next step and who takes it, naming each PR.

**A row changes in the same step as what changed it:** a report handled, a merge, an answer. Keep one row for a ticket. When something newer than a row makes it wrong, the page says so under the row, and the Stop hook sends the turn back, once for each event:

- the person the row names as next (or, with nobody named, the role) finished a task on it, and no question about it has been put to the Owner since
- a PR it names merged or closed, and the row doesn't say so
- nobody is working on it, and a PR's checks failed, or finished while the row talks about checks
- it says someone is doing something, and they are resting
- the time it waits for has passed

The hook goes by names, PR numbers and times, so a row can still be right: then leave it and end the turn.

A wrong or stale row is a wrong `<ws>/status.md` row: fix it there. A row sits under **Waiting for you** while it has an open question or its Phase or Blockers name the Owner, under **On hold** when they say `held by the Owner: <what for>`, and under **Blocked** when Blockers name anything else. Work that can't go on before a certain time has `waits until <YYYY-MM-DD HH:MM>: <what for>` in Blockers, and Next starts with who carries on: it sits under **Waiting until a set time**, and at that time the coordinator gets one message, within working hours. The board sends it, not the Owner, so it is no go for anything. Its step (Planning, Building, In review, Fixing) comes from the Phase; Review with a Next that starts with `fix` is Fixing.

## Questions

- **Everything that waits on the Owner goes on the board** the moment it is routed to them: a ✋ gate, a question, a go. Something to try goes under Testing (§ Testing). Write a question with `board ask`; the reply in the conversation then ends with one line saying how many wait there, in place of the **Waiting on you** list (`workflow/communication.md` § Talking to the Owner). It doesn't tell a question's story again: the same thing in two places is twice the reading.
- **Short, for a developer who has never heard of it,** in full sentences, with real names and nothing they have to guess at (`workflow/communication.md` § Talking to the Owner, § Plain language). They read it once, then choose or open what is attached. `question` is one sentence that names what it is about: the `.env` variable, the API request, the screen. `situation` comes first on the page: what someone does or sees, and what happens then ("Someone deletes an invoice by mistake, and can't get it back"), or what the variable, file or request does. `why` is two short lines at most: why it needs the Owner, then what the team recommends and the reason. The best option comes first, each with its cost or effect in a few words, the time a team of agents needs included. `board ask` refuses what is too long: drop a whole point, or link the document that has it, and keep the sentences whole.
- **Attach what they would have to look for.** `open` links the documents, mockups and pages the answer depends on, up to five, each with a short name. A file opens in the browser, Markdown laid out to read; a mockup can load only what is in its own folder or below. The page links the ticket in `work` and the PRs the question names (or else the open ones of its row) by itself, so leave those out of `open`. A choice between designs has a picture of each (`pictures`). What could change the answer goes in `why`, never only in `details`, which is hidden until they ask for more: most questions need none. One the Owner answers by looking has `"recommend": false`, and "Not right" as the last option, which asks them what they saw.
- **`holds` names who can't go on** without the answer: those questions come first.
- **An answer is the Owner's word**, the same as if they had typed it: a go for what the question asked, and nothing beyond it (`workflow/handoffs.md` § Autonomy). Act on it, then `board done <id>`. When it asks something back, answer that and put the question on again, reworded so that it needs no explanation. If they answer in the conversation instead, `board done <id> --answer "<their words>"`; if nobody needs the answer any more, `board done <id> --drop`.
- **They can ask about a question without answering it,** with **Ask the team about this** on the page. It reaches you as `About “<question>”`, and the question stays open: it is no answer, and no go for anything. Reply with `board ask <id> say "<words>"`, in 400 characters at most; it shows with the question, so the conversation needs no second copy. When someone on the team knows and you don't, ask them first. If the question itself was unclear or wrong, also ask it again with the same `question`: what was said stays with it.
- **Not now is the Owner's hold.** Write `held by the Owner: <what for>` in the row's Blockers and don't ask again until they bring it up.
- **A question that changed** is asked again with the same `question`: it replaces the old one.

## Testing

Anything the Owner tries with their own hands goes under Testing with `board test`, never as steps in the conversation: those scroll away while they are using them. The reply says in one line that it is there and how long it takes. `workflow/owner-testing.md` says when to offer a test, who sets it up and what happens with the result. The page shows one round at a time, keeps every tick and answer, and can be left and picked up again.

- **Write each round for someone holding a phone.** The title says what they do. `steps` are single actions, each naming its device. `dont` says what would spoil the round, and what will happen by itself. `watch` holds what they should see, asked so that the first answer means it works; ask nothing an agent can check.
- **Put everything they need on the page:** the devices, accounts and quiet they need in `needs`, every link in `open`. A link shows in the first step of a round that has its name, so write the name in the step that uses it. The page checks whether something answers at a link on this machine or its network, and says "not up yet" until it does. It can't tell whether the right page loads: try each link yourself.
- **Someone plays a part** (places a call, edits from another account) → the step that sets it off is a button, named after what happens: `{"press": "Ring the Mac", "team": "Hugo places the call", "seconds": 20}`. Never have the Owner set something off by opening or clicking a page: what counts as that is a guess. Something to start before the first round goes in `setup`. Whoever plays the part runs `board test <id> wait` in the background before the Owner starts, again after each step it reports. A press reaches them directly, and can come again. They answer it with `board test <id> say` as they do it, or say there why they can't. With no word within `seconds`, the page says so, and they and the coordinator are told.
- **Runs change.** Put the same `title` again to drop, add or reword rounds: rounds that keep their title keep their result. Something is wrong → `board test <id> pause "<why, and for how long>"`. A link that exists only once the app is up → `board test <id> open "<name> = <link>"`.
- **While a test runs, keep other news until it ends.** Answer what they ask there with `board test <id> say`.
- **Scoring is automatic.** Each thing they watched is a point: theirs when it is wrong, the team's when it holds. A wrong answer becomes a bug with a name (yours, after the `|` in `watch`, or one the board gives it) and stays **Still loose** until they beat it. Never ask them to score, name or rate anything.
- **A fixed bug goes back as a rematch,** `board test` with `{"rematch": "<id>"}`, once the Reviewer has checked the fix. One that is meant to work that way, or has its own ticket, leaves the shelf with `board done <id> --drop`; tell the Owner which.

## How a click reaches the coordinator

Every click is saved first, then passed on: to a chat in Orca as the Owner's message, to a terminal in Orca as a message that wakes it. Where neither works, `board wait` in the background ends at the next click (`board ask` says when it is needed), and so does a running `peer watch`. A click that comes as a chat message is shown nowhere else until it arrives, so act on it then, and never tell the Owner that you already had their answer. The guard hooks (`workflow/orca.md` § Guard hooks) list on every prompt what the Owner sent and what is still open, and send the turn back once when it would end with something they sent not handled, or when the reply asks them for a decision or a go that nothing on the board is about. The hook compares PR numbers and words, so it can be wrong: then leave the board as it is and end the turn. It doesn't look for questions about what they just saw or heard ("was it too loud?").

A test's result comes the same way, once, when the Owner ends it (§ Testing). The page also sends whole messages: new work, "do this next", "hold this", a changed setting. Each is the Owner speaking; handle it like any request, then `board done <id>`.

## Times

When the Owner is told a time (`workflow/communication.md` § Talking to the Owner), run `board due <HH:MM> "<what>"` in the background as the wait, with the Bash tool's longest `timeout`: the page shows it under Today, and the command ends at that time (or says to go on waiting, when it is hours away). Then say it is done, `board done <id>`, or that it is late, `board due <new time> <id>`, again in the background.

## Rules

- **Only the coordinator uses it.** Roles and peers report through their normal channels, and `board` refuses a peer's terminal. The exception is a peer that plays a part in a test: `board test <id> wait`, `say`, `pause` and `open`.
- **It stays on this machine.** The page answers only to a browser here that opened it with its key, which is in its link: never put the link in a document, a commit or a message to someone else. The same goes for the address an attached file opens at. Nothing secret goes in a question.
- **It comes back by itself.** A page that stopped is started again by the next session or the coordinator's next prompt, which says so. `.git/dev-team/board-page.log` has when and why it ended. `board down` keeps it down until the next session.
- **Turning it off:** remove the line, then `board down`.
