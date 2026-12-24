#!/usr/bin/env python3
"""A made-up project for the Owner board: used by tests/board-page.sh and for the README screenshots (examples/board/).

Usage: tests/board-project.py <new dir> [small]
Makes a git repository with a status table, task indexes, Orca homes and mockups, puts questions on its board, and writes
<dir>/.orca/state.json for tests/fake-orca, and prs.json beside it for tests/fake-gh. `small` is a team that runs in the conversation: no homes, no Orca.
"""
import json, os, subprocess, sys, time
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
root, small = Path(sys.argv[1]).resolve(), "small" in sys.argv[2:]
now = time.time()


def put(path, text):
    f = root / path
    f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text(text)


def git(*a, **env):
    subprocess.run(["git", "-C", str(root), "-c", "user.name=Sam Reed", "-c", "user.email=sam@example.com", *a], check=True,
                   capture_output=True, env={**os.environ, **env})


ROWS = [  # feature, phase, role, next, blockers, tasks done, of
    ("voice-notes (APP-231)", "Implementation", "senior-developer", "the last task: a call that comes in halfway", "—", 4, 5),
    ("rate-limits (APP-228)", "Review", "reviewer", "one more case: two keys on one account at once (#409)", "—", 6, 6),
    ("bank-import (APP-235)", "Implementation", "senior-developer", "the third bank, once #407 is in", "—", 2, 7),
    ("offline-drafts (APP-226)", "Owner testing", "senior-developer", "Owner tries it on a phone", "—", 4, 4),
    ("saved-searches (APP-214)", "Requirements", "product-manager", "PRD approval", "the Owner's answer about email", 0, 0),
    ("setup-checklist (APP-219)", "Design", "designer", "design spec", "the Owner picks a design", 0, 3),
    ("restore-invoices (APP-237)", "Technical Design", "principal-engineer", "plan", "how long to keep them (Owner)", 1, 5),
    ("notification-settings (APP-222)", "Ready to merge", "orchestrator", "goes out with 2.8 (#405)", "—", 4, 4),
    ("Faster sign-in (`features/faster-sign-in`, APP-229)", "Ready to merge", "orchestrator", "goes out with 2.8 (#398)", "—", 3, 3),
    ("audit-log (APP-233)", "Not started", "reviewer", "starts when a developer is free", "—", 0, 3),
    ("invoices-by-post (APP-180)", "Implementation", "senior-developer", "—", "held by the Owner: after the launch", 0, 4),
    ("team-roles (APP-192)", "Technical Design", "principal-engineer", "—", "held by the Owner: after the launch", 1, 4),
    ("invoice-reminders (APP-241)", "Implementation", "senior-developer", "Juno reads the first night's emails, then turns them on for everyone",
     time.strftime("waits until %Y-%m-%d 08:00: one full night of emails", time.localtime(now + 86400)), 3, 4),
    ("card-payments (APP-224)", "Implementation", "senior-developer", "refunds", "the card company has not opened the test account", 3, 6)]
if small:
    ROWS = [ROWS[0], ROWS[4], ROWS[7], ROWS[9]]

root.mkdir(parents=True)
git("init", "-q", "-b", "main")
git("remote", "add", "origin", "https://github.com/acme/app.git")
put("CLAUDE.md", "# Acme app\n\n- **Workspace:** `docs` · features `docs/features` · folders `slug` · committed\n"
    + ("" if small else "- **Runtime: Orca.** Roles run as Orca peers. Worktree cards: off.\n")
    + "- **Autonomy: standard.**\n- **Next work: owner.**\n- **Hours: any.**\n- **Owner board:** on\n")
put(".gitignore", ".orca/\n")
put("docs/status.md", "# Status\n\n| Feature | Phase | Current Role | Next | Blockers | Approvals | Path |\n|---|---|---|---|---|---|---|\n"
    + "".join(f"| {f} | {p} | {r} | {n} | {b} | — | — |\n" for f, p, r, n, b, _, _ in ROWS))
for f, *_, done, of in ROWS:
    if f.startswith("Faster"):
        f = "faster-sign-in"
    if of:
        put(f"docs/features/{f.split()[0]}/tasks/index.md", "| ID | Task | Status |\n|---|---|---|\n"
            + "".join(f"| T{i:02} | step {i} | {'Done' if i <= done else 'Todo'} |\n" for i in range(1, of + 1)))
    else:
        put(f"docs/features/{f.split()[0]}/prd.md", "# Saved searches\n")

