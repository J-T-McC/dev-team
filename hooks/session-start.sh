#!/bin/bash
# Announce the dev-team plugin to the main conversation. Kept tiny for token efficiency.
P="${CLAUDE_PROJECT_DIR:-.}"
source "${CLAUDE_PLUGIN_ROOT}/bin/_workspace.sh" "$P"
paths="Workspace: $WS/ (status: $WS/status.md; features: $FEATURES/)."
rules="Write for a developer who comes from other work: full sentences, things called what they are (the .env variable, the API request, the file, the missing permission check), never a vaguer word or a hint they have to work out, and no bold label in front of a sentence. Comment code only where the why is not obvious."
case $WS_MODE in
  guest) rules="Guest mode: follow this repo's own conventions and never mention dev-team outside the workspace. $rules" ;;
  just-me) rules="The workspace is kept out of this repo (just me), so code, commits and PRs never link into it. $rules" ;;
esac

if [ -f "$P/$WS/status.md" ] && grep -qs "Runtime: Orca" "$P/CLAUDE.md" "$P/CLAUDE.local.md"; then
  echo "dev-team plugin active (Orca runtime). $paths Roles run as top-level Orca peers per the plugin's workflow/orca.md; never spawn subagents. $rules"
elif [ -f "$P/$WS/status.md" ]; then
  echo "dev-team plugin active. $paths Run roles inline via the dev-team:<role> skills (orchestrator routes — ask 'what's next?'); spawn a role's agent only for parallel work, independent review, or context relief. $rules"
else
  echo "dev-team plugin active, but not set up in this project yet. If the user wants to use dev-team here, run the dev-team:bootstrap skill to set it up."
fi
# Files the move would take, not the folder: a project may keep documents of its own in product/.
compgen -G "$P/$WS/product/*-prd.md" >/dev/null || compgen -G "$P/$WS/plans/*-plan.md" >/dev/null &&
  echo "dev-team: this workspace uses the old type-first layout — run /dev-team:sync to move it to feature folders."

# The Orca runtime, Owner board and check-ins run Python scripts; without Python 3.9+ the guard hooks stay off.
if grep -qsE 'Runtime: Orca|\*\*Owner board:' "$P/CLAUDE.md" "$P/CLAUDE.local.md" || [ -f "$P/$WS/standards/checkins.md" ]; then
  python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))' 2>/dev/null ||
    echo "dev-team: this project uses the Orca runtime, Owner board or check-ins, which need Python 3.9 or newer, but python3 is missing or older. The coordinator's guard hooks are off until it is installed. Tell the user once how to get it: on macOS \`xcode-select --install\`, on Linux their package manager, on Windows WSL."
fi

# The Owner board on this machine: start its page if it isn't running, and say how to use it (silent in a peer's session).
if grep -qsiE '\*\*Owner board: *(\*\*)? *on([^[:alnum:]]|$)' "$P/CLAUDE.md" "$P/CLAUDE.local.md"; then
  python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))' 2>/dev/null &&
    (cd "$P" && "${CLAUDE_PLUGIN_ROOT}/bin/board" up --hook 2>/dev/null)
# A claude.ai board: Orca starts its chats without Claude's Artifact tool unless its setting turns it on.
elif [ "${CLAUDE_CODE_ARTIFACT:-}" = 0 ] && grep -qs '\*\*Owner board:\*\*' "$P/CLAUDE.md" "$P/CLAUDE.local.md"; then
  echo "dev-team: the Owner board is on, but this session has no Artifact tool, so it can't write the board and the board guard is off. Tell the user once: in an Orca chat, turn on Orca's setting \"Claude's Artifact tool\", then start a new chat or restart this one's agent."
fi

# Warn when an agent's memory directory grows beyond ~64KB so the user can ask that agent to curate it.
mem_dir="$P/.claude/agent-memory"
if [ -d "$mem_dir" ]; then
  oversized=$(du -sk "$mem_dir"/*/ 2>/dev/null | awk '$1 > 64 {print $2}')
  [ -n "$oversized" ] && echo "dev-team: agent memory is getting large in: $oversized — delegate to that agent with: 'Curate your memory: merge or drop stale entries and trim topic files. Do nothing else.'"
fi

# Keep check-in trigger scripts where Orca automations can find them across plugin updates.
if [ -f "$P/$WS/standards/checkins.md" ]; then
  d="$(git -C "$P" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)/dev-team/bin"
  [ "$d" != "/dev-team/bin" ] && mkdir -p "$d" && cp "${CLAUDE_PLUGIN_ROOT}"/bin/* "$d"/ 2>/dev/null
fi
exit 0
