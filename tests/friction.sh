#!/bin/bash
# Tests for bin/friction: ids that never repeat, listing finished entries, moving them whole.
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
ok "done: a number two entries share moves nothing" '[ $RC = 1 ] && [[ $OUT == *"more than one entry is #10"*"nothing moved"* ]] && [ ! -e "$D" ]'
run done 261209-9999-zzzz
ok "done: an unknown id moves nothing"      '[ $RC = 1 ] && [[ $OUT == *"261209-9999-zzzz"*"nothing moved"* ]]'
run done 2026-12-05
ok "done: a date is not an id"              '[ $RC = 1 ] && [[ $OUT == usage:* ]]'
run done 8 12
ok "done: an unknown number moves nothing"  '[ $RC = 1 ] && [[ $OUT == *"#12"*"nothing moved"* ]] && [ ! -e "$D" ] && grep -q "^## 8\." "$L"'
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
