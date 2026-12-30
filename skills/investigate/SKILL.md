---
name: investigate
description: Finds the cause of a bug or failure nobody has explained yet, at higher effort. Not for a fix whose cause is already known.
effort: xhigh
---

# Investigate

Invoking this raises effort to xhigh for the rest of the turn: finding a cause takes more thinking than fixing it (`${CLAUDE_PLUGIN_ROOT}/workflow/overview.md` § Model and effort per task, which also says when a developer on the smaller model hands the task back instead). Your role and its boundaries stay as they are.

1. **State the gap.** What happens, what should happen, and the evidence for each: a log line, a failing test, a report. Reproduce it with the cheapest command that shows it. If you can't, find out what evidence is missing and get that first.
2. **List the possible causes before testing any.** Each must explain everything you saw, and each needs a check that would prove it wrong.
3. **Run the check that rules out the most for the least.** Change one thing at a time, and undo every probe. Three causes ruled out → go back to step 1: the symptom is probably misread.
4. **Prove the cause.** You have it when you can switch the failure on and off with it. "It passes now" is not a cause.
5. **Fix it at the root,** with a test that fails without the fix, and look for the same mistake in its callers and neighbours. A cause outside your boundaries (the plan, a requirement, an outside service) → escalate as your role says, with the evidence.
6. **Write it down** in the fix record or the task's completion notes: the cause, the proof, and what you ruled out, so nobody checks it again.
