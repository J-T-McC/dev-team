#!/bin/bash
# Tests for bin/friction: ids that never repeat, finding an entry, counting it again, grading, aging out, moving whole.
# Run: tests/friction.sh
cd "$(dirname "$0")/.." || exit 1
REPO=$PWD F=$PWD/bin/friction
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
fail=0
ok()  { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }
run() { OUT=$(cd "${CWD:-$T/p}" && "$F" "$@" 2>&1); RC=$?; }
L=$T/p/ws/friction-log.md D=$T/p/ws/friction-done.md

mkdir -p "$T/p/ws" && git -C "$T/p" init -q
printf -- '- **Workspace:** `ws` · not committed\n' > "$T/p/CLAUDE.md"
run id
ok "no log: says so"                        '[ $RC = 2 ] && [[ $OUT == "no friction-log.md"* ]]'
cp "$REPO/seeds/friction-log.md" "$L"
run id
ok "id: the time and four characters"       '[ $RC = 0 ] && [[ $OUT =~ ^[0-9]{6}-[0-9]{4}-[a-z0-9]{4}$ ]] && { [ "${OUT%-*}" = "$(date +%y%m%d-%H%M)" ] || [ "${OUT%-*}" = "$(date -v-1M +%y%m%d-%H%M 2>/dev/null || date -d "-1 min" +%y%m%d-%H%M)" ]; }'
run next
ok "next: the same, for older instructions" '[ $RC = 0 ] && [[ $OUT =~ ^[0-9]{6}-[0-9]{4}-[a-z0-9]{4}$ ]]'
ids=$(cd "$T/p" && for _ in $(seq 20); do "$F" id; done)
ok "id: random past the minute (20 calls, 19+ differ)" '[ "$(sort -u <<<"$ids" | wc -l | tr -d " ")" -ge 19 ]'
cat >> "$L" <<'LOG'

## 7. A plan named a helper that does not exist
- **Area:** instructions
- **Changed:** open

## 8. A test hung without --forceExit

- **What happened:** it hung.
- **Changed:** a rule in CLAUDE.local.md says to pass it.

## 9. Duplicate of 7
- **Changed:** none. Counted on 7.

## 10. Still to fix
- **Changed:** nothing yet. Proposed: a check in the play script.

## 261209-1432-k4qx — A wait with no limit held a session
- **Changed:** the play script gives every wait a limit.

## 261209-1433-m7xa — Still open
- **Changed:** open

## 2026-12-05 — A dated heading with no id
- **Changed:** a rule says so.

## 261216-1120-ana: an id written by hand
- **Change:** the rig waits for its worker.

## 10. A second entry numbered 10
- **Changed:** open

## Notes
Not an entry.
LOG
run closed
ok "closed: Changed lines not open, none or nothing; ids and numbers" '[ "$OUT" = "## 8. A test hung without --forceExit
## 261209-1432-k4qx — A wait with no limit held a session
## 261216-1120-ana: an id written by hand" ]'
run done 10
ok "done: a number two entries share moves nothing" '[ $RC = 1 ] && [[ $OUT == *"more than one entry is #10"*"nothing changed"* ]] && [ ! -e "$D" ]'
run done 261209-9999-zzzz
ok "done: an unknown id moves nothing"      '[ $RC = 1 ] && [[ $OUT == *"261209-9999-zzzz"*"nothing changed"* ]]'
run done 2026-12-05
ok "done: a date is not an id"              '[ $RC = 1 ] && [[ $OUT == usage:* ]]'
run done 8 12
ok "done: an unknown number moves nothing"  '[ $RC = 1 ] && [[ $OUT == *"#12"*"nothing changed"* ]] && [ ! -e "$D" ] && grep -q "^## 8\." "$L"'
cp "$L" "$T/before"
run done 8 '#7'
ok "done: moves them, newest first"         '[ $RC = 0 ] && [ "$OUT" = "moved #7, #8 to friction-done.md" ] && [ "$(grep "^## " "$D" | cut -c1-6 | tr "\n" " ")" = "## 8.  ## 7.  " ]'
ok "done: the done file starts from the seed" 'head -1 "$D" | grep -qx "# Friction done"'
ok "done: whole, blank lines inside kept"   'grep -A3 "^## 8\." "$D" | sed -n 2p | grep -qx ""'
ok "done: the rest stay, in order"          '[ "$(grep "^## " "$L" | cut -c1-6 | tr "\n" " ")" = "## 9.  ## 10. ## 261 ## 261 ## 202 ## 261 ## 10. ## Not " ] && grep -q "^Not an entry" "$L"'
body() { python3 -c 'import sys;print(sorted(l for f in sys.argv[1:] for l in open(f).read().splitlines() if l.strip() and not l.startswith(("#","---","Friction-log entries that"))))' "$@"; }
ok "nothing lost"                           '[ "$(body "$T/before")" = "$(body "$L" "$D")" ]'
run done 261209-1433-m7xa 9
ok "done: an id and a number together, newest first, on top" '[ $RC = 0 ] && [ "$OUT" = "moved #9, 261209-1433-m7xa to friction-done.md" ] && [ "$(grep "^## " "$D" | cut -c1-6 | tr "\n" " ")" = "## 261 ## 9.  ## 8.  ## 7.  " ]'
ok "done: the dated heading stays"          'grep -q "^## 2026-12-05" "$L" && ! grep -q "^## 2026-12-05" "$D"'
run done 261216-1120-ana
ok "done: an id written by hand moves"      '[ $RC = 0 ] && [ "$OUT" = "moved 261216-1120-ana to friction-done.md" ] && grep -q "^## 261216-1120-ana:" "$D"'
git -C "$T/p" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init && git -C "$T/p" worktree add -q "$T/wt"
CWD=$T/wt run closed
ok "from a worktree: the main checkout's log" '[ $RC = 0 ] && [ "$OUT" = "## 261209-1432-k4qx — A wait with no limit held a session" ]'

