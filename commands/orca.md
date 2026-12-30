---
description: Set up or tune the Orca runtime: the Runtime line, the subagent deny, and optionally the recommended team setup. Shows every change; writes on approval.
argument-hint: "[recommended [small | medium | large] | a change, e.g. 'worktree cards on']"
---

Set up or change how this project runs under Orca. Rules: `${CLAUDE_PLUGIN_ROOT}/workflow/orca.md`. The recommended setup, and why each value: `${CLAUDE_PLUGIN_ROOT}/workflow/orca-recommended.md`. The dev-team section is in `CLAUDE.md`, or `CLAUDE.local.md` in guest mode. Show every change as a diff; write only what the Owner approves.

Request: $ARGUMENTS

1. **Preconditions.** `orca status --json` works, and its `appVersion` is 1.4.280 or newer; otherwise stop and say Orca is not reachable, or needs updating. `<ws>` is the workspace root: `source "${CLAUDE_PLUGIN_ROOT}/bin/_workspace.sh" . && echo $WS`.

2. **Which setup.** No Runtime line yet → offer two choices: the **recommended setup** (one choice that sets everything below) or **just the runtime** (ask Team model and Fallback model, `workflow/orca.md` § Launch settings). `recommended` as the request → step 4, whether or not a Runtime line exists. **Size:** the one the request names; otherwise suggest the one `"${CLAUDE_PLUGIN_ROOT}/bin/setup-detect"` gives in `suggest.runtime` (`orca-small`, `-medium`, `-large`; small when it suggests none), with the table in `workflow/orca-recommended.md` § Team shape. A Runtime line already there and any other request → change only what it asks.

3. **Runtime line and subagent deny.** Check first that the account can use the Team model (`workflow/orca.md` § Launch settings). Write the Runtime line under the dev-team section's Rules, in place of the `Run roles in this conversation` rule, which says the opposite (`workflow/orca.md` § Opt in). Make sure the subagent tool is denied: `"permissions": { "deny": ["Agent"] }` in `.claude/settings.json`, or in guest mode `.claude/settings.local.json`, never their settings.

4. **Recommended setup.** From `${CLAUDE_PLUGIN_ROOT}/seeds/orca-recommended.md`:
   - **Runtime line:** use the seed's, keeping any value the project already set unless the Owner takes the preset's. The seed's model fails the check → `claude-opus-5-5`. A `senior-developer: medium` entry on the project's Role models line came from an earlier version of the preset: take it off.
   - **Team setup section:** append it to the dev-team section, replacing an older copy, with the Homes rule listing only the chosen size's homes. Ask the Owner for each `⟨…⟩` value, one at a time; a skipped one stays as `⟨…⟩`. From setup, ask none of them: fill `⟨command⟩` when the project shows its full test run and leave the rest marked, since the team asks before relying on one.
   - **When to make the team:** ask, once the section is written, unless setup already has the answer. **As work needs them (Recommended):** each home's worktree is made on its first task, so a role the project never uses costs nothing. **All now:** run `"${CLAUDE_PLUGIN_ROOT}/bin/peer" team --create`: every home's worktree at once, shown by name in Orca's sidebar; no session starts, and no usage is spent, until a home's first task. Then show `peer team`: who is who.
   - **Tests:** if `<ws>/standards/testing.md` has the seed's `The Senior Developer runs the full suite before marking any task complete.`, replace it with `Mid-work, the Senior Developer runs only the tests for what changed; related suites run at the end, and the full suite when the coordinator's spec says so (dev-team section § Team setup).` The Reviewer's own run stays.
   - **Workspace:** committed with the code → keep the project's choice (moving it is a separate decision: `/dev-team:sync` moves files) and write the Workspace rule as: `- **Workspace.** Committed with the code, with one live copy: every peer reads and writes the main checkout's workspace by absolute path, \`<absolute path of $WS>\`, never the copy in its own worktree, and developer branches never change it. The coordinator commits workspace changes on the default branch in the main checkout (\`git pull --rebase\` first) and pushes them; where the default branch takes changes only by pull request, it opens one for them at each gate.` Not committed → ask for a remote, then `git -C <ws> remote add origin <url>` and `git -C <ws> push -u origin HEAD`; the Stop hook pushes after that.
   - **Owner board:** no `**Owner board:**` line → offer `/dev-team:board`.

5. **Report** what changed. Live peers take a changed model line now with `peer switch`, run in the same turn, and the Team setup rules from their next dispatch. Homes from an earlier layout keep their worktrees until their next dispatch names a new one (`--worktree new-top-level --name <home>`).
