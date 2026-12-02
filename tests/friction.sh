#!/bin/bash
# Tests for bin/friction: numbering across the log and the done file, listing finished entries, moving them whole.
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
run next
ok "no log: says so"                        '[ $RC = 2 ] && [[ $OUT == "no friction-log.md"* ]]'
cp "$REPO/seeds/friction-log.md" "$L"
run next
ok "an empty log starts at 1"               '[ $RC = 0 ] && [ "$OUT" = 1 ]'
cat >> "$L" <<'LOG'

## 7. A plan named a helper that does not exist
- **Area:** instructions
- **Changed:** open

## 8. A test hung without --forceExit

- **What happened:** it hung.
- **Changed:** a rule in CLAUDE.local.md says to pass it.

## 9. Duplicate of 7
- **Changed:** none. Counted on 7.

## Notes
Not an entry.
LOG
run next
ok "next: one past the highest"             '[ "$OUT" = 10 ]'
run closed
ok "closed: Changed lines that are not open or none" '[ "$OUT" = "## 8. A test hung without --forceExit" ]'
run done 8 12
ok "done: an unknown number moves nothing"  '[ $RC = 1 ] && [[ $OUT == *"#12"*"nothing moved"* ]] && [ ! -e "$D" ] && grep -q "^## 8\." "$L"'
cp "$L" "$T/before"
run done 8 '#7'
ok "done: moves them, newest first"         '[ $RC = 0 ] && [ "$OUT" = "moved #7, #8 to friction-done.md" ] && [ "$(grep "^## " "$D" | cut -c1-6 | tr "\n" " ")" = "## 8.  ## 7.  " ]'
ok "done: the done file starts from the seed" 'head -1 "$D" | grep -qx "# Friction done"'
ok "done: whole, blank lines inside kept"   'grep -A3 "^## 8\." "$D" | sed -n 2p | grep -qx ""'
ok "done: the rest stay, in order"          '[ "$(grep "^## " "$L" | cut -c1-6 | tr "\n" " ")" = "## 9.  ## Not " ] && grep -q "^Not an entry" "$L"'
body() { python3 -c 'import sys;print(sorted(l for f in sys.argv[1:] for l in open(f).read().splitlines() if l.strip() and not l.startswith(("#","---","Friction-log entries that"))))' "$@"; }
ok "nothing lost"                           '[ "$(body "$T/before")" = "$(body "$L" "$D")" ]'
run next
ok "next counts the done file too"          '[ "$OUT" = 10 ]'
run done 9
ok "a second move goes on top"             '[ "$(grep "^## " "$D" | cut -c1-6 | tr "\n" " ")" = "## 9.  ## 8.  ## 7.  " ]'
git -C "$T/p" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init && git -C "$T/p" worktree add -q "$T/wt"
CWD=$T/wt run next
ok "from a worktree: the main checkout's log" '[ $RC = 0 ] && [ "$OUT" = 10 ]'

# a committed workspace: each worktree has its own copy of the log, as old as its commit
P=$T/c; mkdir -p "$P/docs" && git -C "$P" init -q && cp "$REPO/seeds/friction-log.md" "$P/docs/"
g() { git -C "$P" -c user.name=t -c user.email=t@t "$@"; }
printf '\n## 1. Old one\n- **Changed:** open\n' >> "$P/docs/friction-log.md"
g add -A && g commit -qm one && g worktree add -q "$T/c-peer" && g worktree add -q "$T/c-dev"
printf '\n## 2. New one\n- **Changed:** a rule says so\n' >> "$P/docs/friction-log.md"
CWD=$T/c-peer run next
ok "committed: a worktree's old copy never gives a number again" '[ "$OUT" = 3 ]'
printf '\n## 3. Logged on a branch\n- **Changed:** open\n' >> "$T/c-dev/docs/friction-log.md"
CWD=$P run next
ok "committed: an entry in another worktree counts" '[ "$OUT" = 4 ]'
CWD=$T/c-dev run closed
ok "no Orca: a worktree works on its own copy" '[ $RC = 0 ] && [ -z "$OUT" ]'
printf -- '- **Runtime: Orca.** Roles run as Orca peers.\n' > "$P/CLAUDE.md"
CWD=$T/c-peer run done 2
ok "Orca: a worktree works on the live copy" '[ $RC = 0 ] && grep -q "^## 2\." "$P/docs/friction-done.md" && ! grep -q "^## 2\." "$P/docs/friction-log.md" && [ ! -e "$T/c-peer/docs/friction-done.md" ]'
run bogus
ok "usage"                                  '[ $RC = 1 ] && [[ $OUT == usage:* ]]'

exit $fail
