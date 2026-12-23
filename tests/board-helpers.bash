# Shared by tests/board-page.sh and tests/board-testing.sh: a temporary place, the stand-ins for Orca and GitHub, and ways to use the board.
# Sourced from the repository's root.
REPO=$PWD BOARD=$PWD/bin/board
T=$(mktemp -d); T=$(cd "$T" && pwd -P)
trap 'for p in "$T"/*/; do [ -d "$p/.git" ] && (cd "$p" && "$BOARD" down); done >/dev/null 2>&1; rm -rf "$T"' EXIT
unset $(env | grep -oE '^(ORCA_|CLAUDE|DEV_TEAM_)[A-Z_]*')
mkdir "$T/bin"; ln -s "$REPO/tests/fake-orca" "$T/bin/orca"; ln -s "$REPO/tests/fake-gh" "$T/bin/gh"
for b in open xdg-open; do printf '#!/bin/bash\necho "$1" >> "%s/opened"\n' "$T" > "$T/bin/$b"; chmod +x "$T/bin/$b"; done
export PATH="$T/bin:$PATH" DEV_TEAM_WATCH_POLL=0 CLAUDE_PLUGIN_ROOT="$REPO"
fail=0
ok()   { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; [ -n "$SHOW" ] && printf "%s\n" "$OUT" | head -c 1500; fi; }
run()  { OUT=$("$BOARD" "$@" 2>&1); RC=$?; }
ask()  { OUT=$(printf '%s' "$1" | "$BOARD" ask 2>&1); RC=$?; }
json() { "$BOARD" json | python3 -c 'import json,sys;v=json.load(sys.stdin);w={x["id"]:x for x in v["work"]};p={x["id"]:x for x in v["people"]};print(eval(sys.argv[1]))' "$1"; }
hook() { OUT=$(echo "$2" | "$REPO/bin/peer" hook "$1" 2>&1); }
fake() { python3 -c 'import json,sys;p=sys.argv[1];s=json.load(open(p));exec(sys.argv[2]);json.dump(s,open(p,"w"))' "$FAKE_ORCA_DIR/state.json" "$1"; }
calls() { grep -- "$1" "$FAKE_ORCA_DIR/calls.log" | tail -1; }
# http <method> <path> [body] [header: value]...: the status, then the headers and body; the board's own address, key and headers
# unless a header given here replaces them (an empty value leaves it out)
http() { python3 - "$URL" "$@" <<'PY'
import http.client, sys
from urllib.parse import urlsplit, parse_qs
u, (method, path), body = urlsplit(sys.argv[1]), sys.argv[2:4], (sys.argv[4] if len(sys.argv) > 4 else "")
h = {"Host": u.netloc, "Cookie": f"board{u.port}={parse_qs(u.query)['k'][0]}"}
if method == "POST":
    h.update({"Origin": f"http://{u.netloc}", "X-Board": "1", "Content-Length": str(len(body.encode()))})
h.update(x.split(": ", 1) if ": " in x else (x.rstrip(":"), "") for x in sys.argv[5:])
c = http.client.HTTPConnection("127.0.0.1", u.port, timeout=10)
c.putrequest(method, path, skip_host=True)
for k, v in h.items():
    if v:
        c.putheader(k, v)
c.endheaders(body.encode())
r = c.getresponse()
print(r.status, "".join(f"{k}: {v}\n" for k, v in r.getheaders()), r.read().decode(errors="replace"), sep="\n")
PY
}
act() { OUT=$(http POST /act "$@"); }
