#!/bin/bash
# Tests for bin/peer against a fake orca CLI (tests/fake-orca): the Orca calls each command makes, and its refusals.
# Run: tests/peer.sh
cd "$(dirname "$0")/.." || exit 1
REPO=$PWD PEER=$PWD/bin/peer
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/orca" "$T/claude" "$T/proj"
ln -s "$REPO/tests/fake-orca" "$T/bin/orca"
ln -s "$PWD/tests/fake-gh" "$T/bin/gh"
unset CLAUDE_CODE_SESSION_ID DEV_TEAM_CLAUDE CLAUDE_CODE_ARTIFACT  # an Orca chat sets the last one
export PATH="$T/bin:$PATH" FAKE_ORCA_DIR="$T/orca" CLAUDE_CONFIG_DIR="$T/claude" DEV_TEAM_WATCH_POLL=0 DEV_TEAM_STEP_SEC=0 \
       DEV_TEAM_RECHECK_SEC=0 FAKE_GH_PRS="$T/prs.json"
export ORCA_TERMINAL_HANDLE=term_coord
cd "$T/proj" && git init -q
runtime() { printf -- '- **Runtime: Orca.** Roles run as Orca peers. %s Peer size limit: 2k. Worktree cards: off.\n- **Role models:** senior-developer: sonnet/medium; reviewer: high\n' "$1" > CLAUDE.md; }
runtime "Team model: opus. Fallback model: sonnet."
fail=0
OFF=" --settings '{\"advisorModel\": \"\"}'"  # an advisor in the user's own settings, turned off for every peer
DENY=" --disallowedTools AskUserQuestion,EnterPlanMode,ExitPlanMode,Artifact,ArtifactData,ArtifactComments,Workflow,ScheduleWakeup,CronCreate"  # bin/peer PEER_DENIED

ok()    { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }
state() { python3 -c 'import json,sys;p=sys.argv[1];s=json.load(open(p));s[sys.argv[2]]=json.loads(sys.argv[3]);json.dump(s,open(p,"w"))' "$T/orca/state.json" "$1" "$2"; }
shows() { python3 -c 'import json,sys;p=sys.argv[1];s=json.load(open(p));s["screens"][sys.argv[2]]=sys.argv[3];json.dump(s,open(p,"w"))' "$T/orca/state.json" "$1" "$2"; }
run()   { : > "$T/orca/calls.log"; OUT=$("$PEER" "$@" 2>&1); RC=$?; }
hook()  { : > "$T/orca/calls.log"; OUT=$(echo "$2" | "$PEER" hook "$1" 2>&1); RC=$?; }
called() { grep -q -- "$1" "$T/orca/calls.log"; }
launched() { grep '"terminal", "create"' "$T/orca/calls.log"; }
command() { python3 -c 'import json,sys;print([c for c in map(json.loads,open(sys.argv[1])) if c[:2]==["terminal","create"]][-1][-1])' "$T/orca/calls.log"; }
start_args() { grep '"worker-start"' "$T/orca/calls.log"; }
reg()   { python3 -c 'import json,sys;r=json.load(open(".git/dev-team/peers.json"));print(eval(sys.argv[1]))' "$1"; }
home()  { reg "r['homes']['$1']['$2']"; }
setreg() { python3 -c 'import json,sys;p=".git/dev-team/peers.json";r=json.load(open(p));exec(sys.argv[1]);json.dump(r,open(p,"w"))' "$1"; }
fake()  { python3 -c 'import json,sys;p=sys.argv[1];s=json.load(open(p));exec(sys.argv[2]);json.dump(s,open(p,"w"))' "$T/orca/state.json" "$1"; }
# mail <type> <id> <from> <subject> <body> [more row fields]: a message to the coordinator, sent just now, its note delivered
mail()  { python3 - "$T/orca/state.json" "$@" <<'PY'
import json, sys, time
p, kind, mid, who, subject, body = sys.argv[1:7]
s = json.load(open(p))
now = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
box = s.setdefault("mail", [])
box.append({"id": mid, "type": kind, "from_handle": who, "subject": subject, "body": body, "read": 0, "created_at": now,
            "delivered_at": now, "sequence": max([m["sequence"] for m in box], default=0) + 1,
            **json.loads(sys.argv[7] if len(sys.argv) > 7 else "{}")})
json.dump(s, open(p, "w"))
PY
}
unread() { python3 -c 'import json,sys;print(sum(not m.get("read") for m in json.load(open(sys.argv[1]))["mail"]))' "$T/orca/state.json"; }
prs()   { python3 -c 'import json,sys;p=sys.argv[1];s=json.load(open(p));exec(sys.argv[2]);json.dump(s,open(p,"w"))' "$T/prs.json" "$1"; }

# dispatch: a new home, launched with the pinned settings
run dispatch dt-dev-1 senior-developer "Implement T01"
ok "new home needs --worktree"             '[ $RC = 2 ] && [[ $OUT == *"pass --worktree"* ]]'
ok "first call creates the team run"      'called run-create && [ "$(reg "r[\"run\"]")" = run_0a1b2c ]'
ok "the caller is the coordinator"         '[ "$(reg "r[\"coordinator\"][\"terminal\"]")" = term_coord ]'
run dispatch dt-dev-1 senior-developer "Implement T01" --worktree new-child --name feat-a --base-branch feat
ok "new worktree made as a child"          'called "\"worktree\", \"create\", \"--name\", \"feat-a\", \"--base-branch\", \"feat\", \"--parent-worktree\", \"current\""'
ok "role model and effort, no fallback twin" 'launched | grep -q "\"--worktree\", \"path:/wt/feat-a\", \"--title\", \"$(home dt-dev-1 name) · developer\", \"--command\"" && [ "$(command)" = "claude --model sonnet --effort medium$OFF$DENY" ]'
ok "the home has a name from the list"     'grep -q "\"$(home dt-dev-1 name)\"" "$REPO/bin/peer"'
ok "the role line tells the peer its name" 'start_args | grep -q "\[dev-team home dt-dev-1\]\. .*Your name on the team is $(home dt-dev-1 name)\."'
ok "worker-start takes the new terminal"   '[ $RC = 0 ] && start_args | grep -q "\"--terminal\", \"term_1\", \"--worktree\", \"path:/wt/feat-a\""'
ok "spec opens with the role line"         'start_args | grep -q "You are the dev-team senior-developer peer \[dev-team home dt-dev-1\]"'
ok "it says how news reaches the coordinator" 'start_args | grep -q "News before your report .*orca orchestration send --type handoff"'
ok "a fresh session has no kept-session line" '! start_args | grep -q "continues your session"'
ok "later calls reuse the run"             '! called run-create && called "\"run-use\", \"--id\", \"run_0a1b2c\""'
ok "home recorded with its model"          '[ "$(reg "[r[\"homes\"][\"dt-dev-1\"][k] for k in (\"terminal\",\"worktree\",\"model\",\"effort\")]")" = "['"'"'term_1'"'"', '"'"'/wt/feat-a'"'"', '"'"'sonnet'"'"', '"'"'medium'"'"']" ]'
run dispatch dt-architect principal-engineer "Plan F1" --worktree path:/wt/feat-a
ok "team model, role effort, fallback"     '[ "$(command)" = "claude --model opus --effort xhigh --fallback-model sonnet$OFF$DENY" ]'
DEV_TEAM_CLAUDE="claude --permission-mode acceptEdits" run dispatch dt-reviewer reviewer "Review F1" --worktree path:/wt/feat-a
ok "effort-only override"                  '[ "$(command)" = "claude --permission-mode acceptEdits --model opus --effort high --fallback-model sonnet$OFF$DENY" ]'
runtime "Worktree cards: off."
run dispatch dt-product product-manager "Brief APP-1" --worktree path:/wt/feat-a
ok "no Team model: refuses to launch"      '[ $RC = 2 ] && [[ $OUT == *"no Team model"* ]] && ! launched'
runtime "Team model: opus. Fallback model: sonnet."

# dispatch: refusals
run dispatch dt-dev-1 senior-developer "Implement T02"
ok "refuses a home still working"          '[ $RC = 2 ] && [[ $OUT == *"still working"* ]] && ! called worker-start'
state ready_fail true
run list
ok "a dispatch that failed at startup isn't working" '[[ $(grep "^dt-dev-1 " <<< "$OUT") != *working* ]]'
state ready_fail false
state stage '"settled"'
run dispatch dt-dev-1 reviewer "Review"
ok "refuses a role the home does not hold" '[ $RC = 2 ] && [[ $OUT == *"is a senior-developer home"* ]]'
run dispatch --keep dt-dev-1 senior-developer "Fix" --worktree path:/wt/other
ok "refuses --keep with a worktree"        '[ $RC = 2 ] && ! called worker-start'
shows term_1 "Done.
  2 background shells · ↓ to manage"
run dispatch dt-dev-1 senior-developer "Implement T02"
ok "refuses a peer with a background shell" '[ $RC = 2 ] && [[ $OUT == *"is busy"* ]] && ! called "\"close\"" && ! launched'
shows term_1 "⏺ Ran 2 shell commands (ctrl+o to expand)
❯ "

# dispatch: fresh, keep, another worktree, a failed start
run dispatch dt-dev-1 senior-developer "Implement T02"
ok "a finished step's summary is not a background shell" '[ $RC = 0 ] && [[ $OUT != *"is busy"* ]]'
python3 - "$PEER" <<'PYEOF'
import importlib.machinery, importlib.util, sys
sys.dont_write_bytecode = True
loader = importlib.machinery.SourceFileLoader("peer", sys.argv[1])
m = importlib.util.module_from_spec(importlib.util.spec_from_loader("peer", loader)); loader.exec_module(m)
said = ["⏺ The rest is 6 to 8 agent hours of work.", "  8 agent hours, at most", "3 agents could do it", "⏺ It needs 2 monitors, then it runs."]
runs = ["  2 background shells · ↓ to manage", "  ⏵⏵ accept edits on · 1 shell", "  ⏵⏵ accept edits on · 1 shell, 1 monitor · ↓ to manage",
        "  1 monitor", "2 agents still running"]
