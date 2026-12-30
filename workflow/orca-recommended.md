# Recommended Orca setup (optional)

A preset for the Orca runtime (`workflow/orca.md`) that held up through weeks of daily use, so a new project's team runs well from the first day. A project opts in with `/dev-team:orca recommended [small | medium | large]`, or at setup, which offers it sized for the Owner's plan when it finds Orca. It writes the Runtime line and a **Team setup** section from `${CLAUDE_PLUGIN_ROOT}/seeds/orca-recommended.md` into the dev-team section. Every value stays the project's to change afterwards; `/dev-team:sync` reports Team setup rules added to the plugin later, and when the recommended model moves. This file says why each value is there. Where the plugin already does something, it points there instead of repeating it.

## Models and effort

- **Team model: claude-opus-5-6, for every role.** The strongest model on Anthropic's published coding benchmarks, above claude-fable-5-2 at half the token price. The setup was tuned on claude-opus-5-5, on a Claude Max plan where Opus had no weekly cap of its own, so the whole team could run all week on it. It needs Claude Code 2.1.354 or newer and 30-day data retention, and an Enterprise admin has to turn it on. Setup checks that the account can use it; without it, use claude-opus-5-5.
- **Fallback model: none.** A fallback only helps if it has capacity left when the team model runs out, and the session and weekly limits are shared by every model. A project whose team model has a weekly cap of its own sets one without as fallback (team model claude-fable-5-2, fallback claude-opus-5-6); everyone else leaves it at none. Check your own plan's limits.
- **Effort: xhigh, and medium for a developer's task whose file settles the solution** (Team setup § Effort; `workflow/overview.md` § Model and effort per task). Coding on Opus 5.6 barely responds to effort: FrontierCode 2.0 stays between 55.7% and 57.6% from low to max, a spread its report says may not be meaningful, and CursorBench between 58.6% and 61.0% up to xhigh. FrontierCode has the model choose a solution from a short description of a change to an existing codebase. It has no product decisions, plans, or large features in it, so work nobody has planned stays at xhigh, and so does every task with no task file: the coordinator would otherwise have to judge it, and it does not know the code. Document work does respond to effort: the AA Intelligence Index, and the GDPval-AA and AA-Briefcase knowledge-work tests, all rise at the top levels. The product-manager, designer, principal-engineer and reviewer write the documents everyone builds from, and make the last check. Start the coordinator with `claude --effort high`: it checks gates, but most of its cost is re-read context. Figures: Anthropic's launch post (https://www.anthropic.com/claude-opus-5-6-and-sonnet-5-6) and system card, not measured on this team.
- **Sonnet only for a task whose file leaves nothing to decide** (Team setup § Models). Sonnet 5.6 costs half as much per token as Opus 5.6. On FrontierCode 2.0 at medium it costs $0.59 a try against $1.35, and scores 46.6% against 56.0%: the plan has to make up that difference, so the Principal Engineer, who wrote it, decides. Raising Sonnet's effort does not close the gap: at xhigh it costs $1.61 and scores 52.1%, dearer and worse than Opus at medium, so a Sonnet task that gets stuck moves to Opus. A project that doesn't want Sonnet at all sets `senior-developer: opus` on its Role models line. Nobody has measured whether Sonnet's extra review rounds cancel the saving. To cut usage anywhere else, keep fewer peers awake, read less, and run only the tests that matter.
- **Pinned on every launch.** `peer dispatch` already does this (`workflow/orca.md` § Launch settings): a side session's `/model` or `/effort` never reaches a peer.
- **Peer size limit 400k, worktree cards off, Owner board on, 2 slots.** 400k and 2 slots (`DEV_TEAM_SLOTS`) are the plugin defaults. The Owner board is the fuller view, so the cards stay off; `/dev-team:orca` offers `/dev-team:board`.

## Team shape

- **One home per role, each in its own worktree named after it** (Team setup § Homes), in three sizes by plan, since every home is another session drawing on the same usage limits:

  | Size | Plan | Homes |
  |---|---|---|
  | small | Pro | one of each: product, designer, architect, reviewer, developer |
  | medium | Max 5x | small plus a second developer |
  | large | Max 20x | two reviewers, four developers |

  `bin/setup-detect` suggests the size from the plan it reads (`suggest.runtime`); an unknown plan, an API key, or a Team or Enterprise plan is asked, with small suggested. On Pro, setup recommends running in the conversation instead, with small second: each Orca task starts a fresh session, and Pro's limits run out fast. A second reviewer means one review never waits behind another. Setup asks whether to make every home now (`peer team --create`: worktrees only, so the team is in Orca's sidebar from the start) or as work needs them, the default, which makes no worktree for a role the project never uses. A home's own worktree means no peer works in another's half-finished checkout; `peer dispatch` reuses a home's worktree when no `--worktree` is given. This replaces the plugin default of one worktree per feature and a child worktree per stream (`workflow/orca.md` § Topology, § Parallel streams).
- **A new home needs the Owner's yes.** Each home is another session on the machine and another share of usage. Without the preset, the coordinator adds developer homes itself (`workflow/orca.md` § Coordinator loop).
- **A fresh session per task, `--keep` only for a follow-up on the same PR,** and the coordinator waking and sleeping homes without asking: plugin defaults (`workflow/orca.md` § Peer lifetime, § Machine resources).

