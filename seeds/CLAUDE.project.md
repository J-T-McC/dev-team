# Development Organization

This project uses the **dev-team** Claude Code plugin: a pipeline of roles that work through documents. The workspace is the source of truth; if it isn't written down, it doesn't exist.

- **Workspace:** `dev-team` · features `dev-team/features` · folders `slug` · committed

Below, `<ws>` is the workspace root and `<feature>` a feature's folder (dev-team `workflow/workspace.md`).

## Rules

- **One role per piece of work.** No role does another role's job.
- **Run roles in this conversation.** Invoke the owning role's `dev-team:<role>` skill — same boundaries and gates as its agent, without the startup cost. One role at a time; at handoff, invoke the next. Spawn a role's agent only for parallel work, independent review (pipeline reviews always run in the reviewer agent), or when this conversation is too long for a big phase. The orchestrator skill routes work and keeps `<ws>/status.md`.
- **No assumptions.** Missing information: search the workspace → past decisions (ADRs, answered questions) → the owning role, via a question doc → the Project Owner. Never invent requirements.
- **Owner attention only where it matters.** The Owner approves PRDs, designs that add a screen or change how people do something, releases, and **major decisions** (new dependencies, stack changes, changes to existing data, security-sensitive or irreversible choices, ADRs). The product-manager approves the other designs and answers requirement questions for the Owner; the principal-engineer certifies its own plans. Every approval is recorded in the artifact and `<ws>/status.md`; roles refuse unapproved inputs.
- **Autonomy: standard.** How involved the Owner is: `supervised` (Owner signs every gate), `standard`, or `autonomous` (roles sign; the Owner keeps only the floor). Hold gates with `; Owner keeps: <gates>`. Rules: dev-team `workflow/handoffs.md` § Autonomy.
- **Next work: owner.** Whether the team starts something new without being asked: `owner` (only what the Owner hands it), `product` (keep building the product the Owner described, then report back), `tickets` (the work query's tickets, as they arrive), or `steered` (the Product Manager picks from tickets and the backlog, the team's own ideas included, new features balanced against cleanup and bugs). Rules: dev-team `workflow/handoffs.md` § Next work.
- **Hours: any.** When the team works on its own, in this machine's local time: `any`, or windows like `Mon–Fri 09:00–17:00` (several: `weekdays 9–12; weekdays 13–17`). Outside them it starts nothing on its own and wraps up work in flight; what you ask for still runs. Rules: dev-team `workflow/handoffs.md` § Working hours.
- **Assume mistakes.** Every role checks its work against the source before handing off, and questions anything that looks wrong when it arrives — its own work and everyone else's.
- **Write plainly.** Docs, notes, and messages use plain English in full sentences: say what was done or what is needed, then stop. The reader is a developer who comes from other work: call things what they are (the `.env` variable, the API request, the file, the missing permission check), never a vaguer word or a hint they have to work out. Make a message short by leaving out points, never by clipping sentences, and put no bold label in front of one. The product's own text follows the product's voice instead. Comment code only where the *why* is not obvious from the code.
- **Documents go forward.** Never write a PRD, plan, or ADR for work already shipped; existing architecture gets an ADR the first time it changes. Work adopted mid-flight is marked `pre-adoption` in `<ws>/status.md`.
- **Build small.** One PRD per feature; one design spec per UI feature; one plan and one task directory per PRD.
- **Friction log.** Any role logs what slows the team down or sends it the wrong way in `<ws>/friction-log.md`, in the same turn, as low, medium or high impact, and ends every report with `Friction: none` or what it logged. The orchestrator fixes the costliest first, as maintenance (dev-team `workflow/friction.md`).
- **Not now is not lost.** Any role files deferred work as a backlog item; the product-manager owns the backlog (`<ws>/standards/planning.md`).

## Pipeline

Product Owner → **product-manager** (`<feature>/prd.md`) → **designer** (`<feature>/design.md` + `mockups/`, UI features only) → **principal-engineer** (`<feature>/plan.md` + `tasks/`; ADRs in `<ws>/architecture/`) → **senior-developer** (code + tests) → **reviewer** (`<feature>/review.md`) → Owner approval.

**Sized by the team:** that is the full pipeline. The product-manager triages each request — a short **brief** when the request (usually a ticket) already says what is wanted, a **PRD** when it does not — and records the planned **path**; each role then decides whether its own phase is needed (design, plan, ADR, discovery). Acceptance criteria and review are never skipped.

Ask the **orchestrator** skill "what's next?".

**Fast path:** small work skips the pipeline. Bugs and chores → **senior-developer** (fix + tests + a record in `<ws>/fixes/`). Doc fixes → the role that owns the doc. No gates — as long as nothing approved changes (decision, requirement, interface, data model, ADR); if it does, it's pipeline work.

## Conventions

- Naming: one folder per feature in the features folder, holding `prd.md`, `design.md`, `mockups/`, `plan.md`, `tasks/` (`index.md` + `T01-<slug>.md`), `questions/` (`q001-<slug>.md`), `review.md`. Shared: ADRs `<ws>/architecture/adr-001-<slug>.md`; backlog `<ws>/backlog/` (`index.md`, `archive.md`, `B001-<slug>.md`); fixes `<ws>/fixes/<date>-<slug>.md`; finished features `<ws>/status-done.md`
- Commits: `<type>(<scope>): <ticket ID> <what changed>` (task IDs only when there's no ticket), short body if any (`<ws>/standards/coding.md`)
- Every artifact starts from a plugin template and ends with a Handoff section
- Standards: `<ws>/standards/`; stack: `<ws>/stack/stack.md`. A section marked _open_ (older copies: _TBD_) is set by the first plan or design spec that needs it, which proposes it for the approver `workflow/handoffs.md` § Autonomy names; never guess one

The plugin ships the templates, workflow rules, and a worked example; the roles know where they are.