bad = [s for s in said if m.BUSY.search("Done.\n" + s + "\n❯ ")] + [s for s in runs if not m.BUSY.search("❯ \n" + s)]
print(*bad, sep="\n"); sys.exit(bool(bad))
PYEOF
SAID=$?
ok "words about agents or shells are not running jobs" '[ $SAID = 0 ]'
ok "fresh task: old session closed"        '[ $RC = 0 ] && called "\"worker-release\", \"--dispatch\", \"ctx_1\"" && called "\"terminal\", \"close\", \"--terminal\", \"term_1\""'
ok "fresh task: relaunched, same worktree" 'launched | grep -q "path:/wt/feat-a" && start_args | grep -q "\"--terminal\", \"term_4\"" && [ "$(home dt-dev-1 terminal)" = term_4 ]'
state stage '"settled"'
mkdir -p docs/ws/feat && echo "Fix review findings in review.md in this folder" > docs/ws/feat/spec.md
run dispatch --keep dt-dev-1 senior-developer docs/ws/feat/spec.md
ok "a spec file: the peer is told its path" 'start_args | grep -q "This spec is .docs/ws/feat/spec.md., so its folder is .docs/ws/feat/.\."'
ok "--keep: same session, no launch"       '[ $RC = 0 ] && ! launched && ! called "\"close\"" && start_args | grep -q "\"--terminal\", \"term_4\""'
ok "--keep: the spec says whose ids to use" 'start_args | grep -q "never an earlier one.s\."'
state stage '"settled"'
run dispatch dt-dev-1 senior-developer "Implement T03" --worktree path:/wt/other
ok "another worktree: launched there"      'launched | grep -q "path:/wt/other" && [ "$(home dt-dev-1 worktree)" = /wt/other ]'
state stage '"settled"'; state start_fail true
run dispatch dt-dev-1 senior-developer "Implement T04"
ok "failed start: new terminal still recorded" '[ $RC = 1 ] && [ "$(home dt-dev-1 terminal)" = term_6 ] && [ "$(home dt-dev-1 dispatch)" = None ]'
state start_fail false
run dispatch dt-dev-1 senior-developer "Implement T04"
ok "next dispatch closes it"               '[ $RC = 0 ] && called "\"terminal\", \"close\", \"--terminal\", \"term_6\""'

# switch: live peers get the new model and effort, confirmed on screen
runtime "Team model: claude-opus-5-6. Fallback model: sonnet."
shows term_2 "/model claude-opus-5-6
  ⎿  Set model to Opus 5.6
  ⎿  Set effort level to xhigh"
run switch dt-architect dt-dev-1
ok "switch types /model and /effort"       'called "\"--text\", \"/model claude-opus-5-6\"" && called "\"--text\", \"/effort xhigh\""'
ok "switch confirms on the screen"         '[[ $OUT == *"dt-architect: switched to claude-opus-5-6/xhigh"* ]] && [ "$(home dt-architect model)" = claude-opus-5-6 ]'
ok "role override is unchanged"            '[[ $OUT == *"dt-dev-1: already on sonnet/medium"* ]]'
run switch dt-reviewer
ok "unconfirmed switch is reported"        '[[ $OUT == *"not confirmed"* ]] && [ "$(home dt-reviewer model)" = opus ]'

# sleep and wake
state stage '"running"'
run sleep dt-dev-1
ok "sleep leaves a working peer awake"     '[[ $OUT == *"still working"* ]] && ! called "\"close\""'
state stage '"settled"'
run sleep --idle
ok "sleep --idle closes every idle peer"   '[[ $OUT == *"dt-dev-1: asleep"* ]] && [[ $OUT == *"dt-reviewer: asleep"* ]] && [ "$(home dt-dev-1 terminal)" = None ]'
run tell dt-dev-1 "Install" "Yes"
ok "tell refuses a sleeping peer"          '[ $RC = 2 ] && [[ $OUT == *"asleep"* ]] && ! called "\"send\""'
run dispatch --keep dt-dev-1 senior-developer "Fix"
ok "--keep refuses a sleeping peer"        '[ $RC = 2 ] && ! called worker-start'
run list
ok "list shows asleep, model and effort"   '[[ $OUT == *"dt-dev-1"*"asleep"*"sonnet/medium"* ]]'
run dispatch dt-dev-1 senior-developer "Implement T05"
ok "dispatch wakes it in its worktree"     '[ $RC = 0 ] && [[ $OUT == *"(wake,"* ]] && launched | grep -q "path:/wt/other" && ! called "\"close\""'

# tell
state stage '"settled"'
run tell dt-dev-1 "Install" "Yes, install the build"
ok "tell refuses a settled peer"           '[ $RC = 2 ] && [[ $OUT == *"peer dispatch --keep"* ]] && ! called "\"send\""'
state stage '"running"'
run tell dt-dev-1 "Install" "Yes, install the build"
ok "tell mails the dispatch; Orca wakes it" '[ $RC = 0 ] && called "\"--to\", \"dispatch:$(home dt-dev-1 dispatch)\"" && [[ $OUT == "sent; Orca wakes dt-dev-1 to read it" ]]'
ok "and types nothing into its terminal"   '! called "\"terminal\", \"send\""'
run retitle dt-dev-1 "APP-9:  the last review fixes"
ok "retitle: what it is doing now"         '[ $RC = 0 ] && [ "$(home dt-dev-1 title)" = "APP-9: the last review fixes" ]'
run retitle dt-reviewer "APP-9: review"
ok "retitle refuses a sleeping peer"       '[ $RC = 2 ] && [[ $OUT == *"asleep"* ]]'
state held '"Queued. dt-dev-1 is at a prompt that needs a person; delivery is held while it stays open."'
run tell dt-dev-1 "Install" "Yes"
ok "a message Orca is holding says why"    '[ $RC = 0 ] && [[ $OUT == "sent, but Orca has not woken dt-dev-1 yet: Queued."*"needs a person"* ]]'
state held '""'
rm -f .git/dev-team/coordinator.lock
run tell dt-dev-1 "Install" "Yes"
ok "a coordinator's command takes the lock" '[ "$(cat .git/dev-team/coordinator.lock)" = owner ]'
rm .git/dev-team/coordinator.lock
run watch 0.01
ok "a running watch holds it too"          '[ "$(cat .git/dev-team/coordinator.lock)" = owner ]'
echo advance > .git/dev-team/coordinator.lock
run watch 0.01
ok "but both leave a check-in's lock alone" '[ "$(cat .git/dev-team/coordinator.lock)" = advance ]'
rm .git/dev-team/coordinator.lock

# two peer commands saving side by side keep each other's changes (the registry is written under a lock, per home)
python3 - "$PEER" <<'PYEOF'
import importlib.machinery, importlib.util, sys
sys.dont_write_bytecode = True  # no bin/__pycache__ left behind
loader = importlib.machinery.SourceFileLoader("peer", sys.argv[1])
m = importlib.util.module_from_spec(importlib.util.spec_from_loader("peer", loader)); loader.exec_module(m)
a, b = m.load(), m.load()
a["homes"]["dt-dev-1"]["note"] = "from a"; m.save(a)
b["homes"]["dt-tmp"] = {"role": "senior-developer", "name": "Tess"}; m.save(b)
PYEOF
ok "side-by-side saves keep both changes"    '[ "$(home dt-dev-1 note)" = "from a" ] && [ "$(home dt-tmp name)" = Tess ]'
setreg 'r["homes"].pop("dt-tmp"); r["homes"]["dt-dev-1"].pop("note")'
shows "$(home dt-dev-1 terminal)" "❯ "
run tell dt-dev-1 "Re: schedule" "Weekly" --reply msg_9
ok "--reply answers the ask"               'called "\"reply\", \"--run\", \"run_0a1b2c\", \"--id\", \"msg_9\""'
mail question msg_8 "$(home dt-dev-1 terminal)" "Which limit?" "x"
run tell dt-dev-1 "Re: limit" "50" --reply msg_8
ok "--reply to the one who wrote it"       '[ $RC = 0 ] && called "\"--id\", \"msg_8\""'
setreg 'r["homes"]["dt-tmp"] = {"role": "reviewer", "name": "Tess", "terminal": "term_tmp"}'
run tell dt-tmp "The limit" "50" --reply msg_8
ok "--reply refuses another home"          '[ $RC = 2 ] && [[ $OUT == *"msg_8 is from dt-dev-1"*"leave --reply out"* ]] && ! called "\"reply\""'
state mail '[]'
setreg 'r["homes"].pop("dt-tmp")'

# the coordinator's mail: read without marking it, handled only once acked
D1=$(home dt-dev-1 terminal)
BODY=$(python3 -c 'print("x" * 800 + "\nFriction: #4 +1")')
run pending
ok "pending: nothing unhandled"            '[ $RC = 0 ] && [[ $OUT == "no unhandled reports" ]]'
mail heartbeat msg_2 "$D1" alive ""
mail status msg_3 "$D1" Done "$BODY"
mail question msg_4 "dispatch:$(home dt-dev-1 dispatch)" "May I install?" "Steps ready"
run pending
ok "pending shows reports, senders, the ack id" '[ $RC = 1 ] && [[ $OUT == *"question | dt-dev-1 | id msg_4 | May I install?"* ]] && [[ $OUT == *"peer ack msg_4"* ]] && [[ $OUT != *alive* ]]'
ok "and marks nothing read"                '[ "$(unread)" = 3 ] && ! called "\"check\""'
ok "a cut-off report keeps its Friction line" '[[ $OUT == *"… Friction: #4 +1"* ]]'
ok "a cut-off report says it was cut"      '[[ $OUT == *"[cut: "*"more characters; \`peer pending --full\`"* ]]'
run pending --full
ok "pending --full shows it whole"         '[ $RC = 1 ] && [[ $OUT != *"[cut: "* ]] && [[ $OUT == *"$(printf "x%.0s" {1..800})"* ]]'
DEV_TEAM_STUCK_MIN=0 run watch 0.01
ok "watch leaves mail Orca told you about to Orca" '[[ $OUT == "nothing after 0.01 min" ]]'
orca orchestration check --run run_0a1b2c >/dev/null
run pending
ok "a plain check, as Orca's note asks, takes nothing off the list" '[ "$(unread)" = 0 ] && [ $RC = 1 ] && [[ $OUT == *msg_3*msg_4* ]]'
state mail_fail true
run pending
ok "pending: no answer is not an empty list" '[ $RC = 1 ] && [[ $OUT == *"Orca did not answer"* ]]'
state mail_fail false

