#!/bin/bash
# Tests for the Owner board's page: bin/board against a made-up project (tests/board-project.py) and the stand-in Orca
# (tests/fake-orca), its hooks, and the page in headless Chrome (skipped when none is found). Run: tests/board-page.sh
cd "$(dirname "$0")/.." || exit 1
. tests/board-helpers.bash

python3 tests/board-project.py "$T/acme" || exit 1
python3 tests/board-project.py "$T/solo" small || exit 1
cd "$T/acme" || exit 1
export FAKE_ORCA_DIR="$T/acme/.orca"

# --- what the page works out from the workspace ---------------------------------------------------------------------
ok "a row with a question waits for the Owner"  '[ "$(json "w[\"APP-237\"][\"group\"], w[\"APP-237\"][\"note\"]")" = "('"'asked', 'Keep deleted invoices for 90 days?'"')" ]'
ok "it shows who asked, and who is held up"     '[ "$(json "w[\"APP-237\"][\"people\"]")" = "['"'dt-architect', 'dt-dev-2'"']" ]'
ok "a peer at work: its row is moving"          '[ "$(json "w[\"APP-235\"][\"group\"], w[\"APP-235\"][\"people\"], w[\"APP-235\"][\"of\"]")" = "('"'moving', ['dt-dev-4'], [2, 7]"')" ]'
ok "ready, not started, and the Owner's hold"   '[ "$(json "[w[k][\"group\"] for k in (\"APP-222\", \"APP-233\", \"APP-180\")]")" = "['"'ready', 'new', 'hold'"']" ]'
ok "a slug or a title, without its ticket"      '[ "$(json "w[\"APP-222\"][\"title\"], w[\"APP-229\"][\"title\"], w[\"APP-229\"][\"prs\"][0][\"n\"]")" = "('"'Notification settings', 'Faster sign-in', 398"')" ]'
ok "who works, rests, and which developer"      '[ "$(json "[(p[k][\"state\"], p[k][\"variant\"]) for k in (\"dt-dev-4\", \"dt-dev-3\")]")" = "['"('work', 3), ('rest', 2)"']" ]'
ok "today: merges and the team's reports"       '[ "$(json "any(x[\"text\"]==\"Merged: CSV export\" for x in v[\"today\"][\"past\"]) or __import__(\"time\").localtime().tm_hour < 3")" = True ]'
ok "those who hold others up come first"        '[ "$(json "v[\"asks\"][0][\"work\"]")" = APP-237 ]'
cp docs/status.md "$T/status.md"
cat >> docs/status.md <<'ROWS'
| APP-300 Search on the phone (`features/phone-search`) | Implementation: 3 of 9 tasks | senior-developer (Wes) | T04 | — | — | — |
| APP-301 Pay by link | Technical Design | Owner | reads the plan | — | — | — |
| app-tidy | Review | orchestrator | merge #77 | — | — | — |
| APP-302, APP-303 Two tickets at once | Review | reviewer | second look | — | — | — |
| APP-304 Exports | Review: two findings | senior-developer | fix both, then a second look | none | — | — |
| APP-305 Labels | Implementation | senior-developer | print them | none; the Owner chose the paper | — | — |
| APP-306 Imports | Part 1: PR | reviewer | second look | the test server is down | — | — |
| APP-307 Wes and the pilot | Pilot week, day 3 of 5 | senior-developer | read the numbers | — | — | — |
| APP-308 Long one | Waits for the other team to finish | senior-developer | carry on | n/a | — | — |
| APP-309 Answers no | Implementation | senior-developer | carry on | No blockers. | — | — |
| APP-310 Two vendors | Implementation | senior-developer | carry on | none of the vendors replied | — | — |
| [Old links](features/old-links/prd.md) | Implementation | senior-developer | fix [the redirect](https://example.com) | parked by Sam | — | — |
ROWS
git config user.name "Sam Reed"
ok "a count in the phase, a name in the role"   '[ "$(json "w[\"APP-300\"][\"title\"], w[\"APP-300\"][\"of\"], w[\"APP-300\"][\"people\"], w[\"APP-300\"][\"group\"]")" = "('"'Search on the phone', [3, 9], ['dt-dev-4'], 'moving'"')" ]'
ok "the Owner's turn, without a question"       '[ "$(json "w[\"APP-301\"][\"group\"], w[\"APP-301\"][\"role\"]")" = "('"'you', 'owner'"')" ]'
ok "reviewed and about to merge: ready"         '[ "$(json "w[\"app-tidy\"][\"group\"], w[\"app-tidy\"][\"title\"]")" = "('"'ready', 'App tidy'"')" ]'
ok "two tickets on a row; a link in a cell"     '[ "$(json "w[\"APP-302\"][\"title\"], w[\"APP-302\"][\"group\"], [x[\"note\"] for x in v[\"work\"] if x[\"title\"]==\"Old links\"]")" = "('"'Two tickets at once', 'idle', ['parked by Sam']"')" ]'
ok "how far: planning, building, in review"      '[ "$(json "[w[k][\"step\"] for k in (\"APP-237\", \"APP-235\", \"APP-228\", \"APP-302\")]")" = "['"'Planning', 'Building', 'Checks running', 'In review'"']" ]'
ok "a review with something to fix: fixing"     '[ "$(json "w[\"APP-304\"][\"step\"], w[\"APP-304\"][\"group\"]")" = "('"'Fixing', 'idle'"')" ]'
ok "ready and not started need no step"         '[ "$(json "[w[k][\"step\"] for k in (\"APP-222\", \"APP-233\")]")" = "['"'', ''"']" ]'
ok "blocked, and by what"                       '[ "$(json "[(w[k][\"group\"], w[k][\"step\"], w[k][\"note\"][:12]) for k in (\"APP-224\", \"APP-306\")]")" = "['"('blocked', 'Building', 'the card com'), ('blocked', 'In review', 'the test ser')"']" ]'
ok "blockers that say none block nothing"       '[ "$(json "w[\"APP-305\"][\"group\"], w[\"APP-305\"][\"blockers\"], [w[k][\"group\"] for k in (\"APP-308\", \"APP-309\", \"APP-310\")]")" = "('"'idle', '', ['idle', 'idle', 'blocked']"')" ]'
ok "other phases: their own words, if short"    '[ "$(json "[w[k][\"step\"] for k in (\"APP-226\", \"APP-307\", \"APP-308\")]")" = "['"'Owner testing', 'Pilot week', ''"']" ]'
mv "$T/status.md" docs/status.md
printf -- '- **Autonomy: autonomous; Owner keeps: PRD, release.** Hold gates with `; Owner keeps: <gates>`.\n- **Next work:** steered\n' > CLAUDE.local.md
ok "settings, in either way of writing them"    '[ "$(json "[v[\"settings\"][k] for k in (\"autonomy\", \"keeps\", \"next\", \"hours\")]")" = "['"'autonomous', 'PRD, release', 'steered', 'any'"']" ]'
rm CLAUDE.local.md

# --- asking ---------------------------------------------------------------------------------------------------------
Q='{"question": "Pick a color?", "situation": "You open the page and see gray.", "why": "Blue is easier to read.", "options": ["Blue | easier to read", "Red"]}'
export ORCA_AGENT_SESSION_ID=chat-1 ORCA_STRUCTURED_SESSION=1 CLAUDE_CODE_SESSION_ID=s-coord
ask "$Q"
ok "ask: on the board, with its id"             '[ $RC = 0 ] && [[ $OUT == "q7 is on the board. When it is answered: board done q7" ]]'
ask "${Q/Red/Green}"
ok "ask again: the same question, replaced"     '[[ $OUT == "q7 is on the board (updated)"* ]] && [ "$(json "[a[\"options\"][1][\"label\"] for a in v[\"asks\"] if a[\"id\"]==\"q7\"]")" = "['"'Green'"']" ]'
LONG=$(printf 'word %.0s' $(seq 40))
for bad in '{"question": "Q?", "situation": "s", "options": ["a", "b"]}|"why" is missing' '{"question": "Q?", "why": "w", "options": ["a", "b"]}|"situation" is missing: what someone does or sees' \
           '{"question": "Q?", "why": "w", "gist": "g", "options": ["a", "b"]}|it replaces "gist"' '{"question": "Q?", "situation": "s", "gist": "g", "why": "w", "options": ["a", "b"]}|"gist" is not shown any more' \
           '{"question": "Q?", "situation": "s", "why": ["a", "b", "c"], "options": ["a", "b"]}|two short lines' \
           '{"question": "Q?", "situation": "s", "why": "'"$LONG"'", "options": ["a", "b"]}|"why" is 199 characters; keep it under 160, with only what they need to choose. Drop a whole point' \
           '{"question": "Q?", "situation": "'"$LONG"'", "why": "w", "options": ["a", "b"]}|"situation" is 199 characters' \
           '{"question": "Q?", "situation": "s", "why": "w", "options": ["a", "b"], "details": {"a": "1", "b": "2", "c": "3", "d": "4"}}|"details" takes up to three' '{"question": "Q?", "situation": "s", "why": "w", "options": ["a"]}|two to four' \
           '{"question": "Q?", "situation": "s", "why": "w", "options": ["a", "b"], "pictures": ["A = nope.png"]}|no file nope.png' \
           '{"question": "Q?", "situation": "s", "why": "w", "options": ["a", "b"], "open": "CLAUDE.md/x"}|no file' \
           '{"question": "Q?", "situation": "s", "why": "w", "options": ["a", "b"], "open": ".gitignore"}|can'"'"'t be shown' \
           '{"question": "Q?", "situation": "s", "why": "w", "options": ["a", "b"], "open": ["The rules = CLAUDE.md", "docs/status.md"]}|write each as "name = file or link"' \
           '{"question": "Q?", "situation": "s", "why": "w", "options": ["a", "b"], "open": ["A = CLAUDE.md", "B = CLAUDE.md", "C = CLAUDE.md", "D = CLAUDE.md", "E = CLAUDE.md", "F = CLAUDE.md"]}|up to five' \
           '{"question": "Q?", "situation": "s", "why": "w", "options": ["a", "b"], "colour": 1}|unknown field: colour' \
           '{"question": "Q?", "situation": "s", "why": "w", "options": ["a", "b"], "steps": ["Open it."]}|goes under Testing' 'nonsense|not valid JSON'; do
  ask "${bad%|*}"; ok "ask refuses: ${bad##*|}"      '[ $RC = 2 ] && [[ $OUT == *"${bad##*|}"* ]]'
done
run done q7 --drop
ok "drop: gone, and not an answer"              '[ "$OUT" = "q7 done" ] && [ "$(json "[x for x in v[\"today\"][\"past\"] if \"color\" in x[\"text\"]]")" = "[]" ]'
run done q7
ok "done twice says so"                         '[[ $OUT == "q7 is not on the board"* ]]'

# --- the page's door ------------------------------------------------------------------------------------------------
run up; URL=$OUT; PORT=${URL#http://127.0.0.1:}; PORT=${PORT%%/*}
ok "up: a link on this machine, with a key"     '[[ $URL =~ ^http://127\.0\.0\.1:[0-9]+/\?k=.{20,}$ ]]'
run up;  ok "up again: the same page"           '[ "$OUT" = "$URL" ]'
OUT=$(ORCA_TERMINAL_HANDLE=term_dt-dev-1 ORCA_STRUCTURED_SESSION= "$BOARD" asks; ORCA_TERMINAL_HANDLE=term_dt-dev-1 ORCA_STRUCTURED_SESSION= "$BOARD" done q1 2>&1); RC=$?
ok "a peer can't use it, or get the clicks"     '[ $RC = 2 ] && [[ $OUT == *"the board is the coordinator'"'"'s"* ]] && grep -q "\"chat\": \"chat-1\"" .git/dev-team/board-page.json'
OUT=$(http GET "/${URL#*/?}" "" Cookie:); OUT=$(http GET "/?k=${URL#*k=}" "" Cookie:)
ok "the link trades its key for a cookie"       '[[ $OUT == 303* && $OUT == *"HttpOnly; SameSite=Lax"* && $OUT == *"Location: /"$'"'\n'"'* ]]'
OUT=$(http GET /)
ok "the page, with nothing let in from outside" '[[ $OUT == 200* && $OUT == *"default-src '"'none'"'"* && $OUT == *"<title>acme board</title>"* && $OUT != *"{{"* ]] && ! grep -qE "https?://" <<< "${OUT#*<html}"'
for bad in "GET /state||Cookie:" "GET /state||Cookie: board$PORT=guess" "GET /state||Host: board.example.com:$PORT" \
           "POST /act|{}|Origin: https://example.com" "POST /act|{}|Origin:" "POST /act|{}|X-Board:" "POST /open|{}|Cookie:"; do
  IFS='|' read -r what body header <<< "$bad"; OUT=$(http $what "$body" "$header")
  ok "refused: $what, ${header%%=*}"            '[[ $OUT == 403* && $OUT != *question* ]]'
done
ok "a question's picture is served"             '[[ $(http GET /pic/q3/0) == 200*image/svg+xml*sandbox*"<svg"* ]]'
ok "nothing else on the disk is"                '[[ $(http GET /pic/q3/9) == 404* && $(http GET /../../../CLAUDE.md) == 404* && $(http GET /OFL.txt) == 404* ]]'
# --- what a question links to ---------------------------------------------------------------------------------------
# file_of <question> [n]: where its attached file opens. at <address> [host]: what comes back there, without the board's cookie
file_of() { json "[a['open'][${2:-0}]['link'] for a in v['asks'] if a['id'] == '$1'][0]"; }
at() { OUT=$(http GET "/${1#*//*/}" "" "Cookie:" "Host: ${2:-localhost:$PORT}"); }
MOCK=docs/features/setup-checklist/mockups; PLAN=docs/features/restore-invoices
printf '<title>Setup checklist</title><link rel="stylesheet" href="look/style.css">\n' > $MOCK/index.html
mkdir $MOCK/look; echo 'body{color:red}' > $MOCK/look/style.css; echo 'KEY=1' > $MOCK/.env; echo 'KEY=1' > $MOCK/keys.pem; ln -s "$PWD/docs/status.md" $MOCK/status.md
F=$(file_of q3); at "$F"
ok "a file opens at an address of its own"      '[[ $F =~ ^http://localhost:$PORT/file/[0-9a-f]{32}/index\.html$ && $OUT == 200*"text/html"*"<title>Setup checklist"* ]]'
at "${F%/*}/look/style.css"; ok "with what its own folder holds"  '[[ $OUT == 200*"text/css"*"color:red"* ]]'
for bad in .env keys.pem look/../../../../status.md %2e%2e/%2e%2e/%2e%2e/status.md status.md look none.html index.html%00.md /etc/hosts; do
  at "${F%/*}/$bad"; ok "refused: $bad" '[[ $OUT == 404* && $OUT != *KEY* && $OUT != *Feature* ]]'
done
at "${F/file\/?/file\/0}x";                      ok "refused: another address"        '[[ $OUT == 404* ]]'
at "$F" "127.0.0.1:$PORT";                       ok "refused: as one of the board's pages" '[[ $OUT == 403* ]]'
for page in / /state "/?k=${URL#*k=}"; do OUT=$(http GET "$page" "" "Host: localhost:$PORT"); ok "no board at a file's address: ${page%%=*}" '[[ $OUT == 404* ]]'; done
OUT=$(http POST /act '{"kind": "answer", "ask": "q3", "choice": 0}' "Host: localhost:$PORT" "Origin: http://localhost:$PORT"); ok "a mockup's script can't answer" '[[ $OUT == 403* ]]'
OUT=$(http POST /act '{"kind": "answer", "ask": "q3", "choice": 0}' "Origin: http://localhost:$PORT"); ok "nor by the board's address"     '[[ $OUT == 403* ]]'
cat > $PLAN/plan.md <<'MD'
---
name: hidden
---
# Restore *invoices*

Keep them **90 days**, in `deleted_at`. See [the tasks](tasks/index.md), [the others](../../status.md), [this](javascript:alert(1)) and https://example.com/a_b_c.
<script>alert(1)</script>

| Who | What `a|b` |
|---|---|
| Nils | plans |

1. First
   - [x] inside
   - [ ] open
2. Second

> A quote

```sh
echo "<b>"
```
MD
at "$(file_of q1)"
ok "a document is drawn, not shown as text"     '[[ $OUT == 200*"default-src '"'none'"'"*"<h1>Restore <i>invoices</i></h1>"*"<b>90 days</b>"*"<code>deleted_at</code>"* && $OUT != *"hidden"* ]]'
ok "its links: only what can open"              '[[ $OUT == *"<a href=\"tasks/index.md\">the tasks</a>, the others, this"*"href=\"https://example.com/a_b_c\""* && $OUT != *"javascript:"* ]]'
ok "HTML in it is shown, not run"               '[[ $OUT == *"&lt;script&gt;"*"echo &quot;&lt;b&gt;&quot;"* && $OUT != *"<script"* ]]'
ok "its tables and lists"                       '[[ $OUT == *"<th>Who</th>"*"<td>plans</td>"*"<ol start=\"1\"><li>First"*"<ul><li>☑ inside"*"</li><li>☐ open"*"</li></ul></li><li>Second</li></ol>"*"<blockquote><p>A quote"* || $(tr -d "\n" <<< "$OUT") == *"<th>Who</th>"*"<td>plans</td>"*"<li>First<ul><li>☑ inside</li><li>☐ open</li></ul></li><li>Second</li></ol>"* ]]'
ok "several links, each with its name"          '[ "$(json "[o[\"name\"] for a in v[\"asks\"] if a[\"id\"]==\"q1\" for o in a[\"open\"]]")" = "['"'The plan', 'What support was asked'"']" ] && [ "$(file_of q1 1)" = https://help.example.com/restore ]'
# A question from before there could be several: one path, as text.
python3 -c 'import json;p=".git/dev-team/board-page.json";d=json.load(open(p));[a.update(open=a["open"][0]["at"]) for a in d["asks"] if a["id"]=="q3"];json.dump(d,open(p,"w"))'
at "$(file_of q3)"; ok "an older question's still opens"  '[[ $OUT == 200*"Setup checklist"* ]]'
mv $MOCK/index.html "$T/index.html"; at "$F"; ok "a file that went: says so" '[[ $OUT == 404*"has moved"* ]]'; mv "$T/index.html" $MOCK/index.html

# The ticket and the PRs a question is about.
links() { json "[(l['name'], l['url'], l['is']) for a in v['asks'] if a['id'] == '$1' for l in a['links']]"; }
ok "no address for tickets: its row's open PRs"  '[ "$(links q1)" = "[]" ]'
printf -- '- **System:** linear\n- **Scope**:\n  - **Workspace:** acme (`1-2`)\n' > docs/standards-tickets.tmp; mkdir -p docs/standards; mv docs/standards-tickets.tmp docs/standards/tickets.md
ok "a Linear ticket opens there"                '[ "$(links q1)" = "[('"'APP-237', 'https://linear.app/acme/issue/APP-237', ''"')]" ]'
printf -- '- **System:** linear\n- **Ticket link:** `https://t.example.com/{id}`\n' > docs/standards/tickets.md
ok "or where the project says"                  '[ "$(links q1)" = "[('"'APP-237', 'https://t.example.com/APP-237', ''"')]" ]'
rm docs/standards/tickets.md
OUT=$(http POST /open '{"person": "dt-dev-1"}'); ok "shows a peer in Orca"     '[[ $OUT == 200*true* ]] && [[ $(calls switch) == *term_dt-dev-1* ]]'

# --- a click, and the coordinator in an Orca chat -------------------------------------------------------------------
act '{"kind": "answer", "ask": "q1", "choice": 0}'
ok "an answer reaches the chat as a message"    '[[ $OUT == 200*"\"how\": \"chat\""* ]] && [[ $(calls "\"agent\", \"send\"") == *"orca_session_id:chat-1"*"From the Owner board: “How long should we keep a deleted invoice?” (APP-237) → 90 days"*"board done q1"* ]]'
ok "its row says so at once"                    '[ "$(json "w[\"APP-237\"][\"note\"], len(v[\"asks\"]), v[\"today\"][\"past\"][-1][\"text\"]")" = "('"'Has your answer', 3, 'You answered “Keep deleted invoices for 90 days?”: 90 days'"')" ]'
act '{"kind": "answer", "ask": "q1", "choice": 1}';      ok "answered once only"               '[[ $OUT == 409* ]]'
for b in '{"kind": "answer", "ask": "q2", "choice": 7}' '{"kind": "answer", "ask": "q2", "choice": true}' '{"kind": "message", "text": "  "}' '{"kind": "x"}' '[1]' 'nope'; do
  act "$b"; ok "not understood: $b" '[[ $OUT == 400* ]]'
done
hook stop '{"session_id": "s-coord"}'
ok "stop: a row a merge has overtaken, once"    '[[ $OUT == *"APP-235: #407 merged"* ]]'
act '{"kind": "later", "ask": "q3"}'
ok "not now: on hold, told once"                '[[ $(calls "\"agent\", \"send\"") == *"Not now. Hold it"* ]] && [ "$(json "w[\"APP-219\"][\"group\"]")" = hold ]'
act '{"kind": "message", "text": "Put Bank import first.", "work": "APP-235", "note": "You asked for this first"}'
ok "a message about a row shows on it"          '[ "$(json "w[\"APP-235\"][\"note\"]")" = "You asked for this first" ]'
hook stop '{"session_id": "s-coord"}'
ok "stop: a chat gets each click by itself"     '[ -z "$OUT" ]'
hook prompt '{"session_id": "s-coord", "prompt": "How is the import?"}'
ok "prompt: a click on its way isn't shown yet" '[[ $OUT != *"FROM THE OWNER"* && $OUT == *"Questions on the Owner board: q2 Email people"* ]]'
run asks; ok "asks: nor there, only that it comes" '[[ $OUT != *"90 days"* && $OUT == *"click on q1, q3, m10 comes to you as a message of its own"* ]]'
came() { hook prompt "$(python3 -c 'import json,sys;print(json.dumps({"session_id":"s-coord","prompt":sys.argv[1]}))' "From the Owner board: $1
(Then: board done $2)")"; }
came "“How long should we keep a deleted invoice?” (APP-237) → 90 days" q1; came "Put Bank import first." m10
ok "its own message: not told twice"            '[[ $OUT != *"Put Bank import first."* && $OUT != *"You handled this click"* ]]'
hook stop '{"session_id": "s-coord"}'; ok "stop: nor while it is acted on"  '[ -z "$OUT" ]'
hook prompt '{"session_id": "s-coord", "prompt": "Anything new?"}'
ok "prompt: it came, and was left"              '[[ $OUT == *"FROM THE OWNER"*"q1 | "*"How long should we"*" 90 days"*"m10 | Put Bank import first."* && $OUT != *"q3 | "* ]]'
OUT=$(unset ORCA_AGENT_SESSION_ID ORCA_STRUCTURED_SESSION CLAUDE_CODE_SESSION_ID; echo '{"session_id": "s-other"}' | "$BOARD" lines prompt)
ok "another session beside it is not told"      '[[ $OUT != *"FROM THE OWNER"* && $OUT == *"Questions on the Owner board"* ]]'
python3 -c 'import json;p=".git/dev-team/board-page.json";d=json.load(open(p));[x.update(at=x["at"]-1900) for x in d["inbox"] if x.get("ask")=="q3"];json.dump(d,open(p,"w"))'
hook prompt '{"session_id": "s-coord", "prompt": "Anything new?"}'; ok "a message that never came is shown" '[[ $OUT == *"q3 | "*"Not now"* ]]'
OUT=$(export ORCA_TERMINAL_HANDLE=term_dt-dev-1; unset ORCA_AGENT_SESSION_ID ORCA_STRUCTURED_SESSION CLAUDE_CODE_SESSION_ID; echo '{"session_id": "s-dev"}' | "$REPO/bin/peer" hook prompt)
ok "a peer hears nothing of the board"          '[ -z "$OUT" ]'
run done q1 q3 m10
ok "done: handled"                              '[[ $OUT == *"q1 done"*"q3 done"*"m10 done"* ]] && [ "$("$BOARD" asks | grep -c OWNER)" = 0 ]'
came "“How long should we keep a deleted invoice?” (APP-237) → 90 days" q1
ok "handled before it came: no talk of it"      '[[ $OUT == *"You handled this click (q1) before its message came"*"one word: Done."* ]]'
hook prompt '{"session_id": "s-coord", "prompt": "What did (Then: board done q1) mean?"}'
ok "a message that only quotes one is not one"  '[[ $OUT != *"You handled this click"* ]]'

# --- when Orca can't pass it on -------------------------------------------------------------------------------------
fake 's["agent_send_fail"]=1'
act '{"kind": "message", "text": "Is the bank import on track?"}'
ok "a click is kept, and the page is told"      '[[ $OUT == 200*"\"how\": \"\""* ]]'
hook stop '{"session_id": "s-coord"}'
ok "stop: sent back once for it"                '[[ $OUT == *"\"decision\": \"block\""*"Is the bank import on track?"* ]]'
hook stop '{"session_id": "s-coord", "stop_hook_active": true}'; ok "stop: once only" '[ -z "$OUT" ]'
OUT=$("$REPO/bin/peer" watch 1)
ok "a running watch wakes for it"               '[[ $OUT == *"BOARD | FROM THE OWNER"*"Is the bank import on track?"* ]]'
run done m11
# What a reply asks, against what is on the board: q2 saved searches by email (APP-214), q4 the 2.8 release, and t5 under Testing, the
# offline drafts (APP-226). says <reply>: what the stop hook answers.
says() { hook stop "$(python3 -c 'import json,sys;print(json.dumps({"session_id":"s-coord","last_assistant_message":sys.argv[1]}))' "$1")"; }
says $'Done.\n\n**Waiting on you**\n\n1. The 2.8 release\n2. Email people about saved searches?\n3. The offline drafts, on your phone (APP-226)\n4. The new logo'
ok "a list: only what the board lacks"          '[[ $OUT == *"\"decision\": \"block\""*"nothing on the board matches"*"The new logo"*"board ask"* && $OUT != *"2.8 release"* && $OUT != *"saved searches"* && $OUT != *"offline drafts"* ]]'
for r in $'The help drafts are ready. Nothing is live yet. Tell me what to change, or say go.' \
         $'**Do you want the two labels changed to "Paid" and "Open"?** I recommend it.' \
         $'**Still open for you, no rush:**\n- **Help drafts (APP-240):** say go to publish.' \
         $'**Waiting on you:** the help drafts (APP-240), and the offline test (APP-226).' \
         $'Can I publish the offline drafts (APP-226)?' $'**Waiting on you:**\n- Publish the offline drafts (APP-226)' \
         $'**Saved searches (APP-214):** can I rename the button to "Keep"?' $'Checks are green.\n\nCan I merge #77?' $'The color is ready for a look (APP-241). Is that OK?' \
         $'**Waiting on you:**\n- **Saved searches (APP-214):** email people about new matches?\n- **Saved searches (APP-214):** rename the button to "Keep"?'; do
  says "$r"; n=${r//$'\n'/ }; ok "sent back: ${n:0:60}" '[[ $OUT == *"\"decision\": \"block\""*"nothing on the board matches"* ]]'
done
for r in $'Three questions on the board.\n\n1. Not\n2. That\n3. List\n4. At all' $'**Waiting on you:** 3 questions on the board.' \
         $'Merged. Nothing is waiting for you.' $'Are you ready to test the offline drafts?' $'**Waiting on you:** nothing right now.' \
         $'**APP-214:** should we email people about saved searches? It is on the board too.' $'Can I release 2.8 to all customers? I recommend yes.' \
         $'Did you hear the ring? Was it too loud, or too quiet?' $'**Why we need you:**\n- Only a real phone shows it.' \
         $'She wrote:\n\n> Can we have it by Friday? Say go.\n\nI told her Friday works.' $'It asks “Can I use your location?”, so press Allow.' \
         $'Run this:\n\n```\necho "Shall we go?" # say go\n```' $'Nothing ships until you say go.' $'Your call came through at 3:10.'; do
  says "$r"; n=${r//$'\n'/ }; ok "left alone: ${n:0:60}" '[ -z "$OUT" ]'
done
fake 's["agent_send_fail"]=1'; act '{"kind": "message", "text": "How is the import?"}'; ID=$(json 'json.load(open(".git/dev-team/board-page.json"))["inbox"][-1]["id"]')
says 'Shall I start on the logo?'
ok "sent back once, for a click and a question" '[[ $OUT == *"How is the import?"*"Shall I start on the logo?"* ]]'
run done "$ID"

# --- something about a question, which stays open -------------------------------------------------------------------
talk() { json "[(t['by'], t['text']) for a in v['asks'] if a['id'] == '$1' for t in a['talk']]"; }
about() { act "$(python3 -c 'import json,sys;print(json.dumps({"kind":"about","about":sys.argv[1],"text":sys.argv[2]}))' "$1" "$2")"
  ID=$(json 'json.load(open(".git/dev-team/board-page.json"))["inbox"][-1]["id"]'); SENT=$(calls "\"agent\", \"send\""); }
came_about() { hook prompt "$(python3 -c 'import json,sys;print(json.dumps({"session_id":"s-coord","prompt":json.loads(sys.argv[1])[-1]}))' "$SENT")"; }
fake 's["agent_send_fail"]=0'; about q4 "Do the beta testers get it too?"
ok "about a question: says which, and how to reply" '[[ $OUT == 200*"\"how\": \"chat\""* && $SENT == *"From the Owner board: About “"*"2.8"*"”: “Do the beta testers get it too?”. That is not their answer"*"board ask q4 say "*"Nothing to answer: board done $ID)"* ]]'
ok "the question stays, with what they asked"   '[ "$(talk q4)" = "[('"'you', 'Do the beta testers get it too?'"')]" ]'
hook stop '{"session_id": "s-coord"}'; ok "stop: it comes as a message of its own" '[ -z "$OUT" ]'
came_about; ok "its own message: not told twice" '[[ $OUT != *"beta testers"* && $OUT != *"You handled this click"* ]]'
ONE=$ID; about q4 "And when?"; run ask q4 say "Yes, they have had it" since Monday.
ok "the reply shows with the question"          '[ $RC = 0 ] && [[ $OUT == "on the page with q4, which is still open" && $(talk q4) == *"('"'team', 'Yes, they have had it since Monday.'"')]" ]]'
ok "it handles what had come, not what is on its way" '[ "$(json "[x[\"id\"] for x in json.load(open(\".git/dev-team/board-page.json\"))[\"inbox\"]]")" = "['"'$ID'"']" ]'
came_about; about q4 "On which day?"; came_about; run ask q4 say "At noon on Tuesday."
ok "one reply to two of them: names both"       '[[ $OUT == *"the answer to all of these"*"“And when?”"*"“On which day?”"* ]] && [ "$("$BOARD" asks | grep -c OWNER)" = 0 ]'
run ask q4 say "$(printf 'word %.0s' {1..90})"; ok "a reply that is too long: refused" '[ $RC = 2 ] && [[ $OUT == *"keep it under 400"* ]]'
run ask q99 say "Hello";                        ok "a question that isn't there"      '[ $RC = 1 ] && [[ $OUT == *"no question q99"* ]]'
run ask q4;                                     ok "asking with arguments: says how"  '[ $RC = 2 ] && [[ $OUT == *"board ask <id> say"* ]]'
act '{"kind": "about", "about": "q4", "text": " "}'; ok "nothing in it"               '[[ $OUT == 400* ]]'
act '{"kind": "about", "about": "q1", "text": "Why?"}'; ok "about one that is closed" '[[ $OUT == 409* ]]'
ask "$Q"; NEW=${OUT%% *}; fake 's["agent_send_fail"]=1'; about "$NEW" "Which blue?"; ask "$Q"
ok "asked again, it keeps what was said"        '[[ $OUT == "$NEW is on the board (updated)"* && $(talk "$NEW") == *"Which blue?"* ]]'
hook stop '{"session_id": "s-coord"}'; ok "one Orca can't pass on: the turn goes back for it" '[[ $OUT == *"\"decision\": \"block\""*"| About "*"Pick a color?"*"Which blue?"*"board ask $NEW say"* ]]'
act "{\"kind\": \"answer\", \"ask\": \"$NEW\", \"choice\": 0}"; run done "$NEW"; run asks
ok "answered since: reply in the conversation"  '[[ $OUT == *"Which blue?"*"answer in the conversation"* ]]'
run ask "$NEW" say "Navy"; ok "and not on the page" '[ $RC = 1 ] && [[ $OUT == *"$NEW is closed"* ]]'
run done "$ID"

act '{"kind": "later", "ask": "q4"}'; TRY='Can I release 2.8 to all customers?'
says "$TRY"; ok "put off is on the board"       '[[ $OUT == *"FROM THE OWNER"* && $OUT != *"nothing on the board"* ]]'
run done q4; says "$TRY"
ok "handled is not: asked again, sent back"     '[[ $OUT == *"nothing on the board matches"*"Can I release 2.8"* ]]'
(unset ORCA_AGENT_SESSION_ID ORCA_STRUCTURED_SESSION; export ORCA_TERMINAL_HANDLE=term_7; "$BOARD" asks >/dev/null; "$BOARD" up > /dev/null)
act '{"kind": "answer", "ask": "q2", "text": "Yes, but weekly"}'
ok "a terminal gets it as mail that wakes it"   '[[ $OUT == *"\"how\": \"terminal\""* ]] && [[ $(calls "\"send\"") == *"\"--from\", \"term_7\", \"--to\", \"term_7\", \"--type\", \"handoff\""*"Yes, but weekly"* ]]'
run done q2; ask "$Q"; run done "${OUT%% *}" --answer "Blue"
ok "answered in the conversation: on the record" '[ "$(json "v[\"today\"][\"past\"][-1][\"text\"]")" = "You answered “Pick a color?”: Blue" ]'

# --- times ----------------------------------------------------------------------------------------------------------
NOW=$(date +%H:%M); LATER=$(python3 -c 'import datetime as d;print((d.datetime.now()+d.timedelta(minutes=9)).strftime("%H:%M"))')
run due "$NOW" "2.8, live"
ok "due: ends at its time, says what to do"     '[ $RC = 0 ] && [[ $OUT == *"is on the board for"*"DUE | 2.8, live | it is"*"board due <new time> d"* ]]'
ID=$(sed -n '1s/ .*//p' <<< "$OUT")
"$BOARD" due "$LATER" "$ID" > "$T/due1" & "$BOARD" due "$LATER" "The report" > "$T/due2" & sleep 1
ok "late: the same thing, at a new time"        '[ "$(json "[(x[\"id\"], x[\"what\"], \"was\" in x) for x in v[\"today\"][\"due\"] if x[\"id\"]==\"$ID\"]")" = "[('"'$ID', '2.8, live', True"')]" ]'
"$BOARD" done "$ID" $(sed 's/ .*//' "$T/due2") > /dev/null; wait
ok "done early: the wait ends"                  'grep -q "finished early" "$T/due1" && grep -q "finished early" "$T/due2"'
run due 25:00 x; ok "due refuses a time that isn't one" '[ $RC = 2 ]'

# --- a team in the conversation, outside Orca -----------------------------------------------------------------------
cd "$T/solo" || exit 1
unset ORCA_AGENT_SESSION_ID ORCA_STRUCTURED_SESSION ORCA_TERMINAL_HANDLE FAKE_ORCA_DIR; export CLAUDE_CODE_SESSION_ID=s-coord PATH="${PATH#*:}"
mkdir "$T/noorca"; ln -s "$T/bin/open" "$T/noorca/open"; ln -s "$T/bin/open" "$T/noorca/xdg-open"; printf '#!/bin/sh\nexit 1\n' > "$T/noorca/orca"; chmod +x "$T/noorca/orca"; export PATH="$T/noorca:$PATH"
ok "roles with work moving are at work"         '[ "$(json "[(x[\"name\"], x[\"state\"], x[\"doing\"]) for x in v[\"people\"] if x[\"state\"]==\"work\"]")" = "['"('Developer', 'work', 'Voice notes')"']" ]'
ask "$Q"
ok "ask says a wait is needed here"             '[[ $OUT == *"run \`$REPO/bin/board wait\` in the background"* ]]'
OUT=$(CLAUDE_PROJECT_DIR=$PWD "$REPO/hooks/session-start.sh")
ok "a session starts the page, and says how"    '[[ $OUT == *"The Owner board is on: put what waits on the Owner there with \`$REPO/bin/board ask\`"* ]]'
run up; URL=$OUT; "$BOARD" wait 1 > "$T/wait" & sleep 1.2
act '{"kind": "answer", "ask": "q1", "choice": 1}'; wait
ok "board wait ends at the click"               'grep -q "q1 | “Should saved searches.*→ Include it" "$T/wait" && grep -q "board wait. in the background" "$T/wait"'
# Two versions side by side: a session that began before an update must not put its own page back.
pid() { python3 -c 'import json;print(json.load(open(".git/dev-team/board-page-server.json"))["pid"])'; }
for v in older newer newest; do mkdir -p "$T/$v/templates"; cp -R "$REPO/bin" "$REPO/hooks" "$T/$v/"; cp -R "$REPO/templates/board-page" "$T/$v/templates/"; done
touch -t 202001010000 "$T/older/bin/board"; touch -t 203001010000 "$T/newer/bin/board"; touch -t 203101010000 "$T/newest/bin/board"; P=$(pid)
OUT=$(CLAUDE_PLUGIN_ROOT="$T/older" CLAUDE_PROJECT_DIR=$PWD "$T/older/hooks/session-start.sh")
ok "an older version leaves a newer page up"    '[ "$(pid)" = "$P" ] && [[ $OUT == *"The Owner board is on"*"run /reload-plugins"* ]]'
OUT=$("$T/older/bin/board" up); ok "also when asked for"  '[ "$(pid)" = "$P" ] && [ "$OUT" = "$URL" ]'
OUT=$(CLAUDE_PLUGIN_ROOT="$T/newer" CLAUDE_PROJECT_DIR=$PWD "$T/newer/hooks/session-start.sh")
ok "a newer one takes over"                     '[ "$(pid)" != "$P" ] && [[ $OUT == *"The Owner board is on"* && $OUT != *"/reload-plugins"* && $OUT != *"moved"* ]]'
# Reloading a session's plugins starts no session: its next prompt moves the page to the new version.
prompt() { OUT=$(echo '{"session_id": "s-coord", "prompt": "Anything new?"}' | "$1/bin/peer" hook prompt); }
P=$(pid); prompt "$REPO"; ok "a prompt with an older version leaves it" '[ "$(pid)" = "$P" ]'
prompt "$T/newest"; ok "after a reload, a prompt renews it" '[ "$(pid)" != "$P" ] && grep -q "$T/newest " .git/dev-team/board-page-server.json && [[ $OUT != *"moved"* ]]'
# Where no DNS server answers, looking up this machine's name takes half a minute: a hook would give up first.
mkdir "$T/nodns"; printf 'import socket, time\nsocket.getfqdn = lambda *a: time.sleep(20) or "x"\n' > "$T/nodns/sitecustomize.py"
"$BOARD" down > /dev/null; S=$SECONDS; OUT=$(PYTHONPATH="$T/nodns" "$T/newest/bin/board" up)
ok "it starts without a name lookup"            '[ "$OUT" = "$URL" ] && [ $((SECONDS - S)) -lt 15 ]'
"$T/newest/bin/board" down > /dev/null; prompt "$T/newest"; ok "one that was stopped stays down" '! curl -s -m 2 "$URL" > /dev/null'
rm -rf "$T/newer" "$T/newest"; run up; ok "one that was removed is replaced" '[ "$OUT" = "$URL" ] && grep -q "$REPO " .git/dev-team/board-page-server.json'
# Orca ends what a chat started when it closes the chat, and knows it by a variable in its environment.
env_of() { if [ -r "/proc/$1/environ" ]; then tr '\0' '\n' < "/proc/$1/environ"; else ps eww -o command= -p "$1" | tr ' ' '\n'; fi; }
"$BOARD" down > /dev/null; ORCA_PROVIDER_TREE=abc123 CLAUDECODE=1 "$BOARD" up > /dev/null; P=$(pid)
ok "it doesn't end with the chat that started it" 'env_of "$P" | grep -q "^HOME=" && ! env_of "$P" | grep -qE "^(ORCA_PROVIDER_TREE|CLAUDECODE)="'
# Nobody watches the page itself, so what goes wrong for a moment must not end it, and the next prompt brings back one that ended.
P=$(pid); F=.git/dev-team/board-page; LOG=$F.log
mv "$F-server.json" "$T/away"; sleep 1.5; mv "$T/away" "$F-server.json"; ok "it outlives a file it can't read" 'kill -0 "$P"'
cp "$F.json" "$T/whole"; python3 -c 'import json,sys;p=sys.argv[1];d=json.load(open(p));d["tests"]=[{}];json.dump(d,open(p,"w"))' "$F.json"; sleep 1.5; cp "$T/whole" "$F.json"
ok "and an error, which it writes down once"    'kill -0 "$P" && [ "$(grep -c "page $P stays up after an error in finish_left" "$LOG")" = 1 ]'
prompt "$REPO"; ok "a prompt says nothing of it" '[ "$(pid)" = "$P" ] && [[ $OUT != *"page"* ]]'
kill -9 "$P"; sleep 0.3; prompt "$REPO"; ok "a prompt brings back one that died" '[ "$(pid)" != "$P" ] && curl -s -m 2 "$URL" > /dev/null && [[ $OUT == *"had stopped by itself, and runs again"* && $OUT != *"moved"* ]]'
ok "its log is kept"                            'grep -q "page $P started" "$LOG" && grep -q "page $(pid) started" "$LOG"'
prompt "$REPO"; ok "and it says so once"        '[[ $OUT != *"stopped by itself"* ]]'
# The Owner keeps the page open, so a restart keeps its address: also when the old page is stuck, as on a busy machine.
P=$(pid); kill -STOP "$P"; touch "$T/older/bin/board"; OUT=$("$T/older/bin/board" up)
ok "a stuck page is ended, not left its address" '[ "$OUT" = "$URL" ] && [ "$(pid)" != "$P" ] && ! kill -0 "$P" 2>/dev/null'
"$BOARD" down > /dev/null; PORT=${URL#http://127.0.0.1:}; PORT=${PORT%%/*}
python3 -c 'import socket,sys,time;s=socket.socket();s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1);s.bind(("127.0.0.1",int(sys.argv[1])));s.listen();time.sleep(60)' "$PORT" & TAKEN=$!; sleep 0.5
OUT=$(CLAUDE_PROJECT_DIR=$PWD "$REPO/hooks/session-start.sh"); kill "$TAKEN"
ok "another program has it: moves, and says so" '[[ $OUT == *"page moved from port $PORT to "*"bin/board open"* ]]'
run up; URL=$OUT; ok "and says so once"          '[[ $URL =~ ^http://[^[:space:]]+$ && $URL != *":$PORT/"* ]]'
git worktree add -q "$T/peer" 2>/dev/null
OUT=$(cd "$T/peer" && CLAUDE_PROJECT_DIR=$PWD "$REPO/hooks/session-start.sh"); ok "another worktree leaves it alone" '[[ $OUT != *"Owner board"* ]]'
"$BOARD" open > /dev/null; ok "open: in the browser"  'grep -q "http://127.0.0.1:.*k=" "$T/opened"'
ok "its files are private"                      '[ -z "$(find .git/dev-team -name "board-page*.json" -perm +077 2>/dev/null || find .git/dev-team -name "board-page*.json" -perm /077)" ]'

# --- the page in a browser ------------------------------------------------------------------------------------------
CH=${CHROME:-}
for c in google-chrome google-chrome-stable chromium chromium-browser "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
         "$HOME"/Library/Caches/ms-playwright/chromium-*/chrome-mac*/"Google Chrome for Testing.app"/Contents/MacOS/"Google Chrome for Testing"; do
  [ -n "$CH" ] && break
  command -v "$c" >/dev/null 2>&1 && CH=$c
done
if [ -z "$CH" ]; then echo "skip the page in a browser: no Chrome found (set CHROME=<path>)"; else
  DOM=$("$CH" --headless --disable-gpu --no-sandbox --user-data-dir="$T/chrome" --virtual-time-budget=3000 --dump-dom "$URL" 2>/dev/null)
  OUT=${DOM#*<header>}
  ok "the page draws the question and its answers" '[[ $DOM == *"<h1 class=\"\">Release 2.8 to all customers?</h1>"*"<p class=\"say first\">Customers can download"* && $DOM == *"Release now"* && $DOM == *"class=\"pup\""* && $DOM == *"<title>(2) solo board</title>"* ]]'
fi
run down; ok "down: stopped" '[[ $OUT == "the page is stopped"* ]] && ! curl -s -m 2 "$URL" > /dev/null'
# After a restart the recorded process numbers can belong to anything: never stop one that isn't the board.
sleep 60 & OTHER=$!
python3 -c 'import json,sys;p=".git/dev-team/board-page-server.json";d=json.load(open(p));d["pid"]=int(sys.argv[1]);json.dump(d,open(p,"w"));p=p.replace("-server","");d=json.load(open(p));d["waiter"]=int(sys.argv[1]);json.dump(d,open(p,"w"))' $OTHER
run up; ok "a reused process number is left alone" '[[ $OUT == http* ]] && kill -0 $OTHER && [ "$(json "v[\"listening\"]")" = "" ]'
run down; kill $OTHER 2>/dev/null
exit $fail
