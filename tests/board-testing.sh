#!/bin/bash
# Tests for the Owner board's Testing page: bin/board test, as the coordinator, as a peer that plays a part in a round, and as the
# Owner on the page (tests/board-project.py has the made-up test, t5, and a rematch, t6). Run: tests/board-testing.sh
cd "$(dirname "$0")/.." || exit 1
. tests/board-helpers.bash
python3 tests/board-project.py "$T/acme" || exit 1
cd "$T/acme" || exit 1
export FAKE_ORCA_DIR="$T/acme/.orca" ORCA_AGENT_SESSION_ID=chat-1 ORCA_STRUCTURED_SESSION=1 CLAUDE_CODE_SESSION_ID=s-coord
STATE=.git/dev-team/board-page.json
try()  { OUT=$(printf '%s' "$1" | "$BOARD" test 2>&1); RC=$?; }
# play <test> <kind> [round] [more JSON]: a step the Owner takes. in_test <test> <expression on t>, state <expression on d>.
play() { act "$(python3 -c 'import json,sys;t,k,r,m=sys.argv[1:5];print(json.dumps({"test":t,"kind":k,**({"round":r} if r else {}),**json.loads(m or "{}")}))' "$1" "$2" "$3" "$4")"; }
state() { python3 -c 'import json,sys;d=json.load(open(sys.argv[1]));print(eval(sys.argv[2]))' "$STATE" "$1"; }
in_test() { python3 -c 'import json,sys;d=json.load(open(sys.argv[1]));t=next(t for t in d["tests"] if t["id"]==sys.argv[2]);print(eval(sys.argv[3]))' "$STATE" "$1" "$2"; }
edit() { python3 -c 'import json,sys;p=sys.argv[1];d=json.load(open(p));exec(sys.argv[2]);json.dump(d,open(p,"w"))' "$STATE" "$1"; }
as_peer() { OUT=$(export ORCA_TERMINAL_HANDLE=term_dt-reviewer-2; unset ORCA_AGENT_SESSION_ID ORCA_STRUCTURED_SESSION CLAUDE_CODE_SESSION_ID; "$BOARD" "$@" 2>&1); RC=$?; }
# waits <file>: the peer's wait, in the background, and not before it has begun. ended: once it is over.
waits() { (export ORCA_TERMINAL_HANDLE=term_dt-reviewer-2; unset ORCA_AGENT_SESSION_ID ORCA_STRUCTURED_SESSION CLAUDE_CODE_SESSION_ID; exec "$BOARD" test t5 wait > "$1" 2>&1) & W=$!
          for _ in $(seq 50); do [ "$(in_test t5 '(t["waiter"] or {}).get("pid")')" = "$W" ] && return; sleep 0.1; done; }
ended() { wait "$W"; OUT=$(cat "$1"); }
sent() { grep -c '"agent", "send"' "$FAKE_ORCA_DIR/calls.log" 2>/dev/null; }
R1="Write an invoice with no signal" R2="Turn the signal back on" R3="Hands off: Ines changes your draft" R4="Change it in two places at once" R5="Close the app halfway"

# --- putting one up -------------------------------------------------------------------------------------------------
ONE='{"title": "The new sound", "about": "You listen to it once.", "minutes": 2, "rounds": [{"title": "Listen", "steps": ["Press Play."], "watch": ["Do you hear it?"]}]}'
try "$ONE"; ok "the Owner alone: the result comes back" '[ $RC = 0 ] && [[ $OUT == "t7 is under Testing on the board. The Owner plays it alone"* ]]'
try "${ONE/once/twice}"; ok "the same title: put again"  '[[ $OUT == "t7 is under Testing on the board (updated)."* ]] && [ "$(in_test t7 "t[\"about\"]")" = "You listen to it twice." ]'
run done t7; ok "taken off"                              '[ "$OUT" = "t7 done" ] && [ "$(json "[t[\"id\"] for t in v[\"tests\"]]")" = "['"'t5', 't6'"']" ]'
r() { echo "{\"title\": \"T\", \"about\": \"a\", \"minutes\": 2, \"rounds\": [$1]}"; }
for bad in '{"title": "T", "about": "a", "minutes": 2}|one to twelve' '{"title": "T", "about": "a", "rounds": [{"title": "R", "steps": "s", "watch": "w?"}]}|"minutes" is missing' \
           "$(r '{"title": "R", "steps": "s"}')|one to three things to watch for" "$(r '{"title": "R", "steps": "s", "watch": "w? | N | Only one"}')|two to four answers" \
           "$(r '{"title": "R", "steps": "s", "watch": "w?"}, {"title": "R", "steps": "s", "watch": "w?"}')|the same title" "$(r '{"title": "R", "watch": "w?"}')|one to six steps" \
           "$(r '{"title": "R", "steps": "s", "watch": "w?", "score": 3}')|unknown field: score" "$(r '"R"')|is an object" '{"rematch": "b99"}|no bug b99' '{"title": "T"}|"about" is missing'; do
  try "${bad%|*}"; ok "refuses: ${bad##*|}"              '[ $RC = 2 ] && [[ $OUT == *"${bad##*|}"* ]]'
