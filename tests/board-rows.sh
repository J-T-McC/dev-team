#!/bin/bash
# Tests for the Owner board's work rows: what comes from GitHub (tests/fake-gh) and Orca instead of the status table, when a
# row last changed and what happened since, and a row that waits for a time. Run: tests/board-rows.sh
cd "$(dirname "$0")/.." || exit 1
. tests/board-helpers.bash

python3 tests/board-project.py "$T/acme" || exit 1
cd "$T/acme" || exit 1
export FAKE_ORCA_DIR="$T/acme/.orca" FAKE_GH_LOG="$T/gh.log"
ROWS=.git/dev-team/board-rows.json
row()  { python3 - "$@" <<'PY'
import re, sys  # row <feature> <column>=<text>...: change cells of that row, or add the row
p, (key, *sets) = "docs/status.md", sys.argv[1:]
cols = ["Feature", "Phase", "Current Role", "Next", "Blockers", "Approvals", "Path"]
lines = open(p).read().splitlines()
n = next((i for i, l in enumerate(lines) if l.startswith("| ") and key in l), None)
cells = [c.strip() for c in lines[n].strip("|").split(" | ")] if n is not None else [key, "Implementation", "senior-developer", "—", "—", "—", "—"]
for s in sets:
    k, v = s.split("=", 1)
    cells[cols.index(k)] = v
line = "| " + " | ".join(cells) + " |"
if n is None: lines.append(line)
else: lines[n] = line
open(p, "w").write("\n".join(lines) + "\n")
PY
}
gh_says() { python3 -c 'import json,sys;p=".orca/prs.json";s=json.load(open(p));exec(sys.argv[1]);json.dump(s,open(p,"w"))' "$1"; rows 'd["asked"]=0'; }
rows() { python3 -c 'import json,sys,time;p=sys.argv[1];d=json.load(open(p));w=d["rows"];exec(sys.argv[2]);json.dump(d,open(p,"w"))' "$ROWS" "$1"; }
say()  { json "$1" | tr -d "'\""; }  # without its quotes, so that a test can be read
pr()   { say "[(x[\"name\"], x[\"is\"], x.get(\"failed\")) for x in w[\"$1\"][\"prs\"]], w[\"$1\"][\"step\"]"; }

stop() { hook stop '{"session_id":"s-coord","last_assistant_message":"Done."}'; }

# --- each PR's state, from GitHub -----------------------------------------------------------------------------------
ok "checks running, whatever the row says"     '[ "$(pr APP-228)" = "([(#409, running, [])], Checks running)" ]'
gh_says 's["acme/app#409"]["statusCheckRollup"][0].update(status="COMPLETED",conclusion="FAILURE",completedAt="2026-01-02T03:04:05Z")'
ok "failed, and which check"                   '[ "$(pr APP-228)" = "([(#409, failed, [tests])], Checks failed)" ]'
gh_says 's["acme/app#409"]["statusCheckRollup"].append({"name":"tests","status":"COMPLETED","conclusion":"SUCCESS","startedAt":"2099-01-01T00:00:00Z","completedAt":"2099-01-01T00:01:00Z"})'
ok "a check that ran again counts once"        '[ "$(pr APP-228)" = "([(#409, passed, [])], In review)" ]'
gh_says 's["acme/app#409"]["mergeable"]="CONFLICTING"'
ok "a conflict comes before its checks"        '[ "$(pr APP-228)" = "([(#409, conflict, [])], Merge conflict)" ]'
gh_says 's["acme/app#409"].update(isDraft=True,mergeable="UNKNOWN",statusCheckRollup=[{"name":"tests","status":"IN_PROGRESS"}])'
ok "a draft's checks are its developer's"      '[ "$(pr APP-228)" = "([(#409, running, [])], In review)" ]'
gh_says 's["acme/app#409"].update(state="MERGED",mergedAt="2026-01-02T03:04:05Z")'
ok "merged: the step says so"                  '[ "$(pr APP-228)" = "([(#409, merged, [])], Merged)" ]'
: > "$T/gh.log"; json 1 > /dev/null
ok "asked at most once a minute"               '[ ! -s "$T/gh.log" ]'
row APP-228 "Next=now #409, mobile#7 and acme/api#8 (notes.md#3, #999)"
gh_says 's["acme/mobile#7"]={"state":"OPEN"};s["acme/api#8"]={"state":"OPEN","isDraft":True}'
ok "other repositories' PRs; one that isn't"   '[ "$(pr APP-228)" = "([(#409, merged, []), (mobile#7, open, []), (api#8, draft, []), (#999, , None)], In review)" ]'
row APP-228 "Next=mobile #7 first, then merge #409"
ok "with a space: that repository's, if it is one" '[ "$(pr APP-228)" = "([(mobile#7, open, []), (#409, merged, [])], In review)" ]'
row APP-228 "Next=now #409, mobile#7 and acme/api#8 (notes.md#3, #999)"; gh_says '1'
ok "one question for all of them"              '[ "$(grep -c "api graphql" "$T/gh.log")" = 1 ]'
ok "each links to its own repository"          '[ "$(json "w[\"APP-228\"][\"prs\"][1][\"url\"]")" = https://github.com/acme/mobile/pull/7 ]'
gh_says 's["down"]=True'
ok "GitHub is down: what it last said"         '[[ $(pr APP-228) == *"mobile#7, open"* ]]'
rows 'd.update(asked=0,answered=time.time()-3600)'
ok "down for long: only what can't change"     '[[ $(pr APP-228) == *"#409, merged"* && $(pr APP-228) != *open* ]]'
gh_says 'del s["down"]'