INK, GREY, PALE = "#3a3540", "#d9d5dd", "#f2f0f4"
box = lambda x, y, w, h, f, r=3: f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{f}"/>'
say = lambda x, y, s, z=9, w=500, f="#1f1a24": f'<text x="{x}" y="{y}" font-size="{z}" font-weight="{w}" fill="{f}" font-family="Helvetica,Arial,sans-serif">{s}</text>'
STEPS = ("Add your logo", "Invite a teammate", "Send an invoice")
tick = lambda x, y, on: f'<circle cx="{x}" cy="{y}" r="4.5" fill="{INK if on else "none"}" stroke="{INK if on else "#9aa2b8"}"/>'
PICTURES = {
    "bar": box(0, 0, 220, 24, INK, 0) + say(12, 16, "1 of 3 done. Next: invite a teammate", 9, 600, "#fff") + say(14, 46, "Invoices", 12, 600)
           + "".join(box(14, y, 192, 15, PALE) for y in (56, 78, 100)),
    "welcome": say(14, 24, "Welcome, Priya", 12, 600) + box(14, 34, 192, 92, PALE, 6)
           + "".join(tick(30, 54 + i * 25, i == 0) + say(44, 57 + i * 25, s) for i, s in enumerate(STEPS)),
    "panel": say(14, 24, "Invoices", 12, 600) + "".join(box(14, y, 110, 15, PALE) for y in (36, 58, 80, 102)) + box(136, 14, 72, 114, PALE, 6)
           + say(144, 30, "Set up", 9, 600) + "".join(tick(149, 48 + i * 22, i == 0) + say(157, 51 + i * 22, s.split()[-1], 7) for i, s in enumerate(STEPS))}
for name, body in PICTURES.items():
    put(f"docs/features/setup-checklist/mockups/{name}.svg",
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 220 140" width="880" height="560"><rect width="220" height="140" fill="#fff"/>{body}</svg>\n')
put("docs/features/setup-checklist/mockups/index.html", "<title>Setup checklist</title>\n")
put("docs/features/restore-invoices/plan.md", "# Restore invoices\n")
git("add", "-A")
git("commit", "-qm", "chore: start")
for hours, subject in ((2.4, "feat(invoices): CSV export (#402)"), (1.1, "fix(rates): a check that failed for no reason (#411)")):
    at = f"@{int(now - hours * 3600)} +0000"
    git("commit", "-q", "--allow-empty", "-m", subject, GIT_AUTHOR_DATE=at, GIT_COMMITTER_DATE=at)

state, orca = root / ".git" / "dev-team", root / ".orca"
state.mkdir()
orca.mkdir()
for name in ("orca", "gh"):  # so that making the project asks the stand-ins, never the real ones
    (orca / name).symlink_to(REPO / "tests" / f"fake-{name}")
HOMES = [  # home, name, role, task, what Orca says
    ("dt-product", "Ada", "product-manager", "APP-214, saved searches: the PRD", "done"),
    ("dt-designer", "Cleo", "designer", "APP-219, setup checklist: three designs", "done"),
    ("dt-architect", "Nils", "principal-engineer", "APP-237, restoring deleted invoices: the plan", "done"),
    ("dt-dev-1", "Dara", "senior-developer", "APP-231, voice notes: calls that come in halfway", "working"),
    ("dt-dev-2", "Theo", "senior-developer", "APP-237, restoring deleted invoices: the bin", "done"),
    ("dt-dev-3", "Juno", "senior-developer", "APP-229, faster sign-in", "done"),
    ("dt-dev-4", "Wes", "senior-developer", "APP-235, bank import: the third bank", "working"),
    ("dt-reviewer-1", "Remy", "reviewer", "APP-228, rate limits: review", "working"),
    ("dt-reviewer-2", "Ines", "reviewer", "APP-222, notification settings: review", "done")]
ago = lambda h: time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(now - h * 3600))
agents = [] if small else [{"orcaSessionId": "orca_session_id:chat-1", "kind": "chat", "state": "done", "title": "Acme", "worktreeId": f"r::{root}"}]
if not small:
    (state / "peers.json").write_text(json.dumps({"run": "run_demo", "handled": {"run_demo": 2}, "homes": {
        h: {"name": n, "role": r, "title": t, "worktree": f"/wt/{h}", "terminal": f"term_{h}"} for h, n, r, t, _ in HOMES}}, indent=1))
    agents += [{"orcaSessionId": f"orca_session_id:{h}", "kind": "terminal", "state": s, "title": f"{n} · peer", "worktreeId": f"r::/wt/{h}"}
               for h, n, _, _, s in HOMES]