done
for bad in '{"press": "Ring", "seconds": 5}|"team" is missing' '{"press": "I am ready", "team": "x"}|name the button after what happens' '{"press": "Ring", "team": "x", "seconds": 0}|"seconds" is how long' '{"press": "Ring", "team": "x", "once": 1}|unknown field: once'; do
  R='{"title": "R", "watch": "w?", "steps": ['${bad%|*}']}'; try "$(r "$R")"; ok "refuses a button: ${bad##*|}" '[ $RC = 2 ] && [[ $OUT == *"${bad##*|}"* ]]'
done
try "$(r '{"title": "R", "steps": "s", "team": "x", "watch": "w?"}')"; ok "refuses the old way, and shows the new" '[ $RC = 2 ] && [[ $OUT == *"goes in the step that sets it off: {\"press\": "* ]]'
LINK='{"title": "T", "about": "a", "minutes": 1, "open": "The app = http://acme.localhost:9/x", "rounds": [{"title": "R", "steps": "STEP", "watch": "w?"}]}'
try "${LINK/STEP/Open it.}"; ok "refuses a link no step names" '[ $RC = 2 ] && [[ $OUT == *"no step names The app."* ]]'
try "${LINK/STEP/Open “the app”.}"; ok "says a link isn't up yet" '[ $RC = 0 ] && [[ $OUT == *"The app doesn'"'"'t answer yet: the page says \"not up yet\" until it does."*"so never write them there."* ]]'
ID=${OUT%% *}; ok "the page knows it too"                '[ "$(json "[o[\"up\"] for t in v[\"tests\"] for o in t[\"open\"]]")" = "[True, False]" ]'; run done "$ID"
UP=$(python3 - "$BOARD" <<'PY'
import importlib.machinery, importlib.util, socket, sys, threading
l = importlib.machinery.SourceFileLoader("b", sys.argv[1]); m = importlib.util.module_from_spec(importlib.util.spec_from_loader("b", l)); l.exec_module(m)
s = socket.create_server(("127.0.0.1", 0)); s.settimeout(1); p = s.getsockname()[1]; got = []
def take():
    try:
        while True:
            c, _ = s.accept(); c.settimeout(1); got.append(c.recv(10))
    except OSError:
        pass
threading.Thread(target=take, daemon=True).start()
print([m.answering(x) for x in (f"http://a.b.localhost:{p}/login?once=1", f"http://127.0.0.1:{p}/", f"http://localhost:{p}")], [m.answering(x) for x in ("http://127.0.0.1:9/", "http://[::1]:9/")],
      [m.answering(x) for x in ("https://nowhere.example.com/", "http://8.8.8.8:9/", "http://localhost:bad/")], set(got) <= {b""})
PY
); ok "a link here is knocked on, and never loaded"      '[ "$UP" = "[True, True, True] [False, False] [True, True, True] True" ]'
ok "its row waits for the Owner, and says so"            '[ "$(json "w[\"APP-226\"][\"group\"], w[\"APP-226\"][\"note\"], w[\"APP-226\"][\"people\"]")" = "('"'asked', 'Offline drafts: ready for you to try', ['dt-reviewer-2']"')" ]'
ok "a rematch says what it was"                          '[[ $(json "v[\"tests\"][1][\"about\"]") == "You caught it "*": Are you signed in? No. Two wrong passwords locked you out. Juno has fixed it." ]]'
as_peer test; ok "a peer can't put one up"               '[ $RC = 2 ] && [[ $OUT == *"the board is the coordinator'"'"'s"* ]]'

