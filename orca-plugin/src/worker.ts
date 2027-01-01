// Looks after the boards of the projects on this machine: the count in the status bar, the list of projects, and what the panel's
// page reads and sends. Orca runs it for as long as the plugin is enabled, because it has a status bar item.
import { execFile } from 'node:child_process'
import { writeFile } from 'node:fs/promises'
import { join } from 'node:path'
import type { OrcaWorkerApi } from 'orca/worker'
import { alive, boardAt, browse, markOf, picture, projectOf, reply, start, type Board } from './boards'
import { askMachine, far, machine, machineNames, type Machine } from './machines'
import type { Away, Click, Project, Projects, Reply } from './protocol'
import { boardsWindow, showWindow, TAB } from './window'

const ms = (name: string, usual: number): number => Number(process.env[name] ?? usual)
const count = (n: number, one: string): string => `${n} ${n === 1 ? one : `${one}s`}`
let stop: () => Promise<void> = async () => {}

export default function activate(orca: OrcaWorkerApi): void {
  const LOOK = ms('DEV_TEAM_LOOK_MS', 2_000) // for a change on a board: reads one file's time, nothing else
  const FIND = ms('DEV_TEAM_FIND_MS', 60_000) // for new projects, and pages that ended
  const HOLD = ms('DEV_TEAM_HOLD_MS', 8_000) // the panel sends a press after 5 seconds; past this its page was closed

  const QUIET = ms('DEV_TEAM_QUIET_MS', 5_000) // the boards' tab says every 2 seconds that it is there
  const FAR = ms('DEV_TEAM_FAR_MS', 20_000) // for the boards on other machines, and three times that when one is off

  const boards = new Map<string, Board>()
  const machines = new Map<string, Machine>()
  const seen = new Map<string, string>()
  const projects = new Map<string, Project>()
  const ids = new Map<string, string>() // each board's project in Orca
  const held = new Map<string, { root: string; click: Click; timer: ReturnType<typeof setTimeout> }>()
  const sent = new Map<string, Promise<Reply>>()
  let own = '' // the boards' own window, while there is one
  let heard = 0
  let nextLook = 0
  let ready = false
  let told = ''
  let bar = ''

  const isHeld = (root: string, ask: string): boolean => [...held.values()].some((h) => h.root === root && h.click.ask === ask)
  const shown = (near = false): Projects => {
    const others = near ? [] : [...machines.values()]
    return {
      ready,
      projects: [...projects.values(), ...others.filter((m) => m.state === 'on').flatMap((m) => m.projects)].map((p) => ({ ...p, asks: p.asks.filter((a) => !isHeld(p.root, a.id)) })),
      away: others.filter((m) => m.state === 'off').map((m): Away => ({ name: m.name, ...(m.seen && { seen: m.seen }), asks: m.projects.reduce((n, p) => n + p.asks.length, 0) })),
      ...(!near && own && { own: true })
    }
  }

  /** Tells the panel and the status bar, when there is something new to say. */
  function tell(): void {
    const now = shown()
    if (JSON.stringify(now) !== told) {
      told = JSON.stringify(now)
      orca.panels.post('projects.changed', now)
    }
    const asks = now.projects.reduce((n, p) => n + p.asks.length, 0)
    const next = {
      id: 'waiting',
      text: asks ? count(asks, 'question') : 'No questions',
      tone: asks ? ('accent' as const) : ('neutral' as const),
      tooltip:
        now.projects.map((p) => `${p.name}${p.machine ? ` on ${p.machine}` : ''}: ${p.problem ? 'its board isn’t answering' : [count(p.asks.length, 'question'), p.tries && `${p.tries} to try`].filter(Boolean).join(', ')}`).join('\n') ||
        'dev-team: no project here has an Owner board'
    }
    if (JSON.stringify(next) !== bar) {
      bar = JSON.stringify(next)
      void orca.host.call('statusBar.update', next).catch((e: Error) => orca.log(`status bar: ${e.message}`))
    }
  }

  async function refresh(b: Board): Promise<void> {
    try {
      projects.set(b.root, await projectOf(b))
    } catch (e) {
      projects.set(b.root, { root: b.root, name: b.name, repo: b.repo, asks: [], tries: 0, waiting: [], people: [], problem: 'Its board isn’t answering.' })
      seen.delete(b.root) // look again soon
      orca.log(`${b.name}: ${(e as Error).message}`)
    }
  }

  /** The projects on this machine that have a board, and their pages kept running. */
  async function find(): Promise<void> {
    const { projects: all } = await orca.host.call('project.list')
    const found = await Promise.all(
      all.filter((p) => p.hostId === 'local' && p.kind === 'git').map(async (p) => {
        const b = await boardAt(p.path)
        if (b) ids.set(b.root, p.id)
        return b
      })
    )
    const on = found.filter((b): b is Board => !!b && !b.down)
    for (const root of [...boards.keys()]) {
      if (!on.some((b) => b.root === root)) [boards, seen, projects].forEach((m) => m.delete(root))
    }
    await Promise.all(
      on.map(async (b) => {
        if (!alive(b) && b.plugin) {
          const wrong = await start(b)
          orca.log(`${b.name}: its page had stopped. ${wrong ? `It didn't start again: ${wrong}` : 'It runs again.'}`)
          b = (await boardAt(b.state.replace(/\/\.git\/dev-team$/, ''))) ?? b
        }
        boards.set(b.root, b)
      })
    )
  }

  /** Reads the boards that changed since the last look. */
  const look = (): Promise<unknown> =>
    Promise.all(
      [...boards.values()].map(async (b) => {
        const mark = await markOf(b)
        if (seen.get(b.root) === mark) return
        seen.set(b.root, mark)
        await refresh(b)
      })
    )

  // One at a time: a slow board is waited for, never asked twice.
  let running: Promise<void> | null = null
  let lastFind = 0
  const round = (): Promise<void> =>
    (running ??= (async () => {
      try {
        if (Date.now() - lastFind >= FIND) {
          await find()
          lastFind = Date.now()
        }
        await look()
        ready = true
        tell()
      } catch (e) {
        orca.log(`looking at the boards: ${(e as Error).message}`)
      } finally {
        running = null
      }
    })())

  /** The boards on other machines. Nothing waits for this: a machine that is off takes its time to say so. */
  let naming: Promise<void> | null = null
  let named = 0
  let trouble = ''
  async function lookFar(now = false): Promise<void> {
    if (Date.now() - named >= FIND) {
      await (naming ??= machineNames()
        .then((names) => {
          trouble = ''
          for (const n of machines.keys()) if (!names.includes(n)) machines.delete(n)
          for (const n of names) if (!machines.has(n)) machines.set(n, machine(n))
        })
        .catch((e: Error) => {
          if (e.message !== trouble) orca.log(`the machines saved in Orca: ${(trouble = e.message)}`)
        })
        .finally(() => ((naming = null), (named = Date.now()))))
    }
    for (const m of machines.values()) if (now || Date.now() >= m.next) void readMachine(m, now)
  }
  const readMachine = (m: Machine, look: boolean): Promise<void> =>
    (m.asking ??= askMachine(m, look, orca.log).finally(() => {
      m.asking = null
      m.next = Date.now() + (m.state === 'on' && !m.missed ? FAR : m.missed === 1 && m.state === 'on' ? FAR / 4 : FAR * 3)
      tell()
    }))

  /** Looks for the boards' own window. Orca is asked only when the tab's page comes or goes: each time costs as much as starting `orca`. */
  async function lookForWindow(): Promise<void> {
    const was = own
    own = await boardsWindow().catch((e: Error) => (orca.log(`the boards' window: ${e.message}`), ''))
    if (!own !== !was) orca.log(own ? 'the boards have a window of their own' : "the boards' own window is closed")
    tell()
  }
  /** A window that is minimized goes quiet too, so then it is looked for once a minute. */
  function listen(): void {
    if (!own || Date.now() - heard < QUIET || Date.now() < nextLook) return
    nextLook = Date.now() + FIND
    void lookForWindow()
  }
  const lookedOnce = lookForWindow()

  const clock = setInterval(() => (void round(), void lookFar(), listen()), LOOK)
  void round()
  void lookFar()

  /** The machine a project is on and its folder there, or nothing for one on this machine. */
  function farOf(root: string): { m: Machine; there: string } | null {
    const m = [...machines.values()].find((x) => root.startsWith(`${x.name}:`))
    return m ? { m, there: root.slice(m.name.length + 1) } : null
  }
  function boardOf(root: string): Board {
    const b = boards.get(root)
    if (!b) throw new Error('that project has no board running')
    return b
  }

  /** Sends a click once, whoever asks for it first: the panel, or the worker for a panel that closed. */
  function act(root: string, click: Click, hold?: string): Promise<Reply> {
    const before = hold && sent.get(hold)
    if (before) return before
    const other = farOf(root)
    const going = other ? far<Reply>(other.m.name, 'board.act', { root: other.there, click }) : (async () => reply(boardOf(root), '/act', click))()
    const after = async (): Promise<void> => {
      const b = boards.get(root)
      if (b) await refresh(b)
      if (other) {
        await other.m.asking // it may have been read just before the click arrived
        await readMachine(other.m, true)
      }
      if (hold) held.delete(hold)
      tell()
    }
    going.then(after, after)
    if (hold) {
      clearTimeout(held.get(hold)?.timer)
      sent.set(hold, going)
      setTimeout(() => sent.delete(hold), 60_000).unref()
    }
    return going
  }
  const actHeld = (hold: string): Promise<unknown> => {
    const h = held.get(hold)
    return h ? act(h.root, h.click, hold).catch((e: Error) => orca.log(`an answer that didn't arrive: ${e.message}`)) : Promise.resolve()
  }
  const actAllHeld = (page = ''): Promise<unknown> => Promise.all([...held.keys()].filter((h) => h.startsWith(page)).map(actHeld))

  orca.panels.handle('projects.get', async ({ first, near, look: again }) => {
    if (first) await actAllHeld(first) // the page that held them was closed
    if (!near) await lookedOnce
    if (first === 'tab') {
      heard = Date.now()
      nextLook = 0
      // A tab that is moved loads again, in its new place. Orca may list the window a moment after that.
      void lookForWindow().then(() => own || setTimeout(() => void lookForWindow(), 1_500).unref())
    }
    if (!near) void lookFar(true)
    // Who is working changes without the board's file, so they are all read again. The panel hears of it when that is done.
    const all = (): Promise<void> => Promise.all([...boards.values()].map(refresh)).then(tell)
    if (!ready) await round()
    else if (near && again) await all()
    else if (!near) void all()
    return shown(near)
  })
  orca.panels.handle('board.state', async ({ root }) => {
    const other = farOf(root)
    if (other) return far<Reply>(other.m.name, 'board.state', { root: other.there })
    return boards.has(root) ? reply(boardOf(root), '/state') : { status: 404, text: '' }
  })
  orca.panels.handle('board.hold', ({ root, hold, click }) => {
    held.set(hold, { root, click, timer: setTimeout(() => void actHeld(hold), HOLD) })
    tell()
    return null
  })
  orca.panels.handle('board.drop', ({ hold }) => {
    clearTimeout(held.get(hold)?.timer)
    held.delete(hold)
    tell()
    return null
  })
  orca.panels.handle('board.act', ({ root, hold, click }) => act(root, click, hold))
  // A session on another machine opens on that machine's screen, where nobody may be looking.
  orca.panels.handle('board.show', ({ root, click }) => (farOf(root) ? { status: 200, text: '{"ok":false}' } : reply(boardOf(root), '/open', click)))
  orca.panels.handle('board.picture', ({ root, path, from }) => {
    const other = farOf(root)
    return other ? far(other.m.name, 'board.picture', { root: other.there, path, from }) : picture(boardOf(root), path, from)
  })
  orca.panels.handle('board.browse', async ({ root }) => {
    const other = farOf(root)
    if (other) return `That board opens on ${other.m.name} only.`
    const wrong = await browse(boardOf(root))
    if (wrong) orca.log(`opening the board: ${wrong}`)
    return wrong && 'The board could not be opened. Try again in a moment.'
  })

  // Plugins can't open their own views; Orca's command can. `local` is the publisher of a folder loaded for development.
  const open = (...view: string[]): Promise<string> =>
    new Promise((done) =>
      execFile(process.env.SHELL || '/bin/sh', ['-lc', 'exec orca plugin open local.dev-team "$0" "$@"', ...view], { timeout: 15_000 }, (e, _out, err) => {
        if (e) orca.log(`opening ${view[0] === '--panel' ? 'the panel' : 'the tab'}: ${err.trim() || e.message}`)
        done(e ? 'The boards could not be opened. Try again in a moment.' : '')
      })
    )
  // Orca opens files in tabs, so the tab is one. It is kept with the board's own files, where Git never sees it, in the project on
  // screen or else the first one.
  async function openTab(): Promise<string> {
    const on = await orca.host.call('workspace.readContext').catch(() => null)
    const all = [...boards.values()]
    const b = all.find((x) => on?.workspaceId?.startsWith(`${ids.get(x.root)}::`)) ?? all[0]
    if (!b) return 'No project on this machine has a board to keep the tab in.'
    const file = join(b.state, TAB)
    await writeFile(file, 'Orca shows the dev-team boards in a tab when this file is open. It is safe to delete.\n')
    return open('--editor', file)
  }
  /** Brings their own window forward. False when it is gone. */
  async function toWindow(): Promise<boolean> {
    if (!own) return false
    const there = await showWindow(own).then(() => true, () => false)
    if (!there) await lookForWindow()
    return there
  }
  orca.panels.handle('boards.open', async () => {
    if (!own) return openTab()
    return (await toWindow()) || !own ? '' : 'Orca could not show the window. Try again in a moment.'
  })
  orca.panels.handle('boards.here', () => {
    heard = Date.now()
    nextLook = 0
    return null
  })

  orca.commands.register('questions.open', async () => {
    if (!(await toWindow())) await open('--panel', 'questions')
  })

  stop = async () => {
    clearInterval(clock)
    await actAllHeld() // Orca is closing, or the plugin is being switched off: the answer was given
  }
}

export const deactivate = (): Promise<void> => stop()