# --- who is on it, and since when -----------------------------------------------------------------------------------
python3 -c 'import json;p=".git/dev-team/peers.json";d=json.load(open(p));d["homes"]["dt-dev-1"].update(since="2026-01-02 03:04",dispatch="d1");json.dump(d,open(p,"w"))'
ok "who works, and since when"                 '[ "$(json "__import__(\"time\").strftime(\"%F %R\", __import__(\"time\").localtime(p[\"dt-dev-1\"][\"since\"]))")" = "2026-01-02 03:04" ]'

# --- when a row last changed ----------------------------------------------------------------------------------------
rows '[r.update(at=time.time()-7200) for r in w.values()]'
row APP-231 "Next=something else"
ok "a changed row is new, the others keep theirs" '[ "$(json "[round((__import__(\"time\").time()-w[k][\"changed\"][\"at\"])/3600) for k in (\"APP-231\", \"APP-235\")]")" = "[0, 2]" ]'
cp docs/status.md "$T/status.md"; : > docs/status.md; json 1 > /dev/null; head -12 "$T/status.md" > docs/status.md; json 1 > /dev/null; cp "$T/status.md" docs/status.md
ok "a table read while it is written changes nothing" '[ "$(json "round((__import__(\"time\").time()-w[\"APP-224\"][\"changed\"][\"at\"])/3600)")" = 2 ]'
rm "$ROWS"
ok "seen for the first time: its age is unknown" '[ "$(json "w[\"APP-231\"][\"changed\"][\"first\"]")" = True ]'
row "APP-400 A new one"
ok "a row added later has one"                 '[ "$(json "w[\"APP-400\"][\"changed\"][\"first\"]")" = False ]'

