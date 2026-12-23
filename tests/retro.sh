#!/bin/bash
# Tests for bin/retro against made-up transcripts: only what the Owner typed, in the window, beside the window before;
# then what the team had said just before a message.
# Run: tests/retro.sh
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
fail=0
ok() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }

g() { git -c user.name=t -c user.email=t@example.com "$@"; }
mkdir -p "$T/p/docs" && (cd "$T/p" && g init -q -b main && g commit -q --allow-empty -m init && g worktree add -q "$T/dt-dev-1" 2>/dev/null)
P=$(cd "$T/p" && pwd -P) W=$(cd "$T/dt-dev-1" && pwd -P)
python3 - "$P" "$W" "$T/claude" >"$T/at" <<'PY'
import json, os, re, sys
from datetime import datetime, timedelta, timezone
P, W, C = sys.argv[1:]
now = datetime.now()
if (now + timedelta(minutes=10)).date() != now.date():  # just before midnight, a reply minutes later would be the next day
    now -= timedelta(minutes=10)
ts = lambda days, minutes=0: (now - timedelta(days=days) + timedelta(minutes=minutes)).astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.000Z")
day = lambda n, f="%Y-%m-%d": (datetime.now() - timedelta(days=n)).strftime(f)
def owner(text, days, minutes=0, **extra):
    return {"type": "user", "timestamp": ts(days, minutes), "promptSource": "typed", "origin": {"kind": "human"},
            "message": {"content": text}, **extra}
def team(text, days, minutes=0):
    return {"type": "assistant", "timestamp": ts(days, minutes), "message": {"content": [{"type": "text", "text": text}]}}
def write(cwd, name, entries):
    d = f"{C}/projects/{re.sub(r'[^A-Za-z0-9]', '-', cwd)}"
    os.makedirs(d, exist_ok=True)
    open(f"{d}/{name}.jsonl", "w").write("".join(json.dumps(e) + "\n" for e in entries))
open(f"{P}/CLAUDE.md", "w").write("- **Workspace:** `docs` · committed\n")
open(f"{P}/docs/status-done.md", "w").write(f"""# Finished Work
| Feature | Done | Outcome | Folder |
|---|---|---|---|
| Export | {day(1)} | CSV | `features/export/` |
| Import | {day(9)} | CSV | `features/import/` |
| Old | {day(60)} | gone | `features/old/` |

## Fixes
| Date | Fix | PR | Record |
|---|---|---|---|
| {day(2)} | Typo | #4 | — |
""")
open(f"{P}/docs/friction-log.md", "w").write(f"# Friction\n\n## {day(1, '%y%m%d')}-0900-ab2c — Slow\n\n## 12. From before ids\n")
open(f"{P}/docs/friction-done.md", "w").write(f"# Done\n\n## {day(3, '%y%m%d')}-0900-cd3e — Fixed\n\n## {day(10, '%y%m%d')}-0900-ef4g — Older\n")
chat = [
    team("Tagged v2. I'll tell you when it's live.", 1), owner("wheres the release at?", 1, 5),
    team("Still building.", 1, 6), owner([{"type": "text", "text": "eta?"}], 1, 7), team("About 3:49.", 1, 8),
    owner('see <pasted_content id="1a">SECRET LOG</pasted_content id="1a"> why does it do that', 2),
    owner("x" * 900, 3),
    owner("the week before", 10), owner("too old", 30),
    {"type": "user", "timestamp": ts(4), "promptSource": "sdk", "message": {"content": "typed in an Orca chat"}},
    # not the Owner's
    owner("<command-name>/dev-team:sync</command-name>", 1), owner(" You have 1 orchestration message. Run `orca …`", 1),
    owner("──── From: TERM_1 (worker_done) ────", 1), owner("[Request interrupted by user]", 1),
    owner("<task-notification>done</task-notification>", 1, origin={"kind": "task-notification"}),
    owner("Finish the job", 1, origin={"kind": "peer"}),
    owner("This session is being continued from a previous conversation", 1, isCompactSummary=True),
    owner("Stop hook feedback: reports", 1, isMeta=True), owner("a subagent's prompt", 1, isSidechain=True),
    owner([{"type": "tool_result", "tool_use_id": "t", "content": "output"}], 1),
]
write(P, "s1", chat)
write(P, "s2", [chat[1], team("Resumed.", 1, 9)])  # a resumed session repeats its messages
write(W, "w1", [owner("Please carry out this task from my Orca coordinator by following the brief", 1),
                team("Working.", 1, 1), owner("try the other button", 1, 2)])