# guard hooks
hook prompt '{"session_id":"s1"}'
ok "hook: questions first, then reports"   '[[ $OUT == *"additionalContext"* ]] && python3 -c "import json,sys;t=json.loads(sys.argv[1])[\"hookSpecificOutput\"][\"additionalContext\"];sys.exit(not t.index(\"PEER QUESTIONS\") < t.index(\"msg_4\") < t.index(\"not handled yet\") < t.index(\"msg_3\"))" "$OUT"'
hook stop '{"session_id":"s1"}'
ok "hook: stop blocks on unhandled reports" '[[ $OUT == *"\"decision\": \"block\""* ]] && [[ $OUT == *"peer ack msg_4"* ]]'
hook stop '{"session_id":"s1","stop_hook_active":true}'
ok "hook: a second stop is let through"    '[ -z "$OUT" ]'
ORCA_TERMINAL_HANDLE=term_2 hook stop '{"session_id":"s2"}'
ok "hook: quiet in a peer's session"       '[ -z "$OUT" ] && ! called inbox'
setreg 'r["coordinator"]={"terminal":"term_coord","session":"s1"}'
ORCA_TERMINAL_HANDLE= hook prompt '{"session_id":"s1"}'  # Orca's Continue in chat: the same session, no terminal now
ok "hook: a coordinator moved to a chat still gets the list and takes the Run" 'called "\"run-use\", \"--id\", \"run_0a1b2c\"" && [[ $OUT == *msg_3* ]]'
setreg 'r["coordinator"]={"terminal":"term_coord","session":None}'
run ack dlv_x
ok "ack: a wrong id handles nothing"       '[ $RC = 1 ] && [[ $OUT == *"dlv_x is not an unhandled report"*msg_3*msg_4* ]]'
mail worker_done msg_5 "$D1" "T09 done" "PR 40"
run ack msg_4
ok "ack: up to that report, then what came in since" '[ $RC = 1 ] && [[ $OUT == "acknowledged msg_4"*"id msg_5 | T09 done"*"peer ack msg_5"* ]] && [[ $OUT != *msg_3* ]]'
mail status msg_6 "$D1" "Started" "x"
fake "s['arrive_on_take'] = {'type': 'worker_done', 'id': 'msg_7', 'from_handle': '$D1', 'subject': 'Late', 'body': 'y', 'sequence': 99}"
run ack msg_6
ok "ack: one that comes in meanwhile stays listed" '[ $RC = 1 ] && [[ $OUT == "acknowledged msg_6"*"id msg_7 | Late"* ]]'
ok "ack: marks the mail read in Orca too"  '[ "$(unread)" = 0 ]'
run ack msg_7
ok "ack: then nothing is left"             '[ $RC = 0 ] && [[ $OUT == "acknowledged msg_7" ]]'
run ack msg_7
ok "ack: again is harmless"                '[ $RC = 0 ] && [[ $OUT == "no unhandled reports" ]]'
python3 - "$T/orca/state.json" <<'PY'
import json, sys
s = json.load(open(sys.argv[1]))
s["mail"] += [{"id": f"msg_h{n}", "type": "heartbeat", "sequence": 100 + n, "read": 0} for n in range(1500)]
s["mail"].insert(0, {"id": "msg_8", "type": "status", "from_handle": "t", "subject": "Behind them", "body": "", "read": 0, "sequence": 100})
json.dump(s, open(sys.argv[1], "w"))
PY
run pending
ok "a report far behind newer mail is found" '[ $RC = 1 ] && [[ $OUT == *"id msg_8 | Behind them"* ]]'
run ack msg_8

# mail Orca could not tell the coordinator about
mail status msg_9 "$D1" "Go?" "x" '{"delivered_at": null, "sequence": 2000}'
run watch 0.01
ok "watch gives Orca its time to deliver"  '[[ $OUT == "nothing after 0.01 min" ]]'
DEV_TEAM_STUCK_MIN=0 run watch 0.02
ok "then says so itself"                   '[[ $OUT == "MAIL | "*"id msg_9 | Go?"*"peer ack msg_9"* ]] && [ ! -e .git/dev-team/watch.pid ]'
orca orchestration check --run run_0a1b2c >/dev/null
DEV_TEAM_STUCK_MIN=0 run watch 0.01
ok "but not once the coordinator has read it" '[[ $OUT == "nothing after 0.01 min" ]]'
run ack msg_9

# Orca can move a message into the mailbox after newer ones were handled
fake "s['mail'].append({'id': 'msg_moved', 'type': 'status', 'from_handle': '$D1', 'subject': 'Moved', 'body': '', 'read': 0, 'sequence': 1999})"
run pending
ok "a message that joins late, with an old number, is listed" '[ $RC = 1 ] && [[ $OUT == *"id msg_moved | Moved"* ]]'
run ack msg_moved
ok "and acking it reopens nothing"         '[ $RC = 0 ] && [[ $OUT == "acknowledged msg_moved" ]]'

# a Run from before peer kept its own record of handled mail
setreg 'r.pop("handled")'; echo '[{"id": "msg_5", "type": "worker_done"}]' > .git/dev-team/carried.json
run pending
ok "a Run from an earlier version: what was set aside is still listed" '[ $RC = 1 ] && [[ $OUT == *"id msg_5"* ]] && [[ $OUT != *msg_4* ]] && [ ! -e .git/dev-team/carried.json ]'
setreg 'r.pop("handled")'
run pending
ok "and what Orca shows read is handled"   '[ $RC = 0 ] && [[ $OUT == "no unhandled reports" ]]'

# a watch is required only where nothing else does its job
hook stop '{"session_id":"s1"}'
ok "hook: work in flight needs no watch"   '[ -z "$OUT" ]'
mkdir -p docs/standards; touch docs/standards/checkins.md
hook stop '{"session_id":"s1"}'
ok "hook: with check-ins it does"          '[[ $OUT == *"block"*"1 peer task(s) in flight (dt-dev-1) and no watch: it keeps check-ins"* ]]'
sleep 30 & W=$!; echo $W > .git/dev-team/watch.pid
hook stop '{"session_id":"s1"}'
ok "hook: quiet while one runs"            '[ -z "$OUT" ]'
kill $W; wait $W 2>/dev/null; rm -r docs
cp CLAUDE.md CLAUDE.keep; printf -- '- **Hours: %s 00:00–23:59.**\n' "$(date +%a)" >> CLAUDE.md
hook stop '{"session_id":"s1"}'
ok "hook: with working hours it does"      '[[ $OUT == *"no watch: only it sees working hours end"* ]]'
mv CLAUDE.md CLAUDE.off; hook prompt '{}'; mv CLAUDE.keep CLAUDE.md; rm CLAUDE.off
ok "hook: quiet outside an Orca project"   '[ -z "$OUT" ] && ! called inbox'
"$PEER" watch 0.05 >/dev/null 2>&1 & WP=$!
for _ in $(seq 50); do [ "$(cat .git/dev-team/watch.pid 2>/dev/null)" = "$WP" ] && break; sleep 0.1; done
echo 99999 > .git/dev-team/watch.pid; wait $WP
ok "an exiting watcher leaves a newer one's PID file" '[ "$(cat .git/dev-team/watch.pid)" = 99999 ]'
rm .git/dev-team/watch.pid

# Orca deletes a finished Run after a day; the next command starts another
state mail '[]'; state run_gone true
hook stop '{"session_id":"s1"}'
ok "a deleted Run: the hook stays quiet and makes none" '[ -z "$OUT" ] && ! called run-create'
run pending
ok "the next command starts a new Run"     '[ $RC = 0 ] && [[ $OUT == *"deleted the team"*"no unhandled reports"* ]] && [ "$(reg "r[\"run\"], r[\"handled\"]")" = "('"'"'run_0a1b2c1'"'"', {'"'"'run_0a1b2c1'"'"': 0})" ]'
run pending
ok "and keeps it"                          '! called run-create && [[ $OUT == "no unhandled reports" ]]'
setreg 'r.pop("handled")'; state run_gone true
echo "[{\"id\": \"msg_old\", \"type\": \"worker_done\", \"from_handle\": \"$D1\", \"subject\": \"T08 done\", \"body\": \"PR 39\"}]" > .git/dev-team/carried.json
run pending
ok "what an earlier version set aside is shown before it goes" '[[ $OUT == *"deleted the team"*"shown this once"*"dt-dev-1 | id msg_old | T08 done"*"no unhandled reports"* ]] && [ ! -e .git/dev-team/carried.json ]'
state run_gone true
for n in 1 2 3; do "$PEER" pending >/dev/null 2>&1 & done; wait
ok "commands side by side share one new Run" '[ "$(python3 -c "import json;print(len(json.load(open(\"$T/orca/state.json\"))[\"runs\"]))")" = 1 ]'

# an Orca older than the minimum
state version '"1.4.279"'
run dispatch dt-dev-1 senior-developer "T09"
ok "an older Orca is refused, with the version needed" '[ $RC = 2 ] && [[ $OUT == "dev-team needs Orca 1.4.280 or newer, and this is 1.4.279: update Orca" ]] && ! called worker-show'
hook prompt '{"session_id":"s1"}'
ok "the prompt hook says so"               '[[ $OUT == *"needs Orca 1.4.280"* ]]'
hook stop '{"session_id":"s1"}'
ok "and the stop hook lets the turn end"   '[ -z "$OUT" ]'
run limits
ok "what doesn't need Orca still runs"     '[ $RC = 0 ]'
state version '"1.4.280"'; state no_version true
run list
ok "an unread version is let through"      '[ $RC = 0 ]'
state no_version false
mkdir -p docs; printf '%s\n' '| Feature | Phase | Next |' '|---|---|---|' "| notes | Requirements | $(printf 'x%.0s' {1..400}) |" > docs/status.md
run watch 0.01
ok "watch reports a status cell grown into a log" '[[ $OUT == *"STATUS | notes: its Next cell is 400 characters"* ]]'
run watch 0.01
ok "watch reports it once"                 '[[ $OUT != *STATUS* ]]'
rm -r docs