# impact, last seen, and aging out: ten days the team worked, one entry a day, the newest today
day() { python3 -c 'import sys,datetime as d; print((d.date.today()-d.timedelta(int(sys.argv[1]))).strftime(sys.argv[2]))' "$1" "${2:-%Y-%m-%d}"; }
TODAY=$(day 0) OLD=$(day 9) OLDID=$(day 9 %y%m%d)-0900-aaaa
P=$T/i; mkdir -p "$P/ws" && git -C "$P" init -q && cp "$T/p/CLAUDE.md" "$P/"
L=$P/ws/friction-log.md D=$P/ws/friction-done.md
fresh() {
  rm -f "$D"; cp "$REPO/seeds/friction-log.md" "$L"
  printf '\n## 4. The oven test needs a warm cache\n- **Impact:** low\n- **What happened:** it failed cold.\n' >> "$L"
  printf '\n## %s — A wrong port in the oven guide\n- **Impact:** low\n- **What happened:** the guide says 4000.\n- **Changed:** open. Proposal: read it from the config.\n' "$OLDID" >> "$L"
  for n in 8 7 6 5 4 3 2 1; do printf '\n## %s-0900-d%s — Day %s\n- **Impact:** medium\n- **Times:** 1, %s\n- **Changed:** open\n' "$(day $n %y%m%d)" "$n" "$n" "$(day $n)" >> "$L"; done
}
at() { CWD=$P run "$@"; }
entry() { awk -v k="## $1" 'index($0, "## ") == 1 { on = index($0, k) == 1 } on' "$2"; }  # that entry's lines

fresh; at find oven port
ok "find: the closest entry first, with impact, times and last day" '[ $RC = 0 ] && [[ "$(sed -n 2p <<<"$OUT")" == "  open  low "*"1x  last $OLD  $OLDID  A wrong port in the oven guide" ]]'
ok "find: a blank entry with an id, and the log to add it to" '[[ $OUT == *"at the end of "*"/i/ws/friction-log.md:"* ]] && grep -qE "^## [0-9]{6}-[0-9]{4}-[a-z0-9]{4} — " <<<"$OUT" && grep -qxF -- "- **Times:** 1, $TODAY" <<<"$OUT"'
at find ladder rung
ok "find: nothing alike: says so"           '[ $RC = 0 ] && [[ $OUT == "No entry matches those words. Add this"* ]]'
at again "$OLDID"
ok "again: one more time, first and last day" '[ $RC = 0 ] && [ "$OUT" != "${OUT#$OLDID: 2 times, low.}" ] && entry "$OLDID" "$L" | grep -qxF -- "- **Times:** 2, $OLD to $TODAY"'
at again "$OLDID"
ok "again: a low one's third time makes it medium" '[[ $OUT == "$OLDID: 3 times, so now medium"* ]] && entry "$OLDID" "$L" | grep -qxF -- "- **Impact:** medium" && entry "$OLDID" "$L" | grep -qxF -- "- **Times:** 3, $OLD to $TODAY"'
printf '\n## 5. From before ids\n- **Times:** 2 (T04). Second, by hand.\n- **Changed:** open\n' >> "$L"; at again 5
ok "again: keeps what the Times line said; no impact: asks for one" '[[ $OUT == *"no impact yet"* ]] && entry 5. "$L" | grep -qxF -- "- **Times:** 3, last $TODAY (T04). Second, by hand."'
cp "$L" "$T/before"; at again 261209-9999-zzzz
ok "again: an unknown id changes nothing"   '[ $RC = 1 ] && [[ $OUT == *"nothing changed"* ]] && cmp -s "$L" "$T/before"'

