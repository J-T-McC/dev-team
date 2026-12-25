# Ticket System

How this project uses an external ticket system through its MCP server. `System: none` disables all of it. The plugin's `workflow/tickets.md` sets the rules every setting here obeys (who may touch the system, read once, allowlist out). Tune this file freely — `/dev-team:tickets` walks through changes — and log each change below.

## Connection (active)
- **System:** none *(e.g. `linear`, `jira`, `github`)*
- **Via:** mcp *(`orca` — Orca's built-in Linear client, and `gh` — the GitHub CLI: cheapest, no MCP server, but each is one connection every project on this machine can use. Fine when only this project uses the tracker. **Running several projects?** Use `mcp`, added at local scope (`claude mcp add --scope local`) and logged in to this project's workspace only, so the others cannot reach it.)*
- **MCP server:** _TBD_ *(only for `Via: mcp` — the server name as Claude Code lists it)*
- **Ticket link:** _TBD_ *(where a ticket opens in a browser, with `{id}` for its number, e.g. `https://acme.atlassian.net/browse/{id}`: the Owner board links tickets with it. Linear needs none)*
- **Scope** *(required — the connection is shared by all your projects; this is the only fence)*:
  - **Workspace:** _TBD_ *(Linear: the name in its web address, `linear.app/<name>`; Jira workspace id; GitHub: `owner/repo`)*
  - **Team / project:** _TBD_ *(Linear team key, e.g. `ENG`; Jira project key; GitHub Project number, if used)*
  - **Account:** _TBD_ *(`gh` only: the GitHub login that must be active)*

## Intake (active)
- **Work query:** _TBD_ *(e.g. team `ENG`, label `dev-team`, status `Ready`; GitHub: `assignee:@me label:dev-team`, or a Project number plus its query)*
- **Routing** — ticket type or label → destination:
  - feature → Product Manager (triage: brief, or PRD when the ticket is not enough)
  - bug, chore → Senior Developer fast path (fix record)
  - idea, debt → backlog item
- **On intake, set status to:** _TBD_ *(blank = leave unchanged)*
- **Watch comments:** never *(never | at gates)*

## Status sync (active)
Phase reached → ticket status. Leave a status blank to skip that update.

| Phase | Ticket status |
|---|---|
| Technical Design | In Progress |
| Review | In Review |
| Done | Done |

## Elevation (active)
The allowlist of what leaves the workspace. Anything not listed here stays in documents.
- **Release comment** on the source ticket when a feature reaches Done (Orchestrator), from the template below.
- **New tickets** from backlog items (Product Manager): `bug` with priority high. *(Add rules, e.g. `debt` filed from review follow-ups.)*
- **Cap:** at most one comment per ticket per phase transition.

## Never elevate (active)
Minor findings, question documents, task completion notes, drafts, self-review notes, anything still in progress.

## Templates (active)

Release comment:
```
Released: <feature> — <one-line outcome>.
Review: <recommendation>; follow-ups: <ticket IDs or none>.
Docs: <PRD path>, <review path> @ <head commit>
```

New ticket:
```
Title: <backlog item name>
Body: <What> — <Why not now>. Source: <doc path>
```

## Tuning log

| Date | Change | Why |
|---|---|---|