# watch: stuck screens, usage limits, and what launches do about them
T1=$(home dt-dev-1 terminal)
shows "$T1" "⏺ Reading the plan
  ⎿  API Error: 529 {\"type\":\"error\",\"error\":{\"type\":\"overloaded_error\"}}
❯ "
DEV_TEAM_STUCK_MIN=0 run watch 0.02
ok "watch reports STUCK on an API error"   '[[ $OUT == "STUCK | dt-dev-1 | API Error: 529"* ]] && [[ $OUT == *"peer tell dt-dev-1"* ]]'
shows "$T1" "✻ Retrying… API Error: 529 (esc to interrupt)"
DEV_TEAM_STUCK_MIN=0 DEV_TEAM_STALL_MIN=999 run watch 0.02
ok "a retry in progress is not STUCK"      '[[ $OUT == "nothing after 0.02 min" ]]'
shows "$T1" "  ⎿  There's an issue with the selected model (claude-opus-5-6). It may not exist or you may not have access to it.
❯ "
DEV_TEAM_STUCK_MIN=0 run watch 0.02
ok "watch reports a model the account lacks" '[[ $OUT == "STUCK | dt-dev-1 | There"*"selected model (claude-opus-5-6)"* ]] && [[ $OUT == *"peer switch dt-dev-1"* ]]'
# a reset day that is always ahead: a fixed date expires once the calendar passes it
RESET=$(python3 -c 'import datetime as d; t = d.date.today() + d.timedelta(days=1); print(f"{t:%b} {t.day}")')
shows "$T1" "  ⎿  You've hit your Fable limit · resets $RESET
❯ "
DEV_TEAM_STUCK_MIN=0 run watch 0.02
ok "watch reports LIMIT"                   '[[ $OUT == "LIMIT | dt-dev-1 | hit your Fable limit · resets $RESET"* ]]'
run limits
ok "the limit is recorded"                 '[[ $OUT == "fable"*"resets $RESET"* ]]'
state stage '"settled"'
run dispatch dt-architect principal-engineer "Plan F2"
ok "another model's limit changes nothing" '[ $RC = 0 ] && [[ $OUT != *"out of usage"* ]] && [[ "$(command)" == "claude --model claude-opus-5-6 "* ]]'
shows "$T1" "❯ "; shows "$(home dt-architect terminal)" "hit your Opus 5.6 limit · resets $RESET"
DEV_TEAM_STUCK_MIN=0 run watch 0.02
state stage '"settled"'
run dispatch dt-architect principal-engineer "Plan F3"
ok "team model out: launches on the fallback" '[[ $OUT == *"launching on the fallback, sonnet"* ]] && [ "$(command)" = "claude --model sonnet --effort xhigh$OFF$DENY" ]'
run limits --clear fable
ok "limits --clear removes one"            '[[ $OUT == "cleared: fable" ]] && [[ "$("$PEER" limits)" != *fable* ]]'
python3 - <<'PY'
import json, datetime
y = datetime.date.today() - datetime.timedelta(days=1)
json.dump({"opus": {"text": f"hit your Opus limit · resets {y:%b} {y.day}", "seen": str(y)}}, open(".git/dev-team/limits.json", "w"))
PY
run limits
ok "a limit past its reset day expires"    '[[ $OUT == "no model is out of usage" ]]'
echo '{"opus": {"text": "hit your Opus limit · resets Dec 31", "seen": "2025-12-30"}, "fable": {"text": "hit your Fable limit · resets Jan 3", "seen": "2025-12-30"}}' > .git/dev-team/limits.json
run limits
ok "a limit from last year expires too"    '[[ $OUT == "no model is out of usage" ]]'

# sizes and SIZE: transcripts are found by the home marker, also when homes share a worktree
shows "$T1" "❯ "; state stage '"running"'
D="$T/claude/projects/-wt-feat-a"; mkdir -p "$D"
python3 - "$D" <<'PY'
import json, os, sys, time
d = sys.argv[1]
def write(name, home, tokens, age):
    p = os.path.join(d, name)
    with open(p, "w") as f:
        f.write(json.dumps({"type": "user", "message": {"content": f"[dev-team home {home}]"}}) + "\n")
        f.write(json.dumps({"type": "assistant", "message": {"usage": {"input_tokens": 100, "cache_read_input_tokens": tokens}}}) + "\n")
    os.utime(p, (time.time() - age, time.time() - age))
write("a.jsonl", "dt-dev-1", 5000, 60)
write("b.jsonl", "dt-reviewer", 1000, 0)
PY
python3 -c 'import json;p=".git/dev-team/peers.json";r=json.load(open(p));r["homes"]["dt-dev-1"]["worktree"]=r["homes"]["dt-reviewer"]["worktree"]="/wt/feat-a";json.dump(r,open(p,"w"))'
run sizes
ok "sizes picks each home's transcript"    '[[ $OUT == *"dt-dev-1"*"~5k / 2k  OVER"* ]] && [[ $OUT == *"dt-reviewer"*"~1k / 2k"* ]]'
cp "$D/b.jsonl" "$T/b.keep"
python3 - "$D/b.jsonl" <<'PY'
import json, sys
call = lambda kind, read: {"type": kind, "input_tokens": 2, "cache_read_input_tokens": read}
u = {"input_tokens": 4, "cache_read_input_tokens": 3000, "iterations": [call("message", 1400), call("advisor_message", 0), call("message", 1600)]}
open(sys.argv[1], "a").write(json.dumps({"type": "assistant", "message": {"usage": u}}) + "\n")
PY
run sizes
ok "a turn with an advisor call counts its last model call, not the sum" '[[ $OUT == *"dt-reviewer"*"~1k / 2k" ]]'
mv "$T/b.keep" "$D/b.jsonl"
DEV_TEAM_STALL_MIN=999 run watch 0.02
ok "watch reports SIZE"                    '[[ $OUT == "SIZE | dt-dev-1 | ~5k"* ]]'
DEV_TEAM_STALL_MIN=999 run watch 0.02
ok "SIZE fires once per session"           '[[ $OUT == "nothing after 0.02 min" ]]'
DEV_TEAM_STALL_MIN=0 run watch 0.02
ok "watch reports STALL"                   '[[ $OUT == "STALL | "* ]]'

# working hours: nothing starts on its own outside them; the watch says when they end and start
LATER=$(python3 -c 'import datetime; print((datetime.date.today() + datetime.timedelta(days=2)).strftime("%a"))')
cp CLAUDE.md CLAUDE.open; printf -- '- **Hours: %s 09:00–17:00.**\n' "$LATER" >> CLAUDE.md; cp CLAUDE.md CLAUDE.closed
state stage '"settled"'; state mail '[]'
run dispatch dt-dev-1 senior-developer "T09"
ok "outside working hours, dispatch refuses" '[ $RC = 2 ] && [[ $OUT == *"outside working hours ($LATER 09:00–17:00; open again $LATER 09:00)"*"--owner"* ]] && ! launched'
run dispatch dt-dev-1 senior-developer "T09" --owner
ok "--owner: the Owner's ask runs anyway"  '[ $RC = 0 ] && launched >/dev/null'
state stage '"settled"'
hook prompt '{"session_id":"s1"}'
ok "hook: outside hours, a note"           '[[ $OUT == *"Outside working hours ($LATER 09:00"*"open again $LATER 09:00"* ]]'
hook stop '{"session_id":"s1"}'
ok "hook: the note never sends the turn back" '[[ $OUT != *"Outside working hours"* ]]'
( sleep 1; printf -- '- **Hours: daily 00:00–24:00.**\n' >> CLAUDE.open; cp CLAUDE.open CLAUDE.next; mv CLAUDE.next CLAUDE.md ) &  # in one go: the watch reads it all the time
run watch 0.001
ok "closed: the time limit never wakes the watch, opening does" '[[ $OUT == "OPEN | working hours have started (daily 00:00–24:00)"* ]]'
wait
( sleep 1; cp CLAUDE.closed CLAUDE.next; mv CLAUDE.next CLAUDE.md ) &  # in one go: the watch reads it all the time
run watch 0.2
ok "closing wakes it, saying what to do"   '[[ $OUT == "CLOSED | working hours are over ($LATER 09:00–17:00; open again $LATER 09:00): no peer is working."* ]]'
wait
run wrap-up
ok "wrap-up with nobody working"           '[ $RC = 0 ] && [[ $OUT == "no peer is working" ]]'
grep -v '^- \*\*Hours:' CLAUDE.open > CLAUDE.md; rm CLAUDE.open CLAUDE.closed

# peer tools: rule-breaking tools are left out of a peer's session unless the Runtime line keeps them
cp CLAUDE.md CLAUDE.keep; runtime "Team model: opus. Fallback model: none. Peer tools: all."
state stage '"settled"'
run dispatch dt-dev-1 senior-developer "T10" --owner
ok "Peer tools: all keeps every tool"      '[ $RC = 0 ] && [[ "$(command)" != *disallowedTools* ]]'
state stage '"settled"'
runtime "Team model: opus. Fallback model: none. Advisor: fable."
run dispatch dt-architect principal-engineer "Plan F3" --owner
ok "an Advisor left on the line is off, and said" '[ $RC = 0 ] && [[ "$(command)" == *"$OFF$DENY" ]] && [[ $OUT == *"names an Advisor, which peers no longer use"* ]]'
state stage '"settled"'
grep -E '^- \*\*(Runtime: Orca|Role models)' "$REPO/seeds/orca-recommended.md" > CLAUDE.md
run dispatch dt-architect principal-engineer "Plan F3" --owner
ok "the preset plans at xhigh"             '[ $RC = 0 ] && [[ "$(command)" == "claude --model claude-opus-5-6 --effort xhigh "* ]]'
state stage '"settled"'
run dispatch dt-dev-1 senior-developer "T10" --owner
ok "a developer without a task file gets the strongest" '[ $RC = 0 ] && [[ "$(command)" == "claude --model claude-opus-5-6 --effort xhigh "* ]] && [ "$(home dt-dev-1 once)" = False ] && [[ $OUT == *"names no task file"* ]]'
state stage '"settled"'
runtime "Team model: opus. Fallback model: none. Peer MCP: none."
run dispatch dt-dev-1 senior-developer "T11" --owner
ok "Peer MCP: none launches with no MCP server" '[ $RC = 0 ] && [ "$(command)" = "claude --model sonnet --effort medium$OFF$DENY --strict-mcp-config" ]'
state stage '"settled"'
printf '%s' '{"mcpServers": {"serena": {"command": "serena"}, "rea": {"command": "rea"}}}' > "$T/claude/.claude.json"
runtime "Team model: opus. Fallback model: none. Peer MCP: serena."
run dispatch dt-dev-1 senior-developer "T12" --owner
CFG="$(git rev-parse --path-format=absolute --git-common-dir)/dev-team/peer-mcp.json"
ok "Peer MCP: serena keeps only serena"   '[ $RC = 0 ] && [ "$(command)" = "claude --model sonnet --effort medium$OFF$DENY --strict-mcp-config --mcp-config $CFG" ] && [ "$(python3 -c "import json; print(list(json.load(open(\"$CFG\"))[\"mcpServers\"]))")" = "['"'"'serena'"'"']" ]'
ok "its config is private"                '[ "$(python3 -c "import os, sys; print(oct(os.stat(sys.argv[1]).st_mode & 0o777))" "$CFG")" = 0o600 ]'
state stage '"settled"'
runtime "Team model: opus. Fallback model: none. Peer MCP: serena, Claude Docs."
run dispatch dt-dev-1 senior-developer "T13" --owner
ok "a server it can't find keeps every server" '[ $RC = 0 ] && [[ $OUT == *"Peer MCP: Claude Docs is not in"* ]] && [[ "$(command)" != *mcp-config* ]]'
rm "$T/claude/.claude.json"
state stage '"settled"'
echo '{"autoCompactWindow": 400000}' > "$T/claude/settings.json"
runtime "Team model: opus. Fallback model: none. Peer size limit: 400k."
run sizes
ok "a size limit past auto-compact is flagged" '[[ $OUT == "note: the Peer size limit (400k) is above where Claude Code compacts (~368k"* ]]'
runtime "Team model: opus. Fallback model: none. Peer size limit: 200k."
run sizes
ok "one below it is not"                   '[[ $OUT != *"note:"* ]]'
rm "$T/claude/settings.json"; mv CLAUDE.keep CLAUDE.md

# --- a developer's model and effort, from the task file (workflow/overview.md § Model and effort per task) ---------
mkdir -p "$T/p-task" && cd "$T/p-task" && git init -q && rm -f "$T/orca/state.json"
grep -E '^- \*\*(Runtime: Orca|Role models)' "$REPO/seeds/orca-recommended.md" > CLAUDE.md
F=docs/features/feat/tasks; mkdir -p $F
task() { printf '# %s\n\n- **Files:** `a.py`\n%s\n\n## Acceptance Criteria\nWorks.\n' "$1" "$2" > "$F/$1-x.md"; }
lines() { printf -- '- **Model:** %s\n- **Effort:** %s' "$1" "$2"; }
task T01 "$(lines 'sonnet, the plan gives the interface and the tests' 'medium')"
task T02 "$(lines '`opus`: it has to fit the old parser' 'medium.')"
task T03 "$(lines opus 'xhigh, the merge rule is open')"
task T04 ""
task T05 "$(lines sonnet xhigh)"
task T06 "$(lines gpt-9 huge)"
task T07 "$(lines '<sonnet when ...>' '<medium when ...>')"
task T08 "$(lines fable medium)"
dev()  { state stage '"settled"'; run dispatch dt-dev-1 senior-developer "$@"; }
on()   { [ $RC = 0 ] && [[ "$(command)" == "claude --model $1 --effort $2 "* ]]; }
OPUS=claude-opus-5-6
run dispatch dt-dev-1 senior-developer "Build \`$F/T01-x.md\`." --worktree path:/wt/a
ok "task file: sonnet at medium"           'on sonnet medium && [[ $OUT == *"dt-dev-1: sonnet/medium, from $F/T01-x.md"* ]] && [ "$(home dt-dev-1 once)" = True ]'
run switch
ok "switch leaves the task's model alone"  '[[ $OUT == *"on a model chosen for this one task"* ]]'
state stage '"settled"'
run dispatch --keep dt-dev-1 senior-developer "Fix the findings in docs/features/feat/review.md"
ok "review findings leave a sonnet session" '[ $RC = 2 ] && [[ $OUT == *"dispatch it fresh, without --keep"* ]] && ! called worker-start'
run dispatch --keep dt-dev-1 senior-developer "Open the PR"
ok "other follow-ups keep it"              '[ $RC = 0 ] && ! launched && [ "$(home dt-dev-1 model)" = sonnet ]'
dev "Fix the findings in docs/features/feat/review.md, for $F/T01-x.md"
ok "review findings get the strongest"     'on $OPUS xhigh && [[ $OUT == *"names review.md"* ]] && [ "$(home dt-dev-1 once)" = False ]'
dev "Build $F/T01-x.md. The last session could not explain the failing test." --effort xhigh
ok "a sonnet task raised to xhigh moves to opus" 'on $OPUS xhigh'
dev "Build $F/T01-x.md" --effort low
ok "the task's effort is not lowered"      '[ $RC = 2 ] && ! launched && [[ $OUT == *"this task runs on sonnet/medium, from $F/T01-x.md"* ]]'
dev "Build $F/T02-x.md"
ok "opus: the project's own Opus, at the task's effort" 'on $OPUS medium && [ "$(home dt-dev-1 once)" = effort ]'
sed -i.bak "s/$OPUS/claude-opus-6/" CLAUDE.md; run switch
ok "switch changes its model and keeps its effort" 'called "/model claude-opus-6" && called "/effort medium"'
mv CLAUDE.md.bak CLAUDE.md
dev "Build $F/T02-x.md" --model sonnet
ok "the coordinator can't choose sonnet"   '[ $RC = 2 ] && ! launched && [[ $OUT == *"the Principal Engineer"* ]]'
dev "Build $F/T02-x.md" --model sonnet --owner
ok "the Owner can"                         'on sonnet medium'
dev "Build $F/T03-x.md"
ok "an open task builds at xhigh"          'on $OPUS xhigh'
dev "Build $F/T04-x.md"
ok "a task file without the lines gets the strongest" 'on $OPUS xhigh'
dev "Build $F/T05-x.md"
ok "sonnet is not run at xhigh"            'on $OPUS xhigh && [[ $OUT == *"sonnet is not used at xhigh"* ]]'
dev "Build $F/T06-x.md"
ok "a model or effort that does not exist is said" 'on $OPUS xhigh && [[ $OUT == *"\"gpt-9\", and developers here use $OPUS or sonnet"*"\"huge\", which is not an effort"* ]]'
dev "Build $F/T07-x.md"
ok "the template's own text is not a choice" 'on $OPUS xhigh && [[ $OUT != *"T07-x.md ("* ]]'
dev "Build $F/T08-x.md"
ok "a model the project doesn't list gets the strongest" 'on $OPUS medium && [[ $OUT == *"says \"fable\""* ]]'
dev "Build $F/T01-x.md and $F/T03-x.md"
ok "two task files: the strongest of each" 'on $OPUS xhigh'
dev "Build $F/T09-x.md"
ok "a task file that isn't there gets the strongest" 'on $OPUS xhigh && [[ $OUT == *"T09-x.md (not found from here"* ]]'
dev $F/T01-x.md
ok "the task file itself as the spec"      'on sonnet medium && [[ $OUT == *"from this task file"* ]]'
dev "Build $PWD/$F/T01-x.md"
ok "an absolute path"                      'on sonnet medium'
dev "Build feat/tasks/T01-x.md"
ok "a path from the features folder"       'on sonnet medium'
dev "Read docs/features/feat/plan.md, then build tasks/T01-x.md"
ok "a path from a folder the spec names"   'on sonnet medium'
dev "Build $F/T01-….md, then $F/T01*.md"
ok "a shortened name that fits one file"   'on sonnet medium'
touch $F/T01-y.md; dev "Build $F/T01*.md"; rm $F/T01-y.md
ok "one that fits two gets the strongest"  'on $OPUS xhigh && [[ $OUT == *"not found from here"* ]]'
printf 'Build `tasks/T01-x.md`.\n' > docs/features/feat/spec.md; dev docs/features/feat/spec.md; rm docs/features/feat/spec.md
ok "a path from the spec's own folder"     'on sonnet medium'
git add -A && git -c user.name=t -c user.email=t@t commit -qm x && git branch feat && git rm -qr --cached docs && mv docs "$T/docs-away"
dev "Build $F/T01-x.md" --worktree new-child --name feat-api --base-branch feat
ok "a task file only on the new branch's base" 'on sonnet medium'
mv "$T/docs-away" docs
run dispatch dt-reviewer reviewer "Review $F/T01-x.md" --worktree path:/wt/r
ok "only a developer takes the task's settings" 'on $OPUS xhigh && [[ $OUT != *"from $F"* ]]'
printf '{"sonnet": {"text": "Sonnet limit reached", "seen": "%s"}}' "$(date +%F)" > .git/dev-team/limits.json
dev "Build $F/T01-x.md"
ok "sonnet out of usage: opus" 'on $OPUS medium && [[ $OUT == *"sonnet is out of usage"* ]]'
rm .git/dev-team/limits.json
mine() { grep '^- \*\*Runtime' "$REPO/seeds/orca-recommended.md" > CLAUDE.md; printf -- '- **Role models:** designer: high; senior-developer: %s\n' "$1" >> CLAUDE.md; }
mine "fable, opus"; task T02 "$(lines opus medium)"
dev "Build $F/T02-x.md"
ok "the project's two models: the second by name" 'on opus medium && [ "$(home dt-dev-1 once)" = True ]'
state stage '"settled"'; run dispatch --keep dt-dev-1 senior-developer "Fix the findings in docs/features/feat/review.md"
ok "review findings leave the second one"  '[ $RC = 2 ] && [[ $OUT == *"so fable makes the fix"* ]]'
dev "Build $F/T08-x.md"
ok "the first by name"                     'on fable medium'
dev "Fix the crash on save"
ok "no task file: the first"               'on fable xhigh'
dev "Fix the crash on save" --model opus
ok "the coordinator can't choose the second" '[ $RC = 2 ] && ! launched && [[ $OUT == *"this task runs on fable/xhigh"* ]]'
dev "Build $F/T01-x.md"
ok "sonnet is not one of them"             'on fable medium && [[ $OUT == *"\"sonnet\", and developers here use fable or opus"* ]]'
mine "claude-opus-5-6, claude-opus-5-5"; task T02 "$(lines claude-opus-5-5 medium)"
dev "Build $F/T02-x.md"
ok "two versions of one model, by exact name" 'on claude-opus-5-5 medium'
mine "opus"; dev "Build $F/T01-x.md"
ok "one model: developers always use it"   'on opus medium && [[ $OUT == *"developers here use opus)"* ]]'
mine "high"; dev "Build $F/T01-x.md"
ok "an effort alone keeps both models"     'on sonnet medium'
dev "Fix the crash on save"
ok "and is the effort without a task file" 'on $OPUS high'

# --- a second project: one-task models, re-check after start, stale shells, orphaned and dead sessions -----------
mkdir -p "$T/p2" && cd "$T/p2" && git init -q && rm -f "$T/orca/state.json"
runtime "Team model: opus. Fallback model: sonnet."
run dispatch dt-dev-1 senior-developer "Spike" --worktree path:/wt/a --model haiku
ok "a developer's model is not lowered"    '[ $RC = 2 ] && ! launched && [[ $OUT == *"can only raise"* ]]'
run dispatch dt-dev-1 senior-developer "Spike" --worktree path:/wt/a --model haiku --effort low --owner
ok "unless the Owner asked: one-task model and effort"             '[ $RC = 0 ] && [ "$(command)" = "claude --model haiku --effort low --fallback-model sonnet$OFF$DENY" ] && [ "$(home dt-dev-1 once)" = True ]'
ok "list marks it as this task's"          '[[ $("$PEER" list) == *"haiku/low (this task)"* ]]'
run switch
ok "switch leaves a one-task model alone"  '[[ $OUT == *"dt-dev-1: on a model chosen for this one task"* ]] && ! called "/model"'
state stage '"settled"'
run dispatch --keep dt-dev-1 senior-developer "Fix" --model opus
ok "--keep refuses a one-task model"       '[ $RC = 2 ] && [[ $OUT == *"needs a fresh session"* ]]'
run dispatch dt-dev-1 senior-developer "T02"
ok "the next task is on the team settings" '[ "$(command)" = "claude --model sonnet --effort medium$OFF$DENY" ] && [ "$(home dt-dev-1 once)" = False ]'
state stage '"settled"'; state recheck_fail true
run dispatch dt-dev-1 senior-developer "T03"
ok "a dispatch that fails after ready is caught" '[ $RC = 1 ] && [[ $OUT == *"reported ready, but the dispatch failed"*"already owns an active dispatch"* ]] && [ "$(home dt-dev-1 dispatch)" != None ]'
state recheck_fail false; state stage '"settled"'; state version '"1.4.281"'
run dispatch --keep dt-dev-1 senior-developer "Fix findings"
ok "--keep refuses a shell from an older Orca" '[ $RC = 2 ] && [[ $OUT == *"started under Orca 1.4.280, and Orca is now 1.4.281"* ]] && ! called worker-start'
setreg 'r["homes"]["dt-dev-1"]["orca"] = None'; state start_fail true
run dispatch --keep dt-dev-1 senior-developer "Fix findings"
ok "a keep stuck at readiness says why"    '[ $RC = 1 ] && [[ $OUT == *"may predate the running Orca"* ]]'

state start_fail false; state stage '"settled"'

state orphan_on_close true
run sleep dt-dev-1
ok "a closed terminal Orca lists as orphaned counts as closed" '[[ $OUT == *"dt-dev-1: asleep"* ]] && [[ $OUT != *"did not close"* ]] && [ "$(home dt-dev-1 terminal)" = None ]'

state orphan_on_close false; state close_lag 2
setreg 'r["homes"]["dt-dev-1"].update(terminal="term_x", asleep=False)'; fake 's["terminals"]["term_x"]={"open": True, "path": "/wt/x"}'
run sleep dt-dev-1
ok "a terminal slow to close is waited for"  '[[ $OUT == *"dt-dev-1: asleep"* ]] && [[ $OUT != *"did not close"* ]]'
state close_lag 0; state close_disconnects true
setreg 'r["homes"]["dt-dev-1"].update(terminal="term_y", asleep=False)'; fake 's["terminals"]["term_y"]={"open": True, "path": "/wt/y"}'
run sleep dt-dev-1
ok "a closed terminal Orca still lists, disconnected, counts as closed" '[[ $OUT == *"dt-dev-1: asleep"* ]] && [[ $OUT != *"did not close"* ]]'
state close_disconnects false; state close_drops 1
setreg 'r["homes"]["dt-dev-1"].update(terminal="term_z", asleep=False)'; fake 's["terminals"]["term_z"]={"open": True, "path": "/wt/z"}'
DEV_TEAM_CLOSE_RESEND_SEC=0 run sleep dt-dev-1
ok "a close that was lost is sent again"   '[[ $OUT == *"dt-dev-1: asleep"* ]] && [ "$(grep -c "\"close\", \"--terminal\", \"term_z\"" "$T/orca/calls.log")" = 2 ]'
state close_drops 0
setreg 'r["homes"]["dt-dev-1"].update(terminal="term_peer", asleep=False)'; fake 's["terminals"]["term_peer"]={"open": True, "path": "/wt/p"}'
ORCA_TERMINAL_HANDLE=term_peer run tell dt-reviewer "Shared files" "Agree T20's files"
ok "a peer can't run the coordinator's commands" '[ $RC = 2 ] && [[ $OUT == *"dt-dev-1'"'"'s terminal"*"`ask` the coordinator"*"wakes no one"* ]] && ! called run-use && ! called send'
ORCA_TERMINAL_HANDLE=term_peer run list
ok "a peer can still read the team"        '[ $RC = 0 ] && [[ $OUT == *"dt-dev-1 "* ]]'
setreg 'r["homes"]["dt-dev-1"].update(terminal=None, asleep=True)'
state orphan_on_close false
run dispatch dt-dev-1 senior-developer "T04"
state stage '"settled"'; TD=$(home dt-dev-1 terminal); fake "s['orphaned'] = ['$TD']"
run list
ok "list keeps a live session no tab shows" '[[ $OUT == *"dt-dev-1"*"idle"* ]] && [ "$(home dt-dev-1 terminal)" = "$TD" ]'
run dispatch --keep dt-dev-1 senior-developer "Fix findings"
ok "--keep continues it"                   '[ $RC = 0 ] && ! launched'
state stage '"settled"'
run dispatch dt-dev-1 senior-developer "T04b"
ok "a fresh dispatch closes it first"      '[ $RC = 0 ] && called "\"terminal\", \"close\", \"--terminal\", \"$TD\"" && [ "$(home dt-dev-1 terminal)" != "$TD" ]'
state stage '"settled"'; TD=$(home dt-dev-1 terminal); fake "s['orphaned'] = ['$TD']; s['terminals']['$TD']['dead'] = True"
run list
ok "list clears one that is closed"        '[[ $OUT == *"dt-dev-1"*"asleep"* ]] && [ "$(home dt-dev-1 terminal)" = None ]'
state orphaned '[]'; state no_tab true
run dispatch dt-dev-1 senior-developer "T04c"
ok "a session Orca opens without a tab gets its task" '[ $RC = 0 ] && [[ $OUT == *"dispatched dt-dev-1"* ]] && [ "$(home dt-dev-1 worktree)" = /wt/a ]'
state no_tab false; state stage '"settled"'; state dies_on_start true
run dispatch dt-dev-1 senior-developer "T04d"
NEW=$(fake "print('term_%d' % s['nt'])")
ok "a terminal that is gone at once leaves no stray" '[ $RC = 1 ] && [[ $OUT == *"dispatch again" ]] && called "\"close\", \"--terminal\", \"$NEW\"" && ! called worker-start'
state dies_on_start false
run dispatch dt-dev-1 senior-developer "T05"
state stage '"settled"'
shows "$(home dt-dev-1 terminal)" "✻ Working… (esc to interrupt) · ← 1 agent
Resume this session with:
claude --resume 0f3c
$ "
run dispatch dt-dev-1 senior-developer "T06"
ok "a dead session's last screen is not busy" '[ $RC = 0 ] && [[ $OUT == *"(fresh,"* ]]'
state stage '"settled"'; TT=$(home dt-dev-1 terminal)
shows "$TT" "  2 background shells · ↓ to manage"
# Stand-ins run on python3: macOS hides the environment of system binaries such as /bin/sleep.
# bg <terminal> <command> [dir]: started outside this shell's jobs, in dir (default here).
bg() { (cd "${3:-.}" && ORCA_TERMINAL_HANDLE=$1 sh -c "$2 >/dev/null 2>&1 & echo \$!"); }
mkdir -p "$T/wt1" "$T/service"; setreg "r['homes']['dt-dev-1']['worktree'] = '$T/wt1'"
M=$(bg "$TT" "python3 -c 'import time; time.sleep(60)' fake-mcp-server" "$T/wt1")
V=$(bg "$TT" "python3 -c 'import time; time.sleep(60)' vite-dev" "$T/wt1")
W=$(bg "$TT" "python3 -c 'import time; time.sleep(60)' $T/wt1/node_modules/.bin/watcher" "$T/service")
S=$(bg "$TT" "python3 -c 'import time; time.sleep(60)' desktop-mcp-backend" "$T/service")
sleep 1
run dispatch dt-dev-1 senior-developer "T07"
ok "no Claude process in it: not busy"     '[ $RC = 0 ]'
ok "MCP servers it left are stopped"       '[[ $OUT == *"stopped 1 MCP server process(es)"*"fake-mcp-server"* ]] && ! kill -0 $M 2>/dev/null'
ok "anything else it left is named"        '[[ $OUT == *"still running from its closed session"*"vite-dev"* ]] && kill -0 $V'
ok "a process naming the worktree is named" '[[ $OUT == *"watcher"* ]] && kill -0 $W'
ok "a service run from elsewhere is left alone" '[[ $OUT != *"desktop-mcp-backend"* ]] && kill -0 $S'
kill $V $W $S
state stage '"settled"'; TT=$(home dt-dev-1 terminal)
shows "$TT" "✻ Working… (esc to interrupt)"
mkdir -p "$T/standin"; printf '#!/usr/bin/env python3\nimport time; time.sleep(60)\n' > "$T/standin/claude"; chmod +x "$T/standin/claude"
C=$(bg "$TT" "$T/standin/claude")
sleep 1
run dispatch dt-dev-1 senior-developer "T08"
ok "a live Claude mid-turn is busy"        '[ $RC = 2 ] && [[ $OUT == *"is busy"* ]]'
kill $C
shows "$TT" "✻ Pondering… (1m 12s · ↑ 1.2k tokens)"
run dispatch dt-dev-1 senior-developer "T08"
ok "the working line is busy"              '[ $RC = 2 ] && [[ $OUT == *"Pondering… (1m 12s"* ]]'
shows "$TT" "❯ 
  ⏵⏵ accept edits on · ← 1 agent · 1 monitor"
run sleep dt-dev-1
ok "a monitor beside '← 1 agent' is busy"   '[[ $OUT == *"is busy ('"'"'1 monitor'"'"'"* ]] && [ "$(home dt-dev-1 terminal)" = "$TT" ]'
shows "$TT" "❯ 
  ⏵⏵ accept edits on · ← 1 agent"
run sleep dt-dev-1
ok "an idle prompt's '← 1 agent' is not busy" '[[ $OUT == "dt-dev-1: asleep" ]]'
run dispatch dt-dev-1 senior-developer "T08"
state stage '"settled"'; shows "$(home dt-dev-1 terminal)" "❯ "
runtime "Team model: opus. Fallback model: sonnet. Session caches: \`.cache/mcp-*\`, \`../outside\`."
mkdir -p "$T/wt2/.cache/mcp-browser" "$T/outside"
run dispatch dt-dev-2 senior-developer "T09" --worktree "path:$T/wt2"
state stage '"settled"'
run sleep dt-dev-2
ok "session caches cleared, inside the worktree only" '[[ $OUT == *"cleared $T/wt2/.cache/mcp-browser"* ]] && [ ! -e "$T/wt2/.cache/mcp-browser" ] && [ -d "$T/outside" ]'

# adopt: a terminal started outside peer becomes a home
fake 's["terminals"]["term_99"] = {"open": True, "path": "/wt/hand"}'
run adopt dt-dev-3 senior-developer term_99
ok "adopt makes a home of an open terminal" '[ $RC = 0 ] && [ "$(home dt-dev-3 worktree)" = /wt/hand ]'
run adopt dt-dev-4 senior-developer term_404
ok "adopt refuses a terminal that is not open" '[ $RC = 2 ]'
run dispatch dt-dev-3 senior-developer "T10"
ok "its next dispatch closes that terminal" '[ $RC = 0 ] && called "\"terminal\", \"close\", \"--terminal\", \"term_99\"" && launched | grep -q "path:/wt/hand"'

# a remote Orca server
state stage '"settled"'
run dispatch dt-dev-r senior-developer "Remote T1" --on gpu-box --worktree current
ok "remote: current is refused"            '[ $RC = 2 ] && [[ $OUT == *"ambiguous"* ]]'
run dispatch dt-dev-r senior-developer "Remote T1" --on gpu-box --worktree new-top-level --name feat-r
ok "remote: new-top-level needs --repo"    '[ $RC = 2 ] && [[ $OUT == *"needs --repo and --name"* ]]'
run dispatch dt-dev-r senior-developer "Remote T1" --on gpu-box --worktree new-top-level --repo name:app --name feat-r --model opus
ok "remote: Orca starts it, model and effort pinned" '[ $RC = 0 ] && ! launched && start_args | grep -q "\"--on\", \"gpu-box\", \"--agent\", \"claude\", \"--model\", \"opus\", \"--effort\", \"medium\", \"--worktree\", \"new-top-level\", \"--repo\", \"name:app\", \"--name\", \"feat-r\""'
ok "remote: what a launch there cannot take is said" '[[ $OUT == *"on gpu-box a launch takes only the model and effort"* ]]'
ok "remote: home keeps server, terminal, selector" '[ "$(home dt-dev-r env)" = gpu-box ] && [[ $(home dt-dev-r terminal) == rterm_* ]] && [ "$(home dt-dev-r worktree_sel)" = "id:repo1::/remote/feat-r" ]'
run tell dt-dev-r "Go" "Yes"
ok "remote: tell goes by the same mail"    '[[ $OUT == "sent; Orca wakes dt-dev-r to read it" ]] && called "\"--to\", \"dispatch:$(home dt-dev-r dispatch)\""'
shows "$(home dt-dev-r terminal)" "  ⎿  API Error: 500 internal
❯ "
DEV_TEAM_STUCK_MIN=0 run watch 0.02
ok "remote: watch reads its screen there"  '[[ $OUT == "STUCK | dt-dev-r"* ]] && called "\"--screen\", \"--environment\", \"gpu-box\""'
mkdir -p docs/standards; touch docs/standards/checkins.md
hook stop '{"session_id":"x"}'
ok "remote: in flight for the guard hook"  '[[ $OUT == *"in flight ("*"dt-dev-r"* ]]'
rm -r docs
state stage '"settled"'; RT=$(home dt-dev-r terminal)
run dispatch dt-dev-r senior-developer "Remote T2"
ok "remote: fresh closes there, relaunches in its worktree" '[ $RC = 0 ] && called "\"close\", \"--terminal\", \"$RT\", \"--environment\", \"gpu-box\"" && start_args | grep -q "\"--worktree\", \"id:repo1::/remote/feat-r\""'
state stage '"settled"'
run dispatch --keep dt-dev-r senior-developer "Fix"
ok "remote: --keep is refused"             '[ $RC = 2 ] && [[ $OUT == *"takes each task fresh"* ]]'
run sizes
ok "remote: no local transcript"           '[[ $OUT == *"dt-dev-r"*"on gpu-box: no local transcript"* ]]'

# PRs: owners, CI and conflict alerts, PR changes with the Owner board on, sweep
cat > "$T/prs.json" <<'EOF'
{"acme/app#12": {"state": "OPEN", "isDraft": true, "mergeable": "MERGEABLE", "statusCheckRollup": [{"name": "unit", "conclusion": "SUCCESS"}]},
 "acme/mobile#7": {"state": "OPEN", "isDraft": false, "mergeable": "MERGEABLE", "statusCheckRollup": []},
 "acme/app#30": {"state": "OPEN", "isDraft": false, "mergeable": "CONFLICTING", "statusCheckRollup": []},
 "mine": [12, 30]}
EOF
run pr dt-dev-1 12 https://github.com/acme/mobile/pull/7
ok "pr records the owner"                  '[[ $OUT == "dt-dev-1 owns #12, mobile#7" ]]'
DEV_TEAM_STALL_MIN=999 run watch 0.02
ok "a first look only records the PR"      '[[ $OUT == "nothing after 0.02 min" ]] && [ "$(reg "r[\"prs\"][\"acme/app#12\"][\"draft\"]")" = True ]'
prs 's["acme/app#12"]["statusCheckRollup"] = [{"name": "unit", "conclusion": "FAILURE"}]'
DEV_TEAM_STALL_MIN=999 run watch 0.02
ok "a failing check on an idle owner's PR" '[[ $OUT == "CI | #12 | dt-dev-1 | failed: unit: route it to dt-dev-1"* ]]'
DEV_TEAM_STALL_MIN=999 run watch 0.02
ok "the same failure wakes it once"        '[[ $OUT == "nothing after 0.02 min" ]]'
state stage '"running"'; prs 's["acme/app#12"]["statusCheckRollup"].append({"name": "lint", "conclusion": "FAILURE"})'
DEV_TEAM_STALL_MIN=999 run watch 0.02
ok "not while its owner is working"        '[[ $OUT == "nothing after 0.02 min" ]]'
state stage '"settled"'
DEV_TEAM_STALL_MIN=999 run watch 0.02
ok "once the owner is idle"                '[[ $OUT == "CI | #12 | dt-dev-1 | failed: lint"* ]]'
prs 's["acme/mobile#7"]["mergeable"] = "CONFLICTING"'
DEV_TEAM_STALL_MIN=999 run watch 0.02
ok "a merge conflict wakes it"             '[[ $OUT == "CONFLICT | mobile#7 | dt-dev-1 | merge conflict"* ]]'
printf -- '- **Owner board:** https://claude.ai/artifact/x\n' >> CLAUDE.md
prs 's["acme/app#12"]["isDraft"] = False; s["acme/mobile#7"]["state"] = "MERGED"'
DEV_TEAM_STALL_MIN=999 run watch 0.02
ok "board on: ready and merged wake it"    '[[ $OUT == *"PR | #12 | dt-dev-1 | marked ready"* ]] && [[ $OUT == *"PR | mobile#7 | dt-dev-1 | merged"* ]]'
mail worker_done msg_9 "$(home dt-dev-3 terminal)" "Done" "Opened https://github.com/acme/app/pull/31"
run pending
ok "a PR link in a report records its owner" '[ "$(reg "r[\"prs\"][\"acme/app#31\"][\"home\"]")" = dt-dev-3 ]'
mail worker_done msg_10 "$(home dt-dev-3 terminal)" "Done" "Opened https://github.com/acme/app/pull/32"
hook prompt '{"session_id":"x"}'
ok "so does one the hook shows"            '[ "$(reg "r[\"prs\"][\"acme/app#32\"][\"home\"]")" = dt-dev-3 ]'
run ack msg_10; state mail '[]'
run prs --sweep
ok "sweep: failing and conflicting PRs, owners" '[ $RC = 1 ] && [[ $OUT == *"#12"*"dt-dev-1"*"failing: lint, unit"* ]] && [[ $OUT == *"#30"*"?"*"merge conflict"* ]]'
prs 's["acme/mobile#9"] = {"state": "OPEN", "isDraft": False, "mergeable": "MERGEABLE", "statusCheckRollup": []}'
run pr dt-dev-1 https://github.com/acme/mobile/pull/9
mkdir -p docs; printf '%s\n' '| Feature | Next |' '|---|---|' '| f | merge PR #12 once green |' '| g | held: mobile #9 waits on a decision |' > docs/status.md
run prs --sweep
ok "sweep: an open PR no status row names" '[ $RC = 1 ] && [[ $OUT == *"#30"*"no row in status.md names it"* ]] && [ "$(grep -c "no row" <<< "$OUT")" = 1 ]'
rm -r docs; run pr --drop https://github.com/acme/mobile/pull/9

# the Owner board: stamp, guard, drift after a watch, peers rows
mkdir -p docs; echo "| f | Implementation |" > docs/status.md
hook prompt '{"session_id":"x"}'
ok "board guard: no stamp yet"             '[[ $OUT == *"no board write recorded yet: update the board, then"*"peer board-stamp"* ]]'
mkdir -p "$T/rows"
run board-stamp --rows "$T/rows"
hook stop '{"session_id":"x"}'
ok "board guard: quiet once stamped"       '[ -z "$OUT" ]'
echo "| g | Review |" >> docs/status.md
hook stop '{"session_id":"x"}'
ok "board guard: a status change blocks the stop" '[[ $OUT == *"block"*"status changed since the last board write: update the board, then"* ]]'
hook prompt '{"session_id":"x"}'
ok "board guard: the prompt hears it too"  '[[ $OUT == *"additionalContext"*"status changed since the last board write"* ]]'
CLAUDE_CODE_ARTIFACT=0 hook stop '{"session_id":"x"}'
ok "board guard: quiet where the Artifact tool is off (an Orca chat)" '[[ $OUT != *"board write"* ]]'
ORCA_TERMINAL_HANDLE=$(home dt-dev-3 terminal) hook stop '{"session_id":"p"}'
ok "board guard: not in a peer's session"  '[ -z "$OUT" ]'
printf '%s' '{"data": {"pr": 7, "repo": "acme/mobile", "state": "review"}}' > "$T/rows/r1.json"
run board-stamp
DEV_TEAM_STALL_MIN=999 run watch 0.02
ok "watch reports drift on the listed rows" '[[ $OUT == *"BOARD | r1: board says review, should be done (PR merged)"* ]]'
DEV_TEAM_STALL_MIN=999 run watch 0.02
ok "the same drift wakes it once"          '[[ $OUT != *"BOARD | r1"* ]]'
run board-stamp --rows "$T/rows"
DEV_TEAM_STALL_MIN=999 run watch 0.02
ok "a new snapshot reports drift afresh"   '[[ $OUT == *"BOARD | r1"* ]]'
run list --board-json "$T/bj"
ok "board json: one peers row per home"    'python3 -c "import json,sys;d=json.load(open(sys.argv[1]));sys.exit(not (d[\"name\"]==sys.argv[2] and d[\"role\"]==\"senior-developer\" and d[\"doing\"].startswith(\"Idle · last: \") and d[\"order\"]==1))" "$T/bj/peers/dt-dev-1.json" "$(home dt-dev-1 name)"'
ok "board json: a sleeping home says so"   'grep -q "\"doing\": \"Asleep · last: T09\"" "$T/bj/peers/dt-dev-2.json"'
ok "board json: every home has its own name" '[ "$(reg "len({h[\"name\"] for h in r[\"homes\"].values()}) == len(r[\"homes\"])")" = True ]'

# team: the homes Team setup names, made now or by their first dispatch, each with a name
mkdir -p "$T/p4" && cd "$T/p4" && git init -q
printf -- '- **Runtime: Orca.** Roles run as Orca peers. Team model: opus. Fallback model: none.\n## Team setup\n- **Homes.** `dt-product`, `dt-reviewer`, `dt-dev-1` to `dt-dev-3` (size medium), each in its own worktree named after the home.\n' > CLAUDE.md
run team --create
ok "team --create makes every named home"  '[ $RC = 0 ] && [ "$(reg "sorted(r[\"homes\"])")" = "['"'"'dt-dev-1'"'"', '"'"'dt-dev-2'"'"', '"'"'dt-dev-3'"'"', '"'"'dt-product'"'"', '"'"'dt-reviewer'"'"']" ]'
ok "worktrees only, top level, no session" 'called "\"worktree\", \"create\", \"--name\", \"dt-dev-3\", \"--no-parent\"" && ! launched && [ "$(home dt-dev-3 asleep)" = True ]'
ok "roles from the home names"             '[ "$(home dt-product role) $(home dt-dev-2 role)" = "product-manager senior-developer" ]'
ok "each worktree shows its name and role" 'called "\"--display-name\", \"$(home dt-product name) · product manager\""'
run team --create
ok "team --create again makes nothing"     '[ $RC = 0 ] && ! called "\"worktree\", \"create\""'
run dispatch dt-dev-2 senior-developer "Implement T02" --worktree new-top-level --name dt-dev-2
ok "first dispatch reuses the made worktree" '[ $RC = 0 ] && ! called "\"worktree\", \"create\"" && launched | grep -q "\"path:/wt/dt-dev-2\""'
# a home first set up somewhere else, the main checkout say, moves to a worktree of its own when a dispatch names one
setreg "r['homes']['dt-reviewer'].update(worktree='$PWD', own=None, labelled=None)"
run team --create
ok "team --create says how to move it"     '[ $RC = 0 ] && ! called "\"worktree\", \"create\"" && [[ $OUT == *"dt-reviewer: stays in "*"--worktree new-top-level --name dt-reviewer"* ]]'
state taken '["dt-reviewer", "dt-product"]'
run dispatch dt-reviewer reviewer "Review PR 1" --worktree new-top-level --name dt-reviewer
ok "a dispatch moves it, whatever name Orca gives" '[ $RC = 0 ] && launched | grep -q "\"path:/wt/dt-reviewer-2\"" && [ "$(home dt-reviewer worktree)" = /wt/dt-reviewer-2 ]'
ok "and the new worktree shows its name"   'called "\"path:/wt/dt-reviewer-2\", \"--display-name\""'
state stage '"settled"'
run dispatch dt-reviewer reviewer "Review PR 2" --worktree new-top-level --name dt-reviewer
ok "the next one reuses it"                '[ $RC = 0 ] && ! called "\"worktree\", \"create\"" && launched | grep -q "\"path:/wt/dt-reviewer-2\""'
mkdir -p "$T/own/dt-reviewer-2" && setreg "r['homes']['dt-reviewer'].update(worktree='$T/own/dt-reviewer-2', own='$T/own/dt-reviewer-2')"
state stage '"settled"'
run dispatch dt-reviewer reviewer "Check the main checkout" --worktree "path:$PWD"
state stage '"settled"'
run dispatch dt-reviewer reviewer "Review PR 3" --worktree new-top-level --name dt-reviewer
ok "after a task elsewhere it goes back to its own" '[ $RC = 0 ] && ! called "\"worktree\", \"create\"" && launched | grep -q "\"path:$T/own/dt-reviewer-2\""'
state stage '"settled"'; state dies_on_start true
setreg 'r["homes"].pop("dt-product")'
run dispatch dt-product product-manager "Intake" --worktree new-top-level --name dt-product
ok "a failed launch keeps the worktree it made" '[ $RC = 1 ] && [[ $OUT == *"without --worktree" ]] && [ "$(home dt-product worktree) $(home dt-product asleep)" = "/wt/dt-product-2 True" ]'
state dies_on_start false; state taken '[]'
run dispatch dt-product product-manager "Intake"
ok "and the retry uses it"                 '[ $RC = 0 ] && ! called "\"worktree\", \"create\"" && launched | grep -q "\"path:/wt/dt-product-2\""'
run team --rename dt-dev-2 Sandra
ok "rename: the new name, on the worktree too" '[ "$(home dt-dev-2 name)" = Sandra ] && called "\"--display-name\", \"Sandra · developer\""'
run team --rename dt-dev-2 "two words"
ok "rename refuses what isn't one name"    '[ $RC = 2 ]'
run team
ok "team lists who is who"                 '[[ $OUT == *"dt-dev-2       Sandra · developer"* ]]'
printf -- '- **Runtime: Orca.** Roles run as Orca peers.\n' > CLAUDE.md
run team --create
ok "no Homes rule: team --create refuses"  '[ $RC = 2 ] && [[ $OUT == *"no Team setup"* ]]'

# a document role's own worktree moves to the latest default branch before each task (orca-recommended § Roles and git)
G="git -c user.name=t -c user.email=t@t"
mkdir -p "$T/p5" && cd "$T/p5" && git init -q -b main && $G commit -q --allow-empty -m one
git init -q --bare "$T/p5-origin.git" && git remote add origin "$T/p5-origin.git" && git push -q -u origin main 2>/dev/null
git remote set-head origin main
git worktree add -q --detach "$T/p5-wt/dt-product" && git worktree add -q --detach "$T/p5-wt/dt-dev-1"
printf -- '- **Runtime: Orca.** Roles run as Orca peers. Team model: opus. Fallback model: none.\n' > CLAUDE.md
mkdir -p .git/dev-team && printf '{"run": "run_0a1b2c", "homes": {"dt-product": {"role": "product-manager", "worktree": "%s", "terminal": null, "asleep": true, "env": null, "name": "Ada"}, "dt-dev-1": {"role": "senior-developer", "worktree": "%s", "terminal": null, "asleep": true, "env": null, "name": "Bob"}}}\n' "$T/p5-wt/dt-product" "$T/p5-wt/dt-dev-1" > .git/dev-team/peers.json
$G commit -q --allow-empty -m two && git push -q origin main 2>/dev/null
tip() { git rev-parse --short origin/main; }
at()  { git -C "$T/p5-wt/$1" rev-parse --short HEAD; }
run dispatch dt-product product-manager "Write the PRD"
ok "a document role's worktree moves to the latest main" '[ $RC = 0 ] && [ "$(at dt-product)" = "$(tip)" ] && [[ $OUT == *"moved to the latest origin/main"* ]]'
run dispatch dt-dev-1 senior-developer "Implement T01"
ok "a developer's worktree is left where it is"           '[ $RC = 0 ] && [ "$(at dt-dev-1)" != "$(tip)" ]'
setreg 'r["homes"]["dt-product"].update(terminal=None, asleep=True, dispatch=None)'
$G commit -q --allow-empty -m three && git push -q origin main 2>/dev/null && touch "$T/p5-wt/dt-product/notes.md"
run dispatch dt-product product-manager "Revise the PRD"
ok "uncommitted changes: it stays, and says why"         '[ $RC = 0 ] && [ "$(at dt-product)" != "$(tip)" ] && [[ $OUT == *"uncommitted changes"* ]]'
rm "$T/p5-wt/dt-product/notes.md" && git -C "$T/p5-wt/dt-product" -c user.name=t -c user.email=t@t commit -q --allow-empty -m local
setreg 'r["homes"]["dt-product"].update(terminal=None, asleep=True, dispatch=None)'
run dispatch dt-product product-manager "Revise the PRD again"
ok "a commit on no remote branch: it stays"              '[ $RC = 0 ] && [ "$(at dt-product)" != "$(tip)" ] && [[ $OUT == *"on no remote branch"* ]]'

# a document role set up in the main checkout: the Owner's branch there is never moved
echo CLAUDE.md >> .git/info/exclude  # a clean checkout, which a move would not skip
git checkout -q -b owners-work HEAD~1
setreg "r['homes']['dt-designer'] = {'role': 'designer', 'worktree': '$T/p5', 'terminal': None, 'asleep': True, 'env': None, 'name': 'Ida'}"
run dispatch dt-designer designer "Design the form"
ok "the main checkout stays on its branch"               '[ $RC = 0 ] && [ "$(git symbolic-ref --short HEAD)" = owners-work ] && [[ $OUT != *"moved to the latest"* ]]'
git checkout -q main

# a reviewer's worktree also starts each task on the latest main (a detached PR head carries its older CLAUDE.md)
git worktree add -q --detach "$T/p5-wt/dt-reviewer" HEAD~1
setreg 'r["homes"]["dt-reviewer"] = {"role": "reviewer", "worktree": "'"$T/p5-wt/dt-reviewer"'", "terminal": None, "asleep": True, "env": None, "name": "Uma"}'
run dispatch dt-reviewer reviewer "Review PR #3"
ok "a reviewer's worktree moves to the latest main"     '[ $RC = 0 ] && [ "$(at dt-reviewer)" = "$(tip)" ]'

# a home's own plugin install record follows the main checkout's (Claude Code keeps one per path)
mkdir -p "$T/claude/plugins" "$T/cache/new" "$T/cache/old"
rec() { printf '{"version": 2, "plugins": {"dev-team@dev-team": [{"scope": "local", "projectPath": "%s", "installPath": "%s/cache/new", "version": "new1"}, {"scope": "local", "projectPath": "%s", "installPath": "%s/cache/old", "version": "old1"}], "other@x": [{"scope": "local", "projectPath": "%s", "installPath": "/o", "version": "o"}]}}\n' "$T/p5" "$T" "$T/p5-wt/dt-dev-1" "$T" "$T/p5-wt/dt-dev-1" > "$T/claude/plugins/installed_plugins.json"; }
inst() { python3 -c 'import json,sys;d=json.load(open(sys.argv[1]))["plugins"];print(d[sys.argv[2]][int(sys.argv[3])]["version"])' "$T/claude/plugins/installed_plugins.json" "$1" "$2"; }
rec; setreg 'r["homes"]["dt-dev-1"].update(terminal=None, asleep=True, dispatch=None)'
run dispatch dt-dev-1 senior-developer "Implement T02"
ok "a home on an old plugin moves to the main checkout's" '[ $RC = 0 ] && [ "$(inst dev-team@dev-team 1)" = new1 ] && [[ $OUT == *"plugin moved from old1 to"*"new1"* ]]'
ok "other plugins' records are left alone"               '[ "$(inst other@x 0)" = o ]'
setreg 'r["homes"]["dt-dev-1"].update(terminal=None, asleep=True, dispatch=None)'
run dispatch dt-dev-1 senior-developer "Implement T03"
ok "a home already current: nothing to say"              '[ $RC = 0 ] && [[ $OUT != *"plugin moved"* ]]'
rm -rf "$T/claude/plugins"

mkdir -p "$T/p3/docs" && cd "$T/p3" && git init -q && echo x > docs/status.md
printf -- '- **Owner board:** https://claude.ai/artifact/x\n' > CLAUDE.md
OUT=$(echo '{}' | CLAUDE_PROJECT_DIR="$T/p3" CLAUDE_PLUGIN_ROOT="$REPO" "$REPO/hooks/coordinator.sh" stop)
ok "board guard without Orca, via the hook script" '[[ $OUT == *"block"*"no board write recorded yet"* ]]'
rm CLAUDE.md; OUT=$(echo '{}' | CLAUDE_PROJECT_DIR="$T/p3" CLAUDE_PLUGIN_ROOT="$REPO" "$REPO/hooks/coordinator.sh" stop)
ok "no board, no peers: the hook script is silent" '[ -z "$OUT" ]'

# without Python 3.9+, the guard hook stays quiet and SessionStart says why, once per session
mkdir -p "$T/nopy" && printf '#!/bin/sh\necho "python3: not found" >&2; exit 127\n' > "$T/nopy/python3" && chmod +x "$T/nopy/python3"
start() { CLAUDE_PROJECT_DIR="$T/p3" CLAUDE_PLUGIN_ROOT="$REPO" "$REPO/hooks/session-start.sh" 2>&1; }
printf -- '- **Owner board:** https://claude.ai/artifact/x\n' > CLAUDE.md
OUT=$(echo '{}' | PATH="$T/nopy:$PATH" CLAUDE_PROJECT_DIR="$T/p3" CLAUDE_PLUGIN_ROOT="$REPO" "$REPO/hooks/coordinator.sh" stop 2>&1); RC=$?
ok "no python3: the guard hook is silent"   '[ -z "$OUT" ] && [ $RC = 0 ]'
OUT=$(PATH="$T/nopy:$PATH" start)
ok "no python3: session start says so"      '[[ $OUT == *"need Python 3.9 or newer"* ]]'
OUT=$(start)
ok "with python3: session start doesn't"    '[[ $OUT != *Python* ]]'
ok "the Artifact tool on: no board warning" '[[ $OUT != *"Artifact tool"* ]]'
OUT=$(CLAUDE_CODE_ARTIFACT=0 start)
ok "an Orca chat without the Artifact tool: session start names the setting" '[[ $OUT == *"can'"'"'t write the board"*"Claude'"'"'s Artifact tool"* ]]'
rm CLAUDE.md; OUT=$(PATH="$T/nopy:$PATH" start)
ok "no board, Orca or check-ins: no warning" '[[ $OUT != *Python* ]]'

exit $fail
