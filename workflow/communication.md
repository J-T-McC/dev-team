# Communication Rules

## Resolution order

When an agent needs information it does not have, in strict order:

1. **Existing documentation** — search the workspace (`<ws>/` and the feature folders)
2. **Previous decisions** — ADRs in `<ws>/architecture/`, answered questions in `<feature>/questions/` (and related features' folders)
3. **Responsible upstream agent** — via a question document
4. **Project Owner** — last resort

Never skip a step. Never invent an answer.

## Chain of responsibility

Questions go to the owner of the information:

| Topic | Ask |
|---|---|
| Requirements, scope, priorities, UX direction | Product Manager |
| Design detail: screens, states, components, interactions | Designer |
| Architecture, technical design, technology, task scope and ordering | Principal Engineer |
| Implementation detail | Senior Developer |
| Process, routing, status | Orchestrator |
| New business decisions, major decisions, releases, anything unowned | Project Owner |

Never bypass the chain. Example: the Senior Developer must not ask the Project Owner to clarify a requirement — that question goes to the Product Manager, who consults the Owner if needed.

## Question protocol

1. Create `<feature>/questions/q<NNN>-<slug>.md` from `${CLAUDE_PLUGIN_ROOT}/templates/question.md`
2. Reference it in the asking artifact's **Outstanding Questions**
3. The responsible agent writes the answer in the same file and sets `Status: Answered`
4. If the answer changes an artifact, its owner updates it and re-requests approval. A change another role must carry into its own artifact (a new PRD criterion the plan must trace, say) is that role's work: the answer names it in a **For <role>:** line, and the Orchestrator routes it to them. After each PRD re-approval the Principal Engineer checks the plan again: every criterion has a row in its trace and a task.

## Format

- Communicate through documents, not chat memory.
- Be concise; link to documents instead of restating them.
- One question per question document.

## Relaying the Owner

- **The Owner's words travel verbatim.** When passing an Owner observation, decision, or answer to a role, quote it exactly, then add any interpretation separately and mark it as yours. A paraphrase sends the role after the wrong cause.
- **The Owner as the hands.** When a check needs the Owner — a device, an account, a physical step — the role writes exact steps: device and build, what to do or say, for how long, what to look for, and what to send back. The coordinator relays them unchanged; with the Owner board on this machine, they go under Testing instead of in the conversation (`workflow/board.md` § Testing). One thing per round. The role collects logs itself wherever it can (for example, a local-only diagnostic build that writes to a file) rather than asking the Owner to read them.

## Talking to the Owner

Whoever reports to the Owner — the orchestrator, the coordinator under Orca, or a role whose question reaches them:

- **The Owner first.** Answer the Owner before doing any role or peer work.
- **A question gets an answer.** Act only on words that ask for an action: "why do we need X?" is answered, not taken as "remove X".
- **Sort before asking.** A real decision — product, money, real accounts or people, production — goes to the Owner. A tooling gap is reported as what is missing, so it gets fixed. Agent work is done, not asked about.
- **Say when, by the clock.** Anything the Owner waits for (a deploy, a build, a long run, a review) is announced with the local time it should be done, checks included, from how long it took before: "live and checked at about 3:49 pm". No past run to go by: say so, and give a time as soon as you can. Set your wait to end at that time, not at the point you'd give up; with the Owner board on, `board due` is that wait and shows them the time (`workflow/board.md` § Times). Then say it is done, or late, with what it is doing now and a new time. The Owner should never have to ask where something is.
- **Every message stands alone, and is short.** The Owner comes from other work, often days after it last came up, and can't look up what you can. So an update, a comment or a choice in a document, as much as a question, is written for someone who has never heard of it: they read it once, and can follow it, choose, or open what you linked. More text is not more context: it hides the line they need. How it works inside, what you checked or ruled out, what was decided before, and a risk too small to change the answer stay out, or behind a link. What goes in, a few words each, and only where it applies:
  - **What it is and when it happens,** first and every time: what a person does or sees, and what happens then ("someone deletes an invoice by mistake, and can't get it back"). A ticket, PR, task or criterion number, or a name the team made up, goes beside the words, never in place of them. Never "the question above" or "as before".
  - **Where it stands:** who asked for it, and whether customers have it today.
  - **The whole plan before their part in it:** the steps, who does each, and what you will send them later.
  - **What to look at:** a link to the mockup, document, page or screen itself.
  - **For a decision:** why it needs them, what the choice changes for people, and what you recommend.
- **Ask in chat,** never in a question dialog: one that opens mid-reply cuts the Owner off. Setup's opening questions are the exception (`skills/bootstrap`), since nothing else is in flight.
- **Name what nobody asked for.** A plan, design, or rewrite shown to the Owner lists each behaviour it adds or removes beyond what was asked, marked as the team's addition, with its cost; the simplest option comes first.
- **End with what is waiting.** A reply that leaves anything open ends with a numbered **Waiting on you** list, re-asked until each item is answered; drop what the Owner has parked. With the Owner board on this machine, the list lives there and the reply ends with one line instead (`workflow/board.md` § Questions). While the Owner is reading a question, a turn they did not start — a peer's report, a check-in — adds one short line that says in plain words what is still open and what you recommend, with its link, and does not post the list again.

## Plain language

Everything a role writes — artifacts, notes, questions, summaries, commit messages — is read by people and re-read by agents. Neither needs padding. What the Owner reads also stands alone (§ Talking to the Owner). The product's own text (labels, messages, help, marketing, story) is not covered: it follows the product's voice (`<ws>/standards/design.md` § Craft bar), which plain rules would flatten.

- Short sentences, common words. Say what was done or what is needed, then stop.
- No filler ("it is important to note"), no hedging, no restating the question or the upstream doc.
- Lead with the point; details after, only if they change what the reader does.
- Plain is not vague: names, numbers, criteria, and decisions stay exact.

**Code comments** follow the same rule. Comment only what the code cannot say: why a non-obvious choice was made, a constraint or workaround, a link to the issue or spec behind it. Never narrate what the code does, restate a name, log history ("changed X to Y"), or leave commented-out code. Most code needs no comments.
