---
description: Retro — what the Owner had to chase, repeat or correct this week, why, and the few changes that stop it.
argument-hint: "[days, default 7]"
---

Find what cost the Owner time that the team could have saved them, fix the causes, and check that the last retro's fixes held. The measure is fewer messages the Owner has to type, never more rules. `<ws>` is the workspace root: `source "${CLAUDE_PLUGIN_ROOT}/bin/_workspace.sh" . && echo $WS`.

Request: $ARGUMENTS

1. **Gather.** Run `"${CLAUDE_PLUGIN_ROOT}/bin/retro" --days <N> .` (N from the request, default 7): the numbers, then every message the Owner typed. A finished count that looks too low means `<ws>/status-done.md` is behind: bring it up to date first. A busy week is longer than one command returns: send it to a temporary file and read that in parts. Never open the transcripts. Add the open friction entries' headings (`grep '^## ' <ws>/friction-log.md`) and the last `Retro` entry in `<ws>/friction-done.md`. No messages: say so, and stop.

2. **Did the last retro's changes hold?** Look for the same kind of message since. One that came back means its cause was missed: fix that, or take the change out again. Don't restate it louder.

3. **Sort** the messages the Owner should not have needed to type:
   - **chased:** where is it, is it done, how long;
   - **repeated:** something they had already said or decided;
   - **corrected:** the team did the wrong thing, or asked what it could have found out;
   - **set up:** getting to where they could look at something or try it;
   - **waved through:** a go-ahead they always give.

   Leave out new work, answers to real decisions, what they notice in the product, and curiosity. The same cause twice or more is a pattern.

4. **Find each pattern's cause.** Run `"${CLAUDE_PLUGIN_ROOT}/bin/retro" --around "<MM-DD HH:MM>" --around … .` once, with two or three messages of every pattern: it prints what the team had said just before. The cause is there more often than in the message itself: "where is the release?" can follow a report that promised news and gave no time.

5. **Choose at most three changes,** the most messages saved first. Rewording or removing a rule beats adding one, and a setting or a script beats a sentence. For something always waved through, the change is to stop asking, unless it is on the floor (`${CLAUDE_PLUGIN_ROOT}/workflow/handoffs.md` § Autonomy). Who may make each change: `${CLAUDE_PLUGIN_ROOT}/workflow/friction.md` § Fixing. Make the ones that are yours now; a file git tracks is never one of them, whatever its name.

6. **Report** in about ten lines: what got finished; how many messages, a day if the active days differ, beside the time before; whether the last changes held; what you changed, each with the messages it should save; then, numbered, what needs their yes. "Nothing worth changing" is a full report.

7. **Record** it as one finished friction entry headed `<id> — Retro <YYYY-MM-DD>` (`${CLAUDE_PLUGIN_ROOT}/workflow/friction.md` § Logging): the numbers, each pattern with its count, and each change with what it should stop. The next retro starts from it.