fresh; before=$(cat "$L"); at tidy --days 9
ok "tidy: a longer wait keeps the dated one; a numbered one is older than the first id" '[ $RC = 0 ] && [[ $OUT == *"not seen again in 9 days the team worked: none"* ]] && [ "$(cat "$L")" = "$before" ] && [ ! -e "$D" ]'
at tidy
ok "tidy: low ones not seen in 7 days the team worked move out, medium ones stay" '[[ $OUT == *": $OLDID, #4"* ]] && [ "$(grep -c "^## " "$L")" = 8 ] && [ "$(grep -c "^## " "$D")" = 2 ]'
ok "tidy: says what it was"                 'entry "$OLDID" "$D" | grep -qxF -- "- **Changed:** aged out $TODAY. Was: open. Proposal: read it from the config."'
at find oven port
ok "find: an aged-out entry too"            '[[ "$(sed -n 2p <<<"$OUT")" == "  done  low "*"$OLDID"* ]]'
at again "$OLDID"
ok "again: brings it back, as it was"       '[[ $OUT == *"2 times"*"Back in friction-log.md." ]] && ! grep -q "$OLDID" "$D" && entry "$OLDID" "$L" | grep -qxF -- "- **Changed:** open. Proposal: read it from the config."'
at tidy
ok "tidy: seen again today: stays"          '[[ $OUT == *"worked: none"* ]] && grep -q "$OLDID" "$L"'
sed -i.bak "s/^- \*\*Changed:\*\* open\. Proposal.*/- **Changed:** the guide reads the config./" "$L"; at done "$OLDID"; at again "$OLDID"
ok "again: a fix that did not hold comes back, naming it" '[[ $OUT == *"what was changed did not stop it."* ]] && entry "$OLDID" "$L" | grep -qxF -- "- **Changed:** open again $TODAY. Was: the guide reads the config."'

fresh; printf '\n## 4. Another numbered 4\n- **Impact:** high\n- **Changed:** open\n' >> "$L"; at tidy
ok "tidy: of two entries sharing a number, only the stale one moves" '[ "$(grep -h "^## 4\." "$D")" = "## 4. The oven test needs a warm cache" ] && [ "$(grep -h "^## 4\." "$L")" = "## 4. Another numbered 4" ]'

# a project nobody worked in: weeks pass, no entry ages
rm -f "$D"; cp "$REPO/seeds/friction-log.md" "$L"; printf '\n## %s-0900-aaaa — Slow\n- **Impact:** low\n' "$(day 60 %y%m%d)" >> "$L"; at tidy
ok "tidy: nothing ages while a project is left alone" '[[ $OUT == *"worked: none"* ]] && [ "$(grep -c "^## " "$L")" = 1 ]'

fresh; printf '\n## 9. No impact given\n- **Cost:** ten minutes\n- **Times:** 4\n' >> "$L"; at grade high "$(day 2 %y%m%d)-0900-d2"
ok "grade: sets it"                         '[ $RC = 0 ] && entry "$(day 2 %y%m%d)" "$L" | grep -qxF -- "- **Impact:** high"'
at tidy
ok "tidy: what to fix first, by impact"     '[[ $OUT == *"Open: 1 high, 7 medium, 0 low."* ]] && [[ "$(grep -A1 "^Open:" <<<"$OUT" | tail -1)" == "  high "*"Day 2" ]]'
ok "tidy: no impact: named with its cost, never moved" '[[ $OUT == *"No impact yet: 1."*"#9  No impact given"*"cost: ten minutes"* ]] && grep -q "^## 9\." "$L"'
at grade low 9
ok "grade: low, but seen three times or more: medium" '[ "$OUT" = "graded #9 medium (seen 4 times)" ] && entry 9. "$L" | sed -n 2,3p | grep -qxF -- "- **Impact:** medium"'
at grade urgent 9
ok "grade: only the three"                  '[ $RC = 1 ] && [[ $OUT == usage:* ]]'

# several roles at once: every count lands
fresh; for _ in 1 2 3 4 5 6; do (cd "$P" && "$F" again "$OLDID" >/dev/null 2>&1) & done; wait
ok "again: six at once, seven times"        'entry "$OLDID" "$L" | grep -qxF -- "- **Times:** 7, $OLD to $TODAY"'

# a committed workspace: each worktree has its own copy of the log, as old as its commit
P=$T/c; mkdir -p "$P/docs" && git -C "$P" init -q && cp "$REPO/seeds/friction-log.md" "$P/docs/"
g() { git -C "$P" -c user.name=t -c user.email=t@t "$@"; }
printf '\n## 1. Old one\n- **Changed:** open\n' >> "$P/docs/friction-log.md"
g add -A && g commit -qm one && g worktree add -q "$T/c-peer" && g worktree add -q "$T/c-dev"
printf '\n## 2. New one\n- **Changed:** a rule says so\n' >> "$P/docs/friction-log.md"
CWD=$T/c-dev run closed
ok "no Orca: a worktree works on its own copy" '[ $RC = 0 ] && [ -z "$OUT" ]'
printf -- '- **Runtime: Orca.** Roles run as Orca peers.\n' > "$P/CLAUDE.md"
CWD=$T/c-peer run done 2
ok "Orca: a worktree works on the live copy" '[ $RC = 0 ] && grep -q "^## 2\." "$P/docs/friction-done.md" && ! grep -q "^## 2\." "$P/docs/friction-log.md" && [ ! -e "$T/c-peer/docs/friction-done.md" ]'
run bogus
ok "usage"                                  '[ $RC = 1 ] && [[ $OUT == usage:* ]]'

exit $fail
