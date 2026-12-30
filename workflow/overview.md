# Workflow Overview

```
Product Owner
   ↓  feature request
Product Manager        — writes PRD                     → <feature>/prd.md
   ↓  ✋ Owner approves PRD
Designer (UI only)     — writes Design Spec + mockups   → <feature>/design.md, mockups/
   ↓  ✅ PM approves design against the PRD — ✋ Owner for a new screen or a changed flow
                                              (features without UI skip this phase)
Principal Engineer     — writes Technical Plan + ADRs
                         + task breakdown               → <feature>/plan.md, tasks/; <ws>/architecture/
   ↓  ✅ PE self-certifies — ✋ Owner only for major decisions
Senior Developer       — implements tasks + tests       → source code
   ↓  all tasks complete with notes
Reviewer               — reviews against criteria       → <feature>/review.md
   ↓  ✋ Owner approves release
Done
```


Each feature's documents live together in its own folder, `<feature>`; shared material — status, ADRs, backlog, fixes, standards, stack — sits in the workspace root, `<ws>`. Layout, naming, and where both live: `${CLAUDE_PLUGIN_ROOT}/workflow/workspace.md`.

## Paths — sized by the team

The diagram is the **full pipeline**, the longest path. Much work needs less, and the team decides how much — per piece of work, not by a fixed rule:

| Path | Typical work | Phases |
|---|---|---|
| Full | new product surface, several stakeholders, unclear scope | PRD → design (UI) → plan + ADRs → tasks → build → review |
| Brief | most ticket work | brief → [discovery] → [design] → [plan] → tasks → build → review |
| Fast | bugs and chores | fix + record (§ Fast path) |

- **Feasibility comes first.** Before sizing, the PM decides whether agents can do the work at all, against the project's **Agent limits** (`<ws>/standards/planning.md`): **agent** — triage as below; **split** — agents do their part, and the human steps go in the brief or PRD as **Owner tasks** the path waits on; **human** — no feature folder, one row in `<ws>/triage.md` (ticket, decision, reason) so it is never triaged again, and the Owner is told.
- **The PM triages** incoming work: a **brief** (`<feature>/brief.md`) when the request — usually a ticket — already says what is wanted, a **PRD** when it does not. Either one holds testable acceptance criteria (never optional: review needs something to check) and the **planned path**.
- **Each role decides its own phase** when the work reaches it, and records the decision on the path: the Designer runs only when the brief or PRD has UX Direction; the PE chooses a plan, tasks straight from the brief, or a single task, and writes an ADR only for a significant decision.
- **Discovery** is an optional, time-boxed investigation any role calls when unknowns block a decision — product (PM), technical (PE), UX (Designer). Findings go in `<feature>/discovery.md` and update the path.
- **Paths grow, never silently shrink.** A brief that turns out feature-sized becomes a PRD and the missing phases join the path. Removing a phase already on the path takes its owning role's stated reason.
- **Review is on every path but fast**, at the tier the PE sets: light (criteria and tests), standard, or deep.
- The Orchestrator records the path in the feature's status row and verifies gates only for phases on it (`workflow/handoffs.md`).

## Phases

1. **Requirements** — The Product Manager turns Product Owner intent into a brief or a PRD with testable acceptance criteria, explicit out-of-scope items, and the planned path.
2. **UX Design** *(UI features only)* — The Designer turns the approved PRD into a design with a committed concept and mockups of its key screens, plus a spec: user flows, the states that occur, components, interactions, accessibility.
3. **Technical Design** — The Principal Engineer turns the approved PRD (and design spec, if any) into a technical plan plus an ordered task breakdown (`<feature>/tasks/` — a status index and one file per task); significant decisions become ADRs.
4. **Implementation** — The Senior Developer implements tasks one at a time, with tests, recording completion notes in each task file and status in the index.
5. **Review** — The Reviewer verifies the implementation against acceptance criteria, the plan, the design spec (if any), and standards, then recommends a decision.
6. **Approval** — The Project Owner decides at the ✋ gates: PRD (or a brief that changes scope), a design with a new screen or a changed flow, release, and major decisions surfaced mid-pipeline.

## Owner attention (major decisions only)