MAIL = [("dt-reviewer-2", 1.7, "Offline drafts: two problems found"), ("dt-dev-1", 0.9, "Offline drafts: both fixed, ready for you to try"),
        ("dt-reviewer-2", 0.5, "Notification settings: approved")]
(orca / "state.json").write_text(json.dumps({"runs": ["run_demo"], "agents": agents, "mail": [
    {"id": f"m{i}", "sequence": i, "type": "worker_done", "from_handle": f"term_{h}", "subject": s, "read": 1, "created_at": ago(t)}
    for i, (h, t, s) in enumerate(MAIL)]}))

check = lambda name, went="SUCCESS", ago_=0.3: {"name": name, "status": "COMPLETED" if went else "IN_PROGRESS", "conclusion": went,
                                               "startedAt": ago(ago_ + 0.1), "completedAt": ago(ago_) if went else None}
(orca / "prs.json").write_text(json.dumps({
    "acme/app#405": {"state": "OPEN", "statusCheckRollup": [check("tests"), check("lint")]},
    "acme/app#398": {"state": "OPEN", "statusCheckRollup": [check("tests"), check("lint")]},
    "acme/app#407": {"state": "MERGED", "mergedAt": ago(0.3)},
    "acme/app#409": {"state": "OPEN", "statusCheckRollup": [check("tests", None), check("lint")]}}))

ASKS = [
    {"from": "dt-architect", "work": "APP-237", "holds": ["dt-dev-2"], "question": "How long should we keep a deleted invoice?",
     "short": "Keep deleted invoices for 90 days?",
     "situation": "Someone deletes an invoice by mistake and wants it back. That works for as long as we keep it.",
     "why": ["Keeping them longer costs a little storage, and your privacy page has to say how long.",
             "Nils would keep them for 90 days, about $4 a month. The oldest request so far came after 70."],
     "options": ["90 days", "30 days | misses some requests", "Until someone empties the bin | needs a new page"],
     "open": ["The plan = docs/features/restore-invoices/plan.md", "What support was asked = https://help.example.com/restore"],
     "details": {"Change it later": "Easy to make longer. Making it shorter deletes invoices."}},
    {"from": "dt-product", "work": "APP-214", "question": "Should saved searches also email people when something new matches?",
     "short": "Email people about saved searches?",
     "situation": "People save a search, then open it each morning to look for new invoices. An email could tell them.",
     "why": ["You only asked for saving, so the email would be extra.",
             "Ada would leave it out for now. Adding it later costs nothing more."],
     "options": ["Leave it out for now | ships today", "Include it | adds an hour", "Include it, off by default | adds an hour"],
     "details": {"Cost": "About 9,000 emails a day, roughly $80 a month.", "Also needs": "An unsubscribe page to look after."}},
    {"from": "dt-designer", "work": "APP-219", "question": "Which setup checklist should new customers see?",
     "situation": "A new customer signs in and lands on an empty invoice list. 4 in 10 never send an invoice.",
     "why": ["Every new customer sees this first, so the look is yours to pick. All three show the same steps.",
             "Cleo would pick the bar. It stays in sight without hiding the page, and it fits a phone."],
     "options": ["The bar | on every page", "The welcome page | seen once", "The side panel | no room on a phone"],
     "pictures": [f"{c} = docs/features/setup-checklist/mockups/{f}.svg" for c, f in (("The bar", "bar"), ("The welcome page", "welcome"), ("The side panel", "panel"))],
     "open": "docs/features/setup-checklist/mockups/index.html"},
    {"question": "Release 2.8 to all customers?",
     "situation": "Customers can download their invoices as a spreadsheet, and choose which notifications they get.",
     "why": ["Every release needs your go.",
             "Everything is reviewed and passing. If it goes wrong, one click puts 2.7 back in about 3 minutes."],
     "options": ["Release now | live and checked in 14 minutes", "Release at 6 pm", "Hold it | until you say so"],
     "details": {"Tried on": "The test site, today.", "Data": "Nothing is changed, so going back is safe."}}]
if small:
    ASKS = [{**ASKS[1], "from": "product-manager"}, ASKS[3]]
env = {k: v for k, v in os.environ.items() if not k.startswith(("ORCA_", "CLAUDE"))}
env.update({"CLAUDE_CODE_SESSION_ID": "s-coord"} if small else {"ORCA_AGENT_SESSION_ID": "chat-1", "ORCA_STRUCTURED_SESSION": "1", "CLAUDE_CODE_SESSION_ID": "s-coord"})
for a in ASKS:
    subprocess.run([sys.executable, str(REPO / "bin" / "board"), "ask"], input=json.dumps(a), text=True, check=True, cwd=root, env=env, stdout=subprocess.DEVNULL)