at = now - timedelta(days=1) + timedelta(minutes=5)
print(f"{at:%m-%d %H:%M}")
PY
AT=$(cat "$T/at")
run() { CLAUDE_CONFIG_DIR="$T/claude" bin/retro "$@" 2>&1; }
OUT=$(run "$T/p"); RC=$?
LIST=$(printf '%s\n' "$OUT" | sed '1,/^What the Owner typed/d')
ok "what the Owner typed, beside the week before" '[ $RC = 0 ] && [[ $OUT == *"    6 (1)  messages the Owner typed"* ]]'
ok "on how many days"                             '[[ $OUT == *"    4 (1)  days they typed any"* ]]'
ok "features and fixes finished"                  '[[ $OUT == *"    2 (1)  features and fixes finished, by status-done.md"* ]]'
ok "friction logged, open or finished"            '[[ $OUT == *"    2 (1)  friction entries logged"* ]]'
ok "each message once, oldest first"              '[ "$(grep -c "wheres the release at" <<<"$LIST")" = 1 ] && [ "$(tail -1 <<<"$LIST" | cut -d" " -f3-)" = "eta?" ]'
ok "nothing the Owner did not type"               '[ "$(wc -l <<<"$LIST" | tr -d " ")" = 6 ]'
ok "a message typed to a peer names its home"     '[[ $LIST == *"[dt-dev-1] try the other button"* ]]'
ok "a message typed in an Orca chat counts"       '[[ $LIST == *"typed in an Orca chat"* ]]'
ok "pasted blocks are left out"                   '[[ $LIST == *"see [pasted] why does it do that"* && $OUT != *SECRET* ]]'
ok "a long message is cut"                        '[[ $LIST == *"… [650 more characters]"* ]]'
ok "the same from a peer worktree"                '[ "$(cd "$T/dt-dev-1" && CLAUDE_CONFIG_DIR="$T/claude" "$OLDPWD/bin/retro" 2>&1)" = "$OUT" ]'
OUT=$(run --around "$AT" "$T/p"); RC=$?
ok "around: what the team had said before it"     '[ $RC = 0 ] && [[ $OUT == *"team: Tagged v2. I'"'"'ll tell you when it'"'"'s live."*"OWNER: wheres the release at?"*"team: Still building."* ]]'
ok "around: not another conversation"             '[[ $OUT != *"other button"* ]]'
ok "around: a moment with no message says so"     '! run --around "01-01 00:00" "$T/p" >/dev/null && ! run --around soon "$T/p" >/dev/null'
OUT=$(CLAUDE_CONFIG_DIR="$T/empty" bin/retro "$T/p" 2>&1); RC=$?
ok "around: several moments in one run"           '[ "$(run --around "$AT" --around "01-01 00:00" "$T/p" | grep -c "^== ")" = 2 ]'
ok "no transcripts: says nothing was typed"       '[ $RC = 0 ] && [[ $OUT == *"0 (0)  messages the Owner typed"*"nothing" ]]'
(cd "$T/p" && PYTHONPYCACHEPREFIX="$T/pyc" CLAUDE_CONFIG_DIR="$T/claude" "$OLDPWD/bin/retro" >/dev/null 2>&1)
ok "leaves no cache beside the scripts"           '[ -z "$(find "$T/pyc" -name "token-audit*" 2>/dev/null)" ]'
exit $fail