# --- played, with a peer in it --------------------------------------------------------------------------------------
run up; URL=$OUT
SENT=$(sent); waits "$T/w"
play t5 tick "" '{"step": 1}'; play t5 tick "" '{"step": 0}'; play t5 tick "" '{"step": 1}'
ok "what they have ready is kept"                        '[ "$(in_test t5 "t[\"ticks\"]")" = "{'"''"': [0]}" ]'
play t5 tick "${R1}" '{"step": 3}'; ok "no such step"      '[[ $OUT == 409* ]]'
play t5 start; ended "$T/w"
ok "the peer hears the start, and to wait again"         '[[ $OUT == "t5 | START: they are ready"*"Then wait for the next step: "*"board test t5 wait"* ]]'
hook prompt '{"session_id": "s-coord", "prompt": "Hi"}'
ok "the coordinator: keep other news"                    '[[ $OUT == *"The Owner is in the middle of a test: t5 Offline drafts, 0 of 5 rounds played. Keep other news until it ends"* ]]'
play t5 tick "${R1}" '{"step": 2}'; play t5 seen "${R1}" '{"answers": [0]}'
for a in '[0]' '[0, 2]' '[0, true]' '[0, -2]' '"no"'; do play t5 seen "${R2}" "{\"answers\": $a}"; ok "not an answer: $a" '[[ $OUT == 409* ]]'; done
play t5 seen "${R2}" '{"answers": [0, 1]}'
ok "wrong: a bug, with the name it was given"            '[ "$(state "[(b[\"name\"], b[\"ask\"], b[\"answer\"], b[\"status\"]) for b in d[\"bugs\"][4:]]")" = "['"('The Twin', 'Is it there only once?', 'No', 'loose')"']" ]'
play t5 note "${R2}" '{"text": "Two of them, side by side."}'
ok "what they say after it belongs to it"                '[ "$(state "d[\"bugs\"][4][\"said\"]")" = "Two of them, side by side." ]'
play t5 again "${R2}"; ok "their mistake: the bug is gone" '[ "$(state "len(d[\"bugs\"]), len(d[\"tests\"][-1][\"results\"])")" = "(4, 0)" ] || [ "$(in_test t5 "sorted(t[\"results\"])")" = "['"'${R1}'"']" ] && [ "$(state "len(d[\"bugs\"])")" = 4 ]'
play t5 seen "${R2}" '{"answers": [0, 1]}'; play t5 note "${R2}" '{"text": "Two of them, side by side."}'
waits "$T/w"; ended "$T/w"
ok "a peer that was busy gets all it missed"             '[[ $OUT == *"SAW: “${R1}”: Does the list say “Saved on this phone”? Yes."*"AGAIN: "*"NOTE: “Two of them, side by side.”, about “${R2}”"* ]]'
waits "$T/w"; play t5 ready "${R3}"; ended "$T/w"
ok "a press: the peer hears what to do now"              '[[ $OUT == "t5 | READY: they pressed “Change the price” in “${R3}”. Do this now: Ines changes the price from another account."*"board test t5 say"* ]] && [ "$(in_test t5 "t[\"live\"][\"state\"]")" = wait ]'
as_peer test t5 say "Changing it now. Watch the phone."
ok "and says it on the page itself"                      '[ $RC = 0 ] && [ "$(json "[v[\"tests\"][0][\"live\"][k] for k in (\"state\", \"round\", \"step\", \"text\")]")" = "['"'now', '${R3}', 2, 'Changing it now. Watch the phone.'"']" ]'
ok "the button's step is ticked off"                     '[ "$(in_test t5 "t[\"ticks\"][\"${R3}\"]")" = "[2]" ]'
play t5 ready "${R3}" '{"step": 0}'; ok "no button there" '[[ $OUT == 409* ]]'
as_peer test t5 pause "The phone lost its connection."; play t5 again "${R3}"
ok "paused stays paused"                                 '[ "$(in_test t5 "t[\"live\"][\"state\"], t[\"live\"][\"round\"]")" = "('"'paused', ''"')" ]'
as_peer test t5 say "Back."; as_peer test t5 open "The test copy = https://preview.example.com/two"
ok "a new link in place of the old"                      '[ "$(json "v[\"tests\"][0][\"open\"]")" = "[{'"'name': 'The test copy', 'link': 'https://preview.example.com/two', 'up': True"'}]" ]'
as_peer test t5 open "Elsewhere = https://preview.example.com/two"; ok "not one that no step names" '[ $RC = 2 ] && [[ $OUT == *"no step names Elsewhere"* ]]'
as_peer test t5 dance now; ok "nothing else"             '[ $RC = 2 ]'
play t5 seen "${R3}" '{"answers": [-1]}'
play t5 finish; ok "not over with rounds to go"          '[[ $OUT == 409* ]]'
# The team changes the run midway: one round out, one in; what was played stays.
try "$(python3 -c 'import json,sys;t=next(t for t in json.load(open(sys.argv[1]))["tests"] if t["id"]=="t5")
r=[{"title":r["title"],"steps":[next(({"press":p["label"],"team":p["team"],"seconds":p["seconds"]} for p in r["press"] if p["step"]==n),x) for n,x in enumerate(r["steps"])],"watch":[" | ".join((w["ask"],w["name"]," / ".join(w["answers"]))) for w in r["watch"]]} for r in t["rounds"]]
print(json.dumps({"from":t["from"],"work":t["work"],"title":t["title"],"about":t["about"],"minutes":6,"rounds":r[:4]+[{"title":"Turn the phone","steps":["Turn it sideways."],"watch":["Does it fit?"]}]}))' "$STATE")"
ok "changed midway: the results stay"                    '[[ $OUT == "t5 is under Testing on the board (updated)"* ]] && [ "$(in_test t5 "t[\"status\"], len(t[\"results\"]), len(t[\"rounds\"]), t[\"ticks\"][\"${R1}\"]")" = "('"'running'"', 3, 5, [2])" ]'
play t5 seen "${R5}" '{"answers": [1]}'; ok "a round taken out can't be played" '[[ $OUT == 409* ]]'
ok "none of it was a message to the coordinator"         '[ "$(sent)" = "$SENT" ] && [ "$(state "len(d[\"inbox\"])")" = 0 ]'
play t5 note "${R4}" '{"text": "Is it the big number?"}'
play t5 seen "Turn the phone" '{"answers": [1]}'
ok "a bug nobody named has a name all the same"          '[[ $(state "d[\"bugs\"][-1][\"name\"]") =~ ^The\ [A-Z][a-z]+$ ]]'
NAME=$(state 'd["bugs"][-1]["name"]') TWIN=$(state 'd["bugs"][-2]["id"]') LAST=$(state 'd["bugs"][-1]["id"]')
waits "$T/w"; ended "$T/w"; waits "$T/w"; play t5 stop; ended "$T/w"
ok "stopped: the peer is told to stop too"               '[[ $OUT == "t5 | STOPPED here"*"It is over: stop what you started for it. The coordinator has the result."* ]]'
ok "the coordinator gets it all, in one message"         '[[ $(calls "\"agent\", \"send\"") == *"Testing “Offline drafts” (APP-226) is over: they caught 2, and 2 held up. Caught: ${TWIN} The Twin (Offline drafts, “${R2}”): Is it there only once? No. In their words: “Two of them, side by side.”; ${LAST} ${NAME} (Offline drafts, “Turn the phone”): Does it fit? No. They didn'"'"'t see: “${R3}”: Does the phone say someone changed it? They also said: “Is it the big number?” (“${R4}”). Not played: ${R4}. What to do with each: "* ]]'
ok "the page keeps the score for the day"                '[ "$(json "[(t[\"status\"], t[\"id\"]) for t in v[\"tests\"]]")" = "['"('done', 't5'), ('waiting', 't6')"']" ] && [[ $(json "v[\"today\"][\"past\"][-1][\"text\"]") == "You tried Offline drafts: you 2, the team 2" ]]'
play t5 seen "${R1}" '{"answers": [1]}'; ok "over is over" '[[ $OUT == 409* ]]'
run test t5 say hello; ok "also for the team"            '[ $RC = 1 ] && [[ $OUT == "t5 is over"* ]]'
run asks; ok "asks: the bugs still loose, and how"       '[[ $OUT == *"{\"rematch\": \"<id>\"}"*"${TWIN} The Twin (Offline drafts, “${R2}”): Is it there only once? No. In their words: “Two of them, side by side.”"* && $OUT != *"The Night Owl"* ]]'

