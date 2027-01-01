---
description: Set up the Owner board — a page where you answer the team's questions and see who is on what.
argument-hint: "[change, e.g. 'the claude.ai one, for my phone']"
---

`<ws>` below is the workspace root: `source "${CLAUDE_PLUGIN_ROOT}/bin/_workspace.sh" . && echo $WS`.

Set up the project's Owner board. Rules: `${CLAUDE_PLUGIN_ROOT}/workflow/board.md`.

Request: $ARGUMENTS

1. **Which one.** The page on this machine, unless the request wants it on a phone or shared: that is the claude.ai one, so follow `${CLAUDE_PLUGIN_ROOT}/workflow/board-claude-ai.md` § Set up instead of the steps below. The dev-team section (`CLAUDE.md`, or `CLAUDE.local.md` in guest mode) already has an `**Owner board:** <url>` line → that is a claude.ai one. Say in one line that there is now a page they can answer from, which opens on this machine only, and ask: switch, or refresh the one they have. A switch replaces the line; the claude.ai page stays where it is until they delete it.

2. **Preconditions.** Python 3.9 or newer (`python3 --version`); otherwise say how to get it, and stop.

3. **Status first.** The page reads `<ws>/status.md`, so its rows must be true: `"${CLAUDE_PLUGIN_ROOT}/bin/board-drift" --status <ws>/status.md` lists the ones that aren't. Bring those up to date, or move them to `status-done.md`.

4. **Turn it on.** Add `- **Owner board:** on — the Owner answers and follows the work on a page on this machine (dev-team workflow/board.md).` to the dev-team section. Show the diff; write on approval. From setup, where the Owner has just chosen it, write it without asking again.

5. **Put what is waiting on it.** One `"${CLAUDE_PLUGIN_ROOT}/bin/board" ask` for each pending ✋ gate and open question for the Owner (`workflow/board.md` § Questions), and one `board test` for each change waiting for them to try it (§ Testing). None waiting: skip this.

6. **Open it:** `"${CLAUDE_PLUGIN_ROOT}/bin/board" open`. Tell the Owner, in two or three lines: keep the tab, since the page starts with every session here; it opens on this machine only; and "open the board" brings it back. Give the link only here in the conversation: it holds the page's key.

7. **Offer Orca's sidebar** when `orca status --json` works, its `appVersion` is 1.4.310 or newer, and `orca plugin list --json` has no `local.dev-team`. A trial plugin shows the boards of all the Owner's projects in Orca's sidebar, and the ones on Orca servers this Orca is connected to. Ask once whether they want it; no is a fine answer.
   - Yes: run `orca plugin dev load ~/.claude/plugins/marketplaces/dev-team/orca-plugin` (that folder, because `${CLAUDE_PLUGIN_ROOT}` changes with every version). It stops with `approval_required`, what the plugin would be allowed to do, and the command that approves it. Show the Owner that list. Run the approving command only after they say yes to the list itself.
   - It is loaded once per machine. For a connected Orca server, only when the Owner asks for it: the same command with `--environment <server>` and the full path there, and the same yes before approving.