## Roles and git

- **Document roles never branch** (Team setup § Git). Their output is specs in the workspace; they need the code only to read, at the default branch's latest commit. `peer dispatch` moves a document role's own worktree there before each task, so its new session also loads the current `CLAUDE.md`; a worktree with uncommitted changes, or commits on no remote branch, stays put and the dispatch says so. The workspace is reached from any worktree by its absolute path in the main checkout, committed or not, so every role reads and writes one live copy: a committed workspace's copy inside each worktree is only that branch's snapshot, and specs written there would split across worktrees (`workflow/workspace.md` § Guest mode).
- **Each developer starts each task on a new branch from the default branch, and owns its branches.** Two peers on one branch overwrite each other's pushes, and a branch per task keeps each PR to one change. Streams no longer merge into a shared feature branch (`workflow/orca.md` § Parallel streams): each task is its own PR.
- **A reviewer runs the change, on a commit and not on the branch** (Team setup § Reviews). Checking out a developer's branch can leave changes on it or move it under the developer; checking out the reviewed commit, detached, in the reviewer's own worktree does neither. A review spec never says "read only": that gets shortened to "never check it out", and the reviewer then passes screen changes only the developer has opened. That checkout brings the commit's own, possibly older, `CLAUDE.md`: the default branch's rules still govern the review (`git show origin/HEAD:CLAUDE.md`), and `peer dispatch` moves a reviewer's worktree back to the default branch before its next task, as for document roles. That a reviewer never reviews a change it implemented is a plugin rule (`workflow/orca.md` § Peer lifetime).
- **Peers never merge a PR.** The merge puts a change on the branch everyone builds on, so it stays with the Owner.
- **The workspace is its own repository and is pushed** (Team setup § Workspace), so the specs reach every machine the team uses. `not committed` on the Workspace line makes it its own repository (`workflow/workspace.md` § The Workspace line, § Guest mode). The plugin's Stop hook commits it after each turn that changed it, and pushes it once it has an upstream. A project that keeps its workspace committed with the code keeps that choice: the coordinator commits the live copy on the default branch and pushes it (the Workspace rule `commands/orca.md` writes).

## PR flow

- **A draft while building, every finished commit pushed, the body kept current** (Team setup § PRs). The Owner and the reviewer see real progress at any time, and nothing is lost with a session.
- **Ready only after our reviewer approves, at least a minute after the last push.** Ready asks people to review. The wait makes sure the PR they open is the commit our reviewer approved, with its checks already running.
- **Ready PRs batch their pushes.** Each push to a ready PR restarts its checks and moves the code under anyone reviewing it.
- **Each developer keeps its own PRs green and free of conflicts,** checking them between tasks. While its owner is not working, `peer watch` also tells the coordinator about a failing check or a conflict (`workflow/orca.md` § PRs).
- **One PR per ticket to start.** Splits and stacks are the team's call, each with a one-line reason in the plan. Stack mechanics: `<ws>/standards/coding.md` § Stacked PRs.

## Tests

- **Mid-work, only the tests for what changed, by explicit file list, checking the list is not empty** (Team setup § Tests). Many test runners treat an empty list as "run everything".
- **Related suites once, at the end; the full suite only when the coordinator's spec says so.** Several peers running full suites at once stall the machine. `/dev-team:orca` changes the seed testing standard's full suite for every task to match. The plugin has no guard that blocks a full run; the rule and the spec hold it.
- **Heavy jobs share 2 slots** (`workflow/orca.md` § Machine resources).
- **A local pass means zero failures.** A run with one known failure is not a pass, or the next real failure hides behind it.
- **A CI job that times out is run locally, not re-run.** A re-run waits out the whole timeout again; a local run shows where it hangs.

## Safety rails

The Owner fills each `⟨…⟩` in Team setup § Outside services. The plugin already blocks or caps third-party calls and has tasks report their counts (`workflow/handoffs.md` § Outside services), and has every role close what it starts (§ Assume mistakes). The preset adds:

- **Automated tests never call paid services,** whatever the cap: they run often and unattended.
- **New services and installs need the Owner's yes,** except reinstalling what the lockfiles already pin, or, before a lockfile exists, installing what `<ws>/stack/stack.md` names: the stack was approved already. Each one is a cost, an account, or new code from outside that the Owner should choose.
- **Production is queried only when an action depends on the result.** Every other read adds load to production and may touch real people's data.

## Owner attention, friction, writing

These are plugin rules already, so the preset adds nothing:

- Messages that stand alone, a numbered **Waiting on you** list, and sorting a real decision from a tooling gap from agent work: `workflow/communication.md` § Talking to the Owner. Gates the Owner parks go on hold, and nobody asks again: `workflow/board.md` § Questions. The coordinator hands hands-on work to peers: `workflow/orca.md` § Topology.
- The friction log, its counts, the `Friction:` line, fixing as maintenance, and changes to checked-in agent files going to the Owner first: `workflow/friction.md`.
- Plain, short English, and claims that cite the file and line: `workflow/communication.md` § Plain language, `workflow/handoffs.md` § Evidence.
