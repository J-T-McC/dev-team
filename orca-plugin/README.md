# dev-team in Orca's sidebar (trial)

Shows the Owner boards of all your dev-team projects in Orca's sidebar, and the number of questions in Orca's status bar. The docs explain [how to load and use it](https://dev-team.tysonmccarney.com/board/orca-sidebar/). This page is for working on the plugin.

## Try a change

```sh
orca plugin dev load <this folder>
```

Orca lists what the plugin may do and prints the command that approves it. After that it reloads the plugin whenever a file here changes. Use `unload` in place of `load` to remove it.

## How it works

`panel/index.html` is the board's page (`templates/board-page/index.html`) with two files added: `panel/projects.css` and `panel/projects.js`, which has the list of projects. `panel/tab.html` is the same page for the tab, because Orca tells the two apart by the file's name. `panel/make` builds both. Run it after changing the board's page or either file.

A panel can't reach the network. `src/worker.ts` carries what the page reads and sends to each project's board, which `bin/board` already runs (`src/boards.ts`). It runs in the background for as long as the plugin is on, so an answer is still sent when you close the panel during its 5 seconds to undo. When a board's page stops by itself, the worker starts it again within a minute. One stopped with `board down` stays down.

For another machine, the worker asks the plugin there through Orca's own connection (`orca plugin dev request --environment <server>`, `src/machines.ts`), about every 20 seconds. Links to something that runs there are marked in the panel, since they only open on that machine.

Orca opens files in tabs, so the plugin keeps a small file named `dev-team boards` in a project's `.git/dev-team` folder for its tab. It can't move that tab to a window by itself, because Orca doesn't tell plugins which tab is theirs ([stablyai/orca#46738](https://github.com/stablyai/orca/issues/46738)). They aren't told about windows either. `src/window.ts` asks the `orca` command instead: when the tab's page loads, and when it hasn't been heard for 5 seconds.

## Tests

`tests/orca-plugin.sh` checks that the panel matches the board's page, and tries it in a browser with made-up data. `orca plugin test` runs the worker against a made-up project, with stand-ins for Orca and GitHub.