# --- a rematch ------------------------------------------------------------------------------------------------------
play t6 start; play t6 seen "Sign in after two wrong passwords" '{"answers": [1]}'; N=$(state 'len(d["bugs"])'); play t6 finish
ok "lost: still loose, and no second bug"                '[[ $(calls "\"agent\", \"send\"") == *"Rematch with b83 The Doorman: still loose."* ]] && [ "$(state "[b[\"status\"] for b in d[\"bugs\"] if b[\"id\"]==\"b83\"], len(d[\"bugs\"])")" = "(['"'loose'], $N"')" ]'
try '{"rematch": "b83", "from": "dt-dev-3"}'; ID=${OUT%% *}
play "$ID" start; play "$ID" seen "Sign in after two wrong passwords" '{"answers": [0]}'; play "$ID" finish
ok "won: beaten"                                         '[[ $(calls "\"agent\", \"send\"") == *"Rematch with b83 The Doorman: beaten. It works for them now."* ]] && [ "$(json "[b[\"status\"] for b in v[\"bugs\"] if b[\"id\"]==\"b83\"]")" = "['"'beaten'"']" ]'
run done "${TWIN}" --drop; ok "not a bug: off the shelf"   '[ "$(json "[b for b in v[\"bugs\"] if b[\"id\"]==\"${TWIN}\"]")" = "[]" ]'

