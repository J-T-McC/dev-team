#!/bin/bash
# Tests for bin/slot: heavy jobs take turns, critical path first.
# Run: tests/slot.sh
cd "$(dirname "$0")/.." || exit 1
SLOT=$PWD/bin/slot
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export DEV_TEAM_SLOT_DIR="$T/slots" DEV_TEAM_SLOTS=1 DEV_TEAM_SLOT_POLL=0.05
fail=0
ok() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }
cd "$T" || exit 1

"$SLOT" run build -- sleep 1.5 2>/dev/null & HOLD=$!
sleep 0.4
"$SLOT" run low --prio 5 -- sh -c 'echo low >> order' 2>/dev/null &
sleep 0.3
"$SLOT" run critical --prio 1 -- sh -c 'echo critical >> order' 2>/dev/null &
sleep 0.3
STATUS=$("$SLOT" status)
ok "status: who holds and who waits"  '[[ $STATUS == *"slot 1: build"* ]] && [[ $STATUS == *"waiting 1: critical (prio 1)"*"waiting 2: low (prio 5)"* ]]'
wait
ok "critical path goes first"         '[ "$(cat order | tr "\n" " ")" = "critical low " ]'
ok "slots free once their jobs end"   '[[ $("$SLOT" status) == "slot 1: free" ]]'

# One session with several jobs in line, another with one: the other's goes in between.
as() { CLAUDE_CODE_SESSION_ID=$1 DEV_TEAM_SLOTS=2 "$SLOT" run "$2" -- sh -c "echo $2 >> turns; until [ -f go-$2 ]; do sleep 0.05; done" 2>/dev/null & sleep 0.3; }
as s-many many1; as s-many many2; as s-many many3; as s-one one1
ok "status: a session with jobs running waits behind" '[[ $(DEV_TEAM_SLOTS=2 "$SLOT" status) == *"waiting 1: one1 (prio 5)"*"waiting 2: many3 (prio 5)"* ]]'
touch "slots/wait/005-9999999999999999999-$$-older"
ok "with an older version in line: by time, as it does" '[[ $(DEV_TEAM_SLOTS=2 "$SLOT" status) == *"waiting 1: many3"*"waiting 2: one1"*"waiting 3: older"* ]]'
rm slots/wait/*-older
touch go-many1; sleep 0.5; ok "the next place goes to the other session" '[ "$(tr "\n" " " < turns)" = "many1 many2 one1 " ]'
touch go-many2; sleep 0.5; ok "then to the first again"  '[ "$(tr "\n" " " < turns)" = "many1 many2 one1 many3 " ]'
touch go-many3 go-one1; wait

"$SLOT" run fails -- sh -c 'exit 3' 2>/dev/null
ok "the job's exit code comes back"   '[ $? = 3 ]'

DEV_TEAM_SLOTS=2 "$SLOT" run a -- sleep 0.6 2>/dev/null &
DEV_TEAM_SLOTS=2 "$SLOT" run b -- sleep 0.6 2>/dev/null &
sleep 0.3
ok "two slots run two jobs at once"   '[[ $(DEV_TEAM_SLOTS=2 "$SLOT" status) == *"slot 1: "[ab]*"slot 2: "[ab]* ]]'
wait

"$SLOT" run db --pool containers -- sh -c 'until [ -f stop-db ]; do sleep 0.1; done' 2>/dev/null &
sleep 0.3
"$SLOT" run tests -- sh -c 'echo ran > pooled' 2>/dev/null
ok "a container pool never blocks test runs" '[ -f pooled ] && [[ $("$SLOT" status) == *"pool containers:"*"slot 1: db"* ]]'
DEV_TEAM_SLOTS_CONTAINERS=1 DEV_TEAM_SLOT_WAIT=0.005 "$SLOT" run db2 --pool containers -- true 2>/dev/null
ok "a pool has slots of its own"        '[ $? = 75 ]'
touch stop-db
wait

"$SLOT" run hold -- sh -c 'until [ -f stop-hold ]; do sleep 0.1; done' 2>/dev/null &
sleep 0.3
DEV_TEAM_SLOT_WAIT=0.005 "$SLOT" run late -- true 2>/dev/null
ok "gives up past the longest wait"   '[ $? = 75 ]'
DEV_TEAM_SLOT_WAIT=0.005 "$SLOT" run look -- true 2> hint
ok "in line: told that the browser pool has a place" '[[ $(cat hint) == *"look waiting, 1 in line for 1 slot(s). A browser check"*"--pool browser"* ]]'
DEV_TEAM_SLOTS_BROWSER=1 "$SLOT" run page --pool browser -- sh -c 'until [ -f stop-hold ]; do sleep 0.1; done' 2>/dev/null &
sleep 0.3
DEV_TEAM_SLOTS_BROWSER=1 DEV_TEAM_SLOT_WAIT=0.005 "$SLOT" run look -- true 2> hint
ok "not told when it is full"         '[[ $(cat hint) == *"look waiting"* && $(cat hint) != *browser* ]]'
touch stop-hold
wait
"$SLOT" run server -- sh -c 'sleep 30 & echo $! > grandchild; sleep 30' 2>/dev/null & WRAP=$!
sleep 0.5
kill -TERM "$WRAP"; wait "$WRAP" 2>/dev/null
sleep 0.3
ok "stopping slot stops its command and children" '! kill -0 "$(cat grandchild)" 2>/dev/null && [[ $("$SLOT" status) == "slot 1: free"* ]]'
kill -9 "$HOLD" 2>/dev/null
exit $fail
