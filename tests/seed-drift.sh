#!/bin/bash
# Tests for bin/seed-drift (sync's drift check). Each case starts from a project that is an exact copy of the seeds.
# Run: tests/seed-drift.sh
cd "$(dirname "$0")/.." || exit 1
REPO=$PWD
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
fail=0
ok() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }
fresh() {  # fresh <claude-file> [workspace root]: a project whose dev-team section, files, and standards match the seeds
  rm -rf "$T/p"; W="$T/p/${2:-docs}"; mkdir -p "$W/standards" "$W/stack" "$W/backlog"
  cp "$REPO"/seeds/standards/*.md "$W/standards/"
  cp "$REPO/seeds/stack.md" "$W/stack/stack.md"; cp "$REPO/seeds/backlog-index.md" "$W/backlog/index.md"
  cp "$REPO/seeds/backlog-archive.md" "$W/backlog/archive.md"
  for f in status status-done triage friction-log friction-done; do cp "$REPO/seeds/$f.md" "$W/$f.md"; done
  sed "s|\`dev-team\` · features \`dev-team/features\`|\`${2:-docs}\` · features \`${2:-docs}/features\`|" \
    "$REPO/seeds/CLAUDE.project.md" > "$T/p/$1"
}
run() { OUT=$("$REPO/bin/seed-drift" "$T/p"); RC=$?; }
drop() { python3 -c 'import sys;p=sys.argv[1];s=open(p).read();assert sys.argv[2] in s;open(p,"w").write(s.replace(sys.argv[2],sys.argv[3]))' "$@"; }

fresh CLAUDE.md; run
ok "seed copy is up to date"                 '[ $RC = 0 ] && [ "$OUT" = "up to date" ]'

fresh CLAUDE.md
drop "$T/p/docs/standards/review.md" "## Review order (active)" "## Notes"
drop "$T/p/docs/standards/testing.md" "## Test types and coverage" "## TEST TYPES AND COVERAGE (customized)"
drop "$T/p/docs/standards/review.md" "## Checklists" "## Checklists *(active)*"
drop "$T/p/docs/standards/coding.md" "## Naming" "## Naming _(describes practice)_"
run
ok "missing section reported"                '[ $RC = 1 ] && [[ $OUT == *"standards/review.md: missing section \"Review order (active)\""* ]]'
ok "renamed suffix or case is not drift"     '[[ $OUT != *"Test types"* ]]'
ok "a note in italics is not drift"          '[[ $OUT != *Checklists* ]] && [[ $OUT != *Naming* ]]'

fresh CLAUDE.md
rm "$T/p/docs/friction-log.md"; run
ok "missing workspace file reported"         '[ $RC = 1 ] && [ "$OUT" = "docs/friction-log.md: missing file (seed friction-log.md)" ]'

fresh CLAUDE.md
printf '\n## 3. Open one\n- **Changed:** open\n\n## 4. Fixed one\n- **Changed:** a helper now checks it\n' >> "$T/p/docs/friction-log.md"; run
ok "finished friction entries reported"      '[ $RC = 1 ] && [ "$OUT" = "docs/friction-log.md: 1 finished entries (a Changed line that is not open): move them to friction-done.md with the plugin'"'"'s bin/friction done <id>... (bin/friction closed lists them)" ]'
fresh CLAUDE.md
drop "$T/p/docs/friction-log.md" "What slows" "Re-read this file just before adding an entry. What slows"; run
ok "a header that says to re-read the log"   '[ $RC = 1 ] && [[ $OUT == *"friction-log.md: its header says to number an entry from the log"*"bin/friction id"* ]]'
fresh CLAUDE.md
drop "$T/p/docs/friction-log.md" "What slows" "A new entry takes the next number after the highest in this file. What slows"; run
ok "a header that numbers from the highest"  '[ $RC = 1 ] && [[ $OUT == *"its header says to number an entry from the log"* ]]'
fresh CLAUDE.md
drop "$T/p/docs/friction-log.md" "What slows" "Number a new entry with the plugin's bin/friction next, never by reading this file. What slows"; run
ok "a header naming bin/friction next: fine" '[ $RC = 0 ] && [ "$OUT" = "up to date" ]'

fresh CLAUDE.md
drop "$T/p/CLAUDE.md" "- **Build small.**" "- Keep it small:"
drop "$T/p/CLAUDE.md" "**Autonomy: standard.**" "**Autonomy: autonomous; Owner keeps: release.**"
drop "$T/p/CLAUDE.md" "- **Not now is not lost.**" "- **Not now is not lost (Owner, 2026-01-05).**"
run
ok "missing rule reported"                   '[[ $OUT == *"CLAUDE.md: missing rule \"Build small\""* ]]'
ok "changed rule value is not drift"         '[[ $OUT != *Autonomy* ]]'
ok "a note in brackets is not drift"         '[[ $OUT != *"Not now"* ]]'

# The PM used to approve every design. At autonomous it still does.
fresh CLAUDE.md
drop "$T/p/CLAUDE.md" "The product-manager approves the other designs" "The product-manager approves design specs"; run
ok "the earlier design approval is reported"  '[ $RC = 1 ] && [[ $OUT == *"has the product-manager approve every design"* ]]'
drop "$T/p/CLAUDE.md" "**Autonomy: standard.**" "**Autonomy: autonomous.**"; run
ok "the same text at autonomous is fine"      '[ $RC = 0 ] && [ "$OUT" = "up to date" ]'

fresh CLAUDE.md
drop "$T/p/CLAUDE.md" "- **Run roles in this conversation.**" "- **Runtime: Orca.** Roles run as Orca peers. Peer clear threshold: 25% of the peer's context window. Board: off.
- Old:"
run
ok "Orca: in-conversation rule not required" '[[ $OUT != *"Run roles in this conversation"* ]]'
ok "Orca: clear threshold rename reported"   '[[ $OUT == *"\"Peer clear threshold\" is now \"Peer size limit: 400k\""* ]]'
drop "$T/p/CLAUDE.md" "Peer clear threshold: 25% of the peer's context window. Board: off." "Peer size limit: 300k."
run
ok "Orca: missing worktree-cards setting"    '[[ $OUT == *"no \"Worktree cards:\" setting"* ]] && [[ $OUT != *"Peer size limit"* ]]'
ok "Orca: missing launch settings reported"  '[[ $OUT == *"no \"Team model:\" setting"* ]] && [[ $OUT == *"no \"Fallback model:\""* ]] && [[ $OUT != *Advisor* ]]'
drop "$T/p/CLAUDE.md" "Peer size limit: 300k." "Team model: opus. Fallback model: none. Advisor: fable. Peer size limit: 300k. Board: on."
run
ok "Orca: a retired Advisor setting reported" '[[ $OUT == *"\"Advisor:\" is no longer used"* ]]'
drop "$T/p/CLAUDE.md" " Advisor: fable." ""
run
ok "Orca: Board renamed to Worktree cards"   '[[ $OUT == *"\"Board:\" is now \"Worktree cards:\""* ]]'
drop "$T/p/CLAUDE.md" "Board: on." "Worktree cards: on."
run
ok "Orca: current Runtime line is quiet"     '[ $RC = 0 ]'
drop "$T/p/CLAUDE.md" "- Old:" "- **Run roles in this conversation.**
- Old:"
run
ok "Orca: a leftover in-conversation rule reported" '[[ $OUT == *"contradicts the Runtime line"* ]]'
drop "$T/p/CLAUDE.md" "- **Run roles in this conversation.**
- Old:" "- Old:"
drop "$T/p/CLAUDE.md" "- Old:" "- **Role models:** designer: high; senior-developer: medium
- Old:"
run
ok "Orca: the earlier developer level reported" '[ $RC = 1 ] && [[ $OUT == *"Role models has \"senior-developer: medium\""* ]]'
drop "$T/p/CLAUDE.md" "senior-developer: medium" "reviewer: high"
run
ok "Orca: other Role models are quiet"       '[ $RC = 0 ]'
drop "$T/p/CLAUDE.md" "Team model: opus." "Team model: claude-opus-5-5."
run
ok "Orca: a model of the project's own is quiet" '[ $RC = 0 ]'
sed -n '/^## Team setup/,$p' "$REPO/seeds/orca-recommended.md" >> "$T/p/CLAUDE.md"
run
ok "Team setup: the earlier recommended model reported" '[[ $OUT == *"moved from claude-opus-5-5 to claude-opus-5-6"* ]]'
drop "$T/p/CLAUDE.md" "Team model: claude-opus-5-5." "Team model: $(sed -n 's/.*Team model: \([^ ]*\)\..*/\1/p' "$REPO/seeds/orca-recommended.md" | head -1)."
run
ok "Team setup: the current recommended model is quiet" '[ $RC = 0 ]'

fresh CLAUDE.md
sed -n '/^## Team setup/,$p' "$REPO/seeds/orca-recommended.md" >> "$T/p/CLAUDE.md"
run
ok "Team setup: a full copy is quiet"        '[ $RC = 0 ]'
drop "$T/p/CLAUDE.md" "Peers never merge a PR." "Reviews are read-only: fetch and diff. Peers never merge a PR."; run
ok "Team setup: the old read-only review rule reported" '[ $RC = 1 ] && [[ $OUT == *"CLAUDE.md: Team setup says \"Reviews are read-only\""* ]]'
drop "$T/p/CLAUDE.md" "Reviews are read-only: fetch and diff. " ""
drop "$T/p/CLAUDE.md" "- **Models.** Every peer runs on the Team model." "- **Models.** Never move a peer to a smaller model to save usage."; run
ok "Team setup: the old Models rule reported" '[ $RC = 1 ] && [[ $OUT == *"CLAUDE.md: Team setup'"'"'s \"Models\" and \"Effort\" rules are the earlier ones"* ]]'
drop "$T/p/CLAUDE.md" "- **Models.** Never move a peer to a smaller model to save usage." "- **Models.** Every peer runs on the Team model."
drop "$T/p/CLAUDE.md" "- **Tests.** Mid-work" "- Tests: mid-work"
run
ok "Team setup: a missing rule reported"     '[[ $OUT == *"CLAUDE.md: Team setup has no \"Tests\" rule"* ]] && [[ $OUT != *"missing rule"* ]]'
drop "$T/p/CLAUDE.md" "- **Workspace.** Not committed" "- Workspace: not committed"
run
ok "Team setup: no Workspace rule points to both forms" '[[ $OUT == *"no \"Workspace\" rule (committed or not, as dev-team commands/orca.md step 4 writes it)"* ]]'

fresh CLAUDE.md
mkdir -p "$T/p/docs/features/a"; ln -s .. "$T/p/docs/features/a/up"; ln -s ../../docs "$T/p/docs/features/self"
ln -s "$T/p" "$T/p/docs/root"; ln -s ../stack "$T/p/docs/features/stack"; ln -s status.md "$T/p/docs/status-link.md"
run
ok "links back into the workspace reported"  '[[ $OUT == *"docs/features/self: links to a folder that contains it (../../docs)"* ]] && [[ $OUT == *"docs/root: links to a folder"* ]] && [[ $OUT == *"docs/features/a/up: links to a folder"* ]]'
ok "links elsewhere are fine"                '[[ $OUT != *"features/stack"* ]] && [[ $OUT != *status-link* ]]'
OUT=$(cd "$T/p" && "$REPO/bin/seed-drift" .)
ok "run as '.' from the project: same links"  '[[ $OUT == *"docs/features/self: links to a folder that contains it (../../docs)"* ]] && [[ $OUT != *"features/stack"* ]] && [[ $OUT != *status-link* ]]'

fresh CLAUDE.md
drop "$T/p/CLAUDE.md" "- **Run roles in this conversation.**" "- Run roles here:"
run
ok "no Orca: in-conversation rule required"  '[[ $OUT == *"missing rule \"Run roles in this conversation\""* ]]'

fresh CLAUDE.md
run
ok "status.md from today's seed: no drift"   '[[ $OUT != *"status.md:"* ]]'
ok "the seeds carry no HTML comment"         '[[ $OUT != *"HTML comment"* ]]'
W=$(ls -d "$T/p"/*/status.md | head -1)
printf '# Project Status\n\n| Feature | Phase | Current Role | Blockers | Approvals | Path |\n|---|---|---|---|---|---|\n\n## Approvals\n\n- PRD: PM\n' > "$W"
run
ok "status.md without Next: reported"         '[[ $OUT == *"status.md: no Next column"* ]]'
ok "status.md approvals history: reported"    '[[ $OUT == *"status.md: an approvals history"* ]]'
printf '# Friction log\n\n<!-- a note -->\n' >> "$(dirname "$W")/friction-log.md"
run
ok "an HTML comment in workspace Markdown: reported" '[[ $OUT == *"friction-log.md: an HTML comment"* ]]'
printf '# Plan\n\nBetween `<!-- BEGIN x -->` and ``<!-- END x -->``.\n\n```html\n<!-- in a block -->\n```\n' > "$(dirname "$W")/quoted.md"
printf '# Plan\n\n```\ncode\n```\n\n<!-- a note\nover two lines -->\n' > "$(dirname "$W")/two-lines.md"
run
ok "a comment quoted as code is not one"     '[[ $OUT != *quoted.md* ]]'
ok "a comment over two lines is"             '[[ $OUT == *"two-lines.md: an HTML comment"* ]]'
printf '# Prompt\n\n<!-- for the filler only -->\n' > "$(dirname "$W")/prompt.tmpl.md"
run
ok "a template's comments are not drift"     '[[ $OUT != *"prompt.tmpl.md"* ]]'

fresh CLAUDE.local.md .dev-team
printf '# Their project\n\n- **Their own rule.** Something.\n' > "$T/p/CLAUDE.md"
drop "$T/p/.dev-team/standards/planning.md" "## Agent limits (active)" "## Limits"
run
ok "guest: workspace root from local file"   '[[ $OUT == *"standards/planning.md: missing section \"Agent limits (active)\""* ]]'
ok "guest: their CLAUDE.md is not checked"   '[[ $OUT != *"CLAUDE.md: missing"* ]]'

rm -rf "$T/p"; mkdir -p "$T/p"; printf '# Some project\n\n- **Unrelated.** Rule.\n' > "$T/p/CLAUDE.md"; run
ok "no dev-team section, nothing to report"  '[ $RC = 0 ] && [ "$OUT" = "up to date" ]'
exit $fail