# --- nobody waiting for the Owner, put off, and left open -----------------------------------------------------------
LIVE='{"title": "The call", "about": "Your phone rings.", "minutes": 2, "setup": "start the test copy", "rounds": [{"title": "Ring", "steps": ["Put the phone down.", {"press": "Call me", "team": "Wes calls you", "seconds": 1}], "watch": ["Does it ring?"]}]}'
try "$LIVE"; ID=${OUT%% *}; ok "someone plays a part: wait for them" '[[ $OUT == *"Whoever plays a part in it waits for the Owner now, in the background"*"board test $ID wait"* ]]'
play "$ID" start
ok "nobody hears it: the coordinator does it"            '[[ $(calls "\"agent\", \"send\"") == *"Testing “The call”: they are ready. Do this now: start the test copy. When it is up: "* ]]'
play "$ID" ready Ring '{"step": 1}'; N=$(sent)
for _ in $(seq 60); do [[ $(calls '"agent", "send"') == *"nobody has said anything"* ]] && break; sleep 0.1; done
ok "a press nobody answers: the coordinator hears it, not as the Owner" '[[ $(calls "\"agent\", \"send\"") == *"The Owner board, by itself (not the Owner, and no go for anything): Testing “The call”: they pressed “Call me” in “Ring” "*"seconds ago, and nobody has said anything on the page since."* ]]'
ok "and whoever plays the part"                          '[[ $(in_test "$ID" "t[\"events\"][-1]") == "LATE: they pressed “Call me”"* ]] && [ "$(in_test "$ID" "t[\"live\"][\"late\"]")" = True ]'
sleep 1; ok "once"                                       '[ "$(sent)" = "$((N + 1))" ]'
play "$ID" ready Ring '{"step": 1}'; run test "$ID" say "It rings."; sleep 1.5
ok "pressed again, and answered: nothing more"           '[ "$(in_test "$ID" "t[\"live\"].get(\"late\"), t[\"live\"][\"text\"]")" = "(None, '"'It rings.'"')" ]'
# A test from before links and buttons were in the steps, still on the board.
edit "t=next(t for t in d['tests'] if t['id']=='$ID'); r=t['rounds'][0]; r.pop('press'); r['steps']=['Put the phone down.']; t['live']=None; t['open']=[{'name':'The page','at':'https://a.example.com'}]"
ok "an older one keeps its Ready"                        '[ "$(json "[(t[\"rounds\"][0][\"press\"][0][\"label\"], t[\"rounds\"][0][\"press\"][0][\"step\"]) for t in v[\"tests\"] if t[\"id\"]==\"$ID\"]")" = "[('"'Ready', -1"')]" ]'
play "$ID" ready Ring; ok "and it works"                 '[ "$(in_test "$ID" "t[\"live\"][\"text\"]")" = "Wes calls you" ]'
play "$ID" stop; ok "stopped before a round: it waits"   '[ "$(in_test "$ID" "t[\"status\"], t[\"live\"]")" = "('"'waiting'"', None)" ]'
play "$ID" skip; ok "skipped: not offered again"         '[[ $(calls "\"agent\", \"send\"") == *"Testing “The call”: they skip it. Don'"'"'t offer it again."* ]] && [ "$(json "[t for t in v[\"tests\"] if t[\"id\"]==\"$ID\"]")" = "[]" ]'
try "$ONE"; ID=${OUT%% *}; play "$ID" start; play "$ID" seen Listen '{"answers": [0]}'
edit "[t.update(moved=t['moved']-200) for t in d['tests'] if t['id']=='$ID']"
for _ in $(seq 80); do [[ $(calls '"agent", "send"') == *"The new sound” is over"* ]] && break; sleep 0.1; done
ok "the page closed before the score: it still counts"   '[[ $(calls "\"agent\", \"send\"") == *"Testing “The new sound” is over: they caught 0, and 1 held up."* ]]'
edit "[t.update(ended=t['ended']-8*86400) for t in d['tests'] if t['status']=='done']; [b.update(at=b['at']-30*86400) for b in d['bugs']]"
N=$(state 'len(d["bugs"])'); run done m1
ok "after a week the tests go, and the bugs stay"        '[ "$(state "[t[\"id\"] for t in d[\"tests\"] if t[\"status\"]==\"done\"], len(d[\"bugs\"])")" = "([], $N)" ]'
run down
exit $fail