The Owner is involved exactly four ways: approving PRDs and scope-changing briefs, approving designs with a new screen or a changed flow (`workflow/handoffs.md` § Autonomy), approving releases, and deciding **major decisions** wherever they surface:

- New dependency, or any stack change
- Data-model change affecting existing data; anything irreversible or destructive
- Security-sensitive surface (auth, permissions, secrets, PII)
- Scope or requirement change to an approved PRD
- Anything an agent proposes as an ADR

Everything else is delegated: the **PM approves the other design specs** against the PRD; the **PE self-certifies plans and task breakdowns** (bringing only the major decision — not the whole plan — to the Owner when one appears); the Reviewer catches drift. Delegated approvals are recorded like any other: `Approved by: <role>` in the artifact and `<ws>/status.md`. The Owner can always demand review of anything; a project's `CLAUDE.md` may tighten or loosen the majors list. A project's **autonomy level** (supervised / standard / autonomous) shifts who signs each gate — canonical in `workflow/handoffs.md` § Autonomy.

## Fast path (small work — the team goes flat)

Not everything needs the pipeline or the whole team. Small work is delegated **directly to one role**, documented, and done — no gates, no other roles:

- **Bugs and chores** (broken behavior, typos, config, dependency bumps) → **Senior Developer**: fix + tests + a fix record (`${CLAUDE_PLUGIN_ROOT}/templates/fix.md`) in `<ws>/fixes/<date>-<slug>.md`. Reviewer only when the Owner asks or the developer flags risk.
- **Small changes and doc corrections** → the role that **owns the affected artifact**, which updates the doc in place and notes the change.

The one rule that keeps this safe: fast-path work is **truth-preserving** — it restores intended behavior or makes documents match reality. It never changes an approved decision, requirement, public interface, data model, or ADR; truth-preserving edits need no re-approval, decision-changing edits do. If work turns out feature-shaped mid-flight, stop and hand it to the Product Manager to triage into a brief or PRD.

## Backlog (work that is not now)

Deferred work is filed, not remembered: `<ws>/backlog/index.md` (open items + promotion log), `archive.md` (done and dropped), plus one `B<NNN>-<slug>.md` file per item — feature ideas and scope cuts, tech debt, and known bugs not being fixed yet. **Any role files** an item; the **Product Manager owns the index** — priority, status, promotion. Promotion is the only exit: a `feature` item becomes a brief or PRD and enters a path; a `bug` or `debt` item is delegated to the Senior Developer's fast path. `<ws>/status.md` tracks work in flight; the backlog tracks work not started, and nothing sits in both. Structure and rules are canonical in `<ws>/standards/planning.md`.

## Where work runs

A role is a set of rules, not a separate agent. By default all work runs in the main conversation with the owning role's skill invoked — fast-path fixes and full pipeline phases alike, one role at a time in linear sequence; the role's boundaries, artifacts, records, and gates apply exactly as if its agent had done the work, without agent startup cost. Spawning a role's agent buys exactly three things, and the startup cost is paid only when one is needed: **concurrency** (independent work streams running at once), **independence** (pipeline reviews always run in the reviewer agent — fresh eyes, never the conversation that produced or orchestrated the code), and **context relief** (a conversation grown too long hands a big phase to a fresh agent context).

Projects that opt into the **Orca runtime** run every role as its own top-level peer session instead, a fresh one per task, never a subagent — rules in `${CLAUDE_PLUGIN_ROOT}/workflow/orca.md`.

### Models per role

The plugin pins **no model**: roles run on the Owner's choice — the session's model, the configured default subagent model for agents, or under the Orca runtime the project's Team model (`workflow/orca.md` § Launch settings). Each role has a default effort, set in its agent's frontmatter (`${CLAUDE_PLUGIN_ROOT}/agents/<role>.md`):

| Role | Effort |
|---|---|
| product-manager, designer, principal-engineer, senior-developer, reviewer | xhigh |
| orchestrator — the Owner's own session, and the coordinator under Orca | xhigh: start the session with `claude --effort xhigh` (`/effort` would change the default for every new session too) |

A developer's level is for work no task file has settled; a task file can lower it for its own task (§ Model and effort per task).