PHONE, MAC = "Phone: the acme test app, signed in as Sam", "Mac: the test copy, open in a browser"
TRY = {"from": "dt-reviewer-2", "work": "APP-226", "title": "Offline drafts", "minutes": 6, "needs": [PHONE, MAC, "About six quiet minutes"],
       "about": "You write invoices with the phone offline, and see whether they survive. Ines plays a colleague in round 3.",
       "open": "The test copy = https://preview.example.com/offline", "rounds": [
    {"title": "Write an invoice with no signal", "steps": ["Phone: turn on airplane mode.", "Press New invoice. Pick a customer and add one line.", "Go back to the list."],
     "dont": "Don’t press Send.", "watch": "Does the list say “Saved on this phone”? | The Shrug"},
    {"title": "Turn the signal back on", "steps": ["Phone: turn off airplane mode.", "Mac: watch the list in the test copy for about 10 seconds."], "dont": "Don’t refresh the Mac.",
     "watch": ["Does the draft appear on the Mac by itself? | The Straggler", "Is it there only once? | The Twin"]},
    {"title": "Hands off: Ines changes your draft", "steps": ["Mac: open the test copy.", "Phone: open the draft and leave it open.", {"press": "Change the price", "team": "Ines changes the price from another account.", "seconds": 20}], "dont": "Don’t touch the phone, even when the price moves.",
     "watch": "Does the phone say someone changed it? | The Whisperer"},
    {"title": "Change it in two places at once", "steps": ["Phone: airplane mode on, then set the price to $50.", "Mac: set the same price to $80.", "Phone: airplane mode off."],
     "watch": "What does it do with the two prices? | The Bulldozer | Asks which to keep / Keeps one without asking"},
    {"title": "Close the app halfway", "steps": ["Phone: start a new invoice and type a long note.", "Swipe the app away, then open it again."],
     "watch": "Is your whole note still there? | The Forgetter"}]}
f = state / "board-page.json"
if not small:
    d = json.loads(f.read_text())  # what they caught before: one fixed and back for a rematch, one still loose, two beaten
    for n, (name, ask, answer, title, status, days) in enumerate((
            ("The Night Owl", "Does the reminder wait until morning?", "No", "Reminders", "beaten", 9), ("The Echo", "Does it send one email?", "No", "CSV export", "loose", 1),
            ("The Penny Thief", "Do the totals add up?", "No", "CSV export", "beaten", 6), ("The Doorman", "Are you signed in?", "No", "Faster sign-in", "loose", 2))):
        d["bugs"].append({"id": f"b{80 + n}", "name": name, "ask": ask, "answer": answer, "said": "", "status": status, "at": now - days * 86400,
                          "test": "t70", "title": title, "work": "APP-229" if n == 3 else "", "from": "dt-reviewer-1", "open": [],
                          "round": {"title": "Sign in after two wrong passwords", "dont": "", "team": "", "watch": [{"ask": ask, "name": name, "answers": ["Yes", "No"]}],
                                    "steps": ["Mac: open the test copy’s sign-in page.", "Type a wrong password twice, then the right one."]}})
    f.write_text(json.dumps(d))
    for t in (TRY, {"rematch": "b83", "from": "dt-dev-3", "about": "Two wrong passwords locked you out. Juno has fixed it."}):
        subprocess.run([sys.executable, str(REPO / "bin" / "board"), "test"], input=json.dumps(t), text=True, check=True, cwd=root, env=env, stdout=subprocess.DEVNULL)
d = json.loads(f.read_text())
for a, minutes in zip(d["asks"], (35, 132, 48, 6)):
    a["at"] = now - minutes * 60
d["due"] = [{"id": "d90", "at": now - 300, "was": now - 1500, "what": "Rate limits, reviewed"}, {"id": "d91", "at": now + 38 * 60, "what": "Voice notes, ready for you to try"}]
f.write_text(json.dumps(d))
# When each row last changed: the page notes it as it reads the table, and this table is new.
rows = state / "board-rows.json"
rows.write_text('{"rows": {}}')
subprocess.run([sys.executable, str(REPO / "bin" / "board"), "json"], check=True, cwd=root, stdout=subprocess.DEVNULL,
               env={**env, "FAKE_ORCA_DIR": str(orca), "PATH": f"{orca}{os.pathsep}{env['PATH']}"})
d = json.loads(rows.read_text())
for n, r in enumerate(d["rows"].values()):
    r["at"] = now - (25, 12, 48, 70, 130, 50, 36, 95, 200, 1600, 30000, 30000, 240, 500)[n % 14] * 60
rows.write_text(json.dumps(d))