# --- waiting until a time -------------------------------------------------------------------------------------------
day() { python3 -c 'import sys,time;print(time.strftime("%Y-%m-%d %H:%M",time.localtime(time.time()+float(sys.argv[1])*3600)))' "$1"; }
waits() { say "w[\"$1\"][\"group\"], bool(w[\"$1\"][\"until\"]), w[\"$1\"][\"note\"], w[\"$1\"][\"people\"]"; }
ok "a row that waits for a time, and who takes it" '[ "$(waits APP-241)" = "(until, True, Juno reads the first nights emails, then turns them on for everyone, [dt-dev-3])" ]'
ok "what it waits for, without the time again"  '[ "$(json "w[\"APP-241\"][\"blockers\"]")" = "one full night of emails" ]'
row APP-241 "Blockers=—" "Next=On hold until tomorrow, $(day 24 | sed 's/ / after /'): Theo reads the first emails"
ok "in the words people use"                   '[ "$(waits APP-241)" = "(until, True, Theo reads the first emails, [dt-dev-2])" ]'
row APP-241 "Blockers=held by the Owner: not until $(day 48)"
ok "the Owner's hold is not a time"            '[[ $(waits APP-241) == "(hold, "* ]]'
row APP-241 "Blockers=waits until $(day 24): more emails" "Current Role=senior-developer (Wes)" "Next=he reads them"
ok "someone works on it meanwhile: moving"     '[[ $(waits APP-241) == "(moving, "* ]]'
row APP-241 "Blockers=waits until $(day -2): more emails" "Current Role=senior-developer" "Next=Juno reads them"
ok "past its time: nobody works on it"         '[[ $(waits APP-241) == "(idle, False"* ]] && [ "$(json "w[\"APP-241\"][\"blockers\"]")" = "" ]'
run up
export ORCA_AGENT_SESSION_ID=chat-1 ORCA_STRUCTURED_SESSION=1 CLAUDE_CODE_SESSION_ID=s-coord
sleep 1; run asks
ok "written after its time: nobody is told"    '[[ $OUT != *"FROM THE BOARD ITSELF"* ]]'
rows 'w["APP-241"]["at"]=time.time()-9000'
for _ in $(seq 80); do grep -q "APP-241 waited" "$FAKE_ORCA_DIR/calls.log" && break; sleep 0.1; done
ok "its time comes: the coordinator is told"   '[[ $(calls "\"agent\", \"send\"") == *"The Owner board, by itself (not the Owner, and no go for anything): APP-241 waited until"*"Next in its row: Juno reads them"* ]]'
sleep 1
ok "once"                                      '[ "$(grep -c "APP-241 waited" "$FAKE_ORCA_DIR/calls.log")" = 1 ]'

run asks
ok "on its way: said as the board's"           '[[ $OUT == *"The board has something for you (m"* && $OUT != *"The Owner'"'"'s click"* ]]'
python3 -c 'import json;p=".git/dev-team/board-page.json";d=json.load(open(p));[x.update(how="saved") for x in d["inbox"]];json.dump(d,open(p,"w"))'; stop
ok "never as the Owner's words"                '[[ $OUT == *"FROM THE BOARD ITSELF (not the Owner, so it is no go for anything)"*"APP-241"* && $OUT != *"FROM THE OWNER"* ]]'
run down

# --- what happened since a row was written --------------------------------------------------------------------------
PEER="$REPO/bin/peer" N=20
NOW=$(python3 -c 'import time;print(time.strftime("%Y-%m-%dT%H:%M:%SZ",time.gmtime()))')
fresh() { json 1 > /dev/null; rows '[(r.update(at=time.time()-3600),r.pop("told_of",0)) for r in w.values()]'; }  # every row was written an hour ago
# finished <home> <subject>: a peer's task ends, and the coordinator reads and acknowledges it
finished() { N=$((N+1)); fake "s['mail'].append({'id':'m$N','sequence':$N,'type':'worker_done','from_handle':'term_$1','subject':'$2','body':'','read':1,'created_at':'$NOW'})"
             "$PEER" pending > /dev/null; "$PEER" ack "m$N" > /dev/null; }