A project overrides any role with one line in its `CLAUDE.md`:

```
- **Role models:** designer: opus/high; reviewer: high
```

`<role>: <model>[/<effort>]` or `<role>: <effort>`; roles not listed keep the default model and effort. A model is an alias (`opus`, `sonnet`, `haiku`), which tracks the latest release, or an exact id (`claude-opus-5-6`) under the Orca runtime; the subagent tool takes aliases only. Whoever starts a role's agent applies it: the orchestrator passes the model when spawning, and under the Orca runtime `peer dispatch` passes `--model` and `--effort` at every launch. A role run **inline** uses the conversation's model; when the project pins a different model for a role, a full phase of that role is a reason to run it as its agent — quick questions stay inline.

### Model and effort per task

How much is left to decide sets what a developer's task needs. The Principal Engineer judges that for each task and writes it, with the reason, in the task file's `Model:` and `Effort:` lines (`${CLAUDE_PLUGIN_ROOT}/templates/task.md`):

| The developer's task | Model | Effort |
|---|---|---|
| **Nothing left to decide:** the task file and the plan give the files, the interfaces, the approach and the tests, and the code already does something like it | `sonnet` | `medium` |
| **The solution is settled,** but fitting it into the code still takes judgment | `opus` | `medium` |
| **Part of the solution is open,** or the work is risk-gated | `opus` | `xhigh` |
| **No task file:** a bug, a chore, a ticket, a brief, an investigation, review findings | `opus` | `xhigh` |

Between two rows, take the stronger one.

`opus` and `sonnet` are what a project gets when it sets nothing. It can name its own two on the Role models line, strongest first (`senior-developer: fable, opus`), and the task file then says one of those. One model there (`senior-developer: opus`) is used for every task. With no entry for the developer, a Team model that is not Opus takes the place of `opus`; without Orca, so does the session's own model. Below, "the stronger model" and "the smaller one" are the project's two.

- **Starting the task:** whoever starts it passes the two lines on and never picks something weaker; only the Owner can. No `Model:` line, or one naming a model that is not one of the two, gets the stronger model; no `Effort:` line gets `xhigh`. Under Orca, `peer dispatch` reads them from the task file (`workflow/orca.md` § Launch settings); an agent is spawned with them; work done inline ignores them, since it runs on the conversation's own model and effort.
- **Moving up:** a developer on the smaller model who meets a failure they can't explain stops with a hand-over note and the evidence, and a new session takes the task on the stronger one at `xhigh`. So do the fixes when the reviewer requests changes to a task built on the smaller one. More effort is not the answer there: Sonnet 5.6 at `xhigh` costs more than Opus 5.6 at `medium` and does worse (`workflow/orca-recommended.md` § Models and effort).
- **Mid-task on the stronger model:** a failure nobody can explain → invoke `dev-team:investigate`, which raises effort for the rest of the turn, inline, as an agent, or as a peer.
- **The other roles** start every task at their own effort, except an errand with no judgment in it (a one-line document edit, a status update), which runs at `medium`.

The effort levels are for Claude Opus 5.6 and Sonnet 5.6. A project on other models can set its own in its `CLAUDE.md`.

## Rules

- Phases never advance without their gate: ✋ gates need explicit Project Owner approval, ✅ gates the named delegate's — both recorded in the artifact and in `<ws>/status.md`. Gate validity rules live in `workflow/handoffs.md`.
- The Orchestrator role routes work between phases and maintains `<ws>/status.md`, but owns no phase artifact.
- Any phase may send a question upstream (`${CLAUDE_PLUGIN_ROOT}/workflow/communication.md`); affected work pauses until answered.
- Rework flows backward through the same gates, and is done in place: fix the document that was wrong first — the brief, then the design, then the plan — then the same PRs; never stack patch PRs on top. A review Blocker returns work to the Senior Developer; a plan or task defect returns to the Principal Engineer and re-triggers certification; a design-spec defect returns to the Designer and re-triggers its approval.
- Whether a feature has user-facing UI is the Product Manager's call, recorded **as the PRD's UX Direction section** — presence makes the Designer phase mandatory, absence routes directly to the Principal Engineer (enforcement in `workflow/handoffs.md`).