newer() { say "[x[\"text\"] for x in w[\"$1\"][\"newer\"]]"; }
run asks; for i in $(grep -oE '^ *m[0-9]+' <<< "$OUT"); do run done "$i"; done
row APP-228 "Next=Remy checks two keys on one account at once (#409)"
row APP-235 "Next=the third bank"
gh_says 's["acme/app#409"]={"state":"OPEN","statusCheckRollup":[{"name":"tests","status":"IN_PROGRESS"}]}'
fresh; stop
ok "nothing happened: nothing to say"          '[ -z "$OUT" ] && [ "$(newer APP-228)" = "[]" ]'
finished dt-reviewer-1 "APP-228 rate limits: approved"
ok "the page says what is newer than the row"  '[ "$(newer APP-228)" = "[Remy finished “APP-228 rate limits: approved”]" ]'
stop
ok "stop: the row's next step is done"         '[[ $OUT == *"decision"*"block"*"APP-228: Remy finished"*"The row says:"*"Remy checks two keys"* ]]'
stop
ok "said once"                                 '[ -z "$OUT" ]'
row APP-228 "Next=merge #409: Dara"
ok "the row was updated: nothing is newer"     '[ "$(newer APP-228)" = "[]" ]'
row APP-228 "Next=Theo fixes both"; fresh
finished dt-reviewer-1 "APP-228: second look"; stop
ok "finished by someone the row doesn't name"  '[ -z "$OUT" ]'
fresh; finished dt-dev-4 "Bank import: the third bank works"; stop
ok "no name in the row: its role counts, and the task's title says which row" '[[ $OUT == *"APP-235: Wes finished"* ]]'
fresh; ask '{"work": "APP-235", "question": "Which bank next?", "situation": "Two banks are left to import from.", "why": "Two are left.", "options": ["North", "South"]}'; stop
ok "the Owner was asked about it: it waits for them" '[[ $OUT != *APP-235* ]]'; run done "$(run asks; grep -oE 'q[0-9]+ \| [^|]*Which bank' <<< "$OUT" | cut -d' ' -f1)" --drop
finished_all() { python3 -c 'import json;p=".git/dev-team/peers.json";d=json.load(open(p));d["reports"]=[];json.dump(d,open(p,"w"))'; }
finished_all; fresh
gh_says 's["acme/app#410"]={"state":"MERGED","mergedAt":"'"$NOW"'"}'; row APP-228 "Next=merge #410: Dara"; fresh; stop
ok "a PR merged since"                         '[[ $OUT == *"APP-228: #410 merged. The row says"* ]]'
row APP-228 "Next=#410 merged, then the release notes: Dara"; fresh; stop
ok "the row says it merged"                    '[ -z "$OUT" ]'
DONE='"status":"COMPLETED","startedAt":"'$NOW'","completedAt":"'$NOW'"'
gh_says 's["acme/app#405"]={"state":"OPEN","statusCheckRollup":[{"name":"lint",'"$DONE"',"conclusion":"FAILURE"}]}'; fresh; stop
ok "a check failed, and nobody works on it"    '[[ $OUT == *"APP-222: #405 failed a check (lint)"* ]]'
row APP-222 "Current Role=senior-developer (Wes)" "Next=Wes makes the tests pass on #405"
python3 -c 'import json;p=".git/dev-team/peers.json";d=json.load(open(p));d["homes"]["dt-dev-4"].update(title="APP-222: lint",dispatch="d2");json.dump(d,open(p,"w"))'; fresh; stop
ok "a check failed, and someone is on it"      '[ -z "$OUT" ]'
python3 -c 'import json,time;p=".git/dev-team/peers.json";d=json.load(open(p));d["homes"]["dt-dev-4"]["since"]=time.strftime("%Y-%m-%d %H:%M",time.localtime(time.time()-7200));d["reports"]=[{"id":"m0","at":time.time()-5400,"home":"dt-dev-4","subject":"APP-222: done","task":""}];json.dump(d,open(p,"w"))'; stop
ok "a check failed after they reported it done" '[[ $OUT == *"APP-222: #405 failed a check (lint)"* ]]'
gh_says 's["acme/app#405"]["statusCheckRollup"][0]["conclusion"]="SUCCESS"'; fresh; stop
ok "checks passed: only news to a row about checks" '[ -z "$OUT" ]'
row APP-222 "Next=Wes fixes the checks on #405"
python3 -c 'import json,time;p=".git/dev-team/peers.json";d=json.load(open(p));d["reports"]=[];json.dump(d,open(p,"w"))'; fresh; stop
ok "nor to one whose developer is at work on it" '[ -z "$OUT" ]'
python3 -c 'import json,time;p=".git/dev-team/peers.json";d=json.load(open(p));d["homes"]["dt-dev-4"]["asleep"]=True;json.dump(d,open(p,"w"))'
row APP-222 "Next=merge #405 once its checks pass: Wes"; fresh; stop
ok "and to that one it is"                     '[[ $OUT == *"APP-222: #405 passed its checks"* ]]'
row APP-222 "Next=Juno is looking at #405"; fresh; stop
ok "someone at work who is resting"            '[[ $OUT == *"APP-222: Juno is resting"* ]]'
gh_says 's["down"]=True'; rows 'd.update(asked=0)'; act '{"kind":"message","text":"Hold on"}' 2> /dev/null; stop
ok "GitHub is down: the turn still ends"       '[[ $OUT != *Traceback* ]]'
exit $fail
