// What the panel (panel/projects.js) and the worker (src/worker.ts) say to each other.
export type Ask = {
  id: string
  short: string
  gist: string
  at: number
  who: string
  holds: string[]
  /** False when only the Owner can judge it, so there is no recommended answer. */
  recommend: boolean
  options: { label: string; note: string }[]
  steps: number
  pictures: number
  /** Who spoke last when the Owner asked the team about it. Nobody did on most, and none on a board from before that. */
  talk: '' | 'you' | 'team'
}
export type Person = { id: string; name: string; role: string; variant: number; state: string }
export type Project = {
  root: string
  name: string
  /** The machine it is on, by its name in Orca; nothing for this one. */
  machine?: string
  /** Its Git repository: the same one on two machines is one project. */
  repo: string
  asks: Ask[]
  /** How many things there are to try, and who waits for one of them. */
  tries: number
  waiting: string[]
  people: Person[]
  /** Why its board can't be shown right now. */
  problem?: string
}
/** A machine that can't be reached: when it last was, and what waited there then. */
export type Away = { name: string; seen?: number; asks: number }
export type Projects = {
  ready: boolean
  projects: Project[]
  away: Away[]
  /** You gave the boards' tab a window of its own, and it is open. */
  own?: boolean
}
/** What the board's page would have got from its own server. */
export type Reply = { status: number; text: string }
export type Click = Record<string, unknown>
/** Where the page is open. What it holds is named after it: `bar:123`. */
export type Page = 'bar' | 'tab'

declare module 'orca' {
  interface PluginRequests {
    /** `first` when a page has just loaded, and which: the sidebar's or the tab's; `near` from another machine: only what is on this one, read again with `look`. */
    'projects.get': { input: { first?: Page; near?: boolean; look?: boolean }; output: Projects }
    'board.state': { input: { root: string }; output: Reply }
    /** A press that can still be undone: sent by `board.act`, or by the worker when that doesn't come. */
    'board.hold': { input: { root: string; hold: string; click: Click }; output: null }
    'board.drop': { input: { hold: string }; output: null }
    'board.act': { input: { root: string; hold?: string; click: Click }; output: Reply }
    /** Shows a teammate's session in Orca. */
    'board.show': { input: { root: string; click: Click }; output: Reply }
    /** A part of a picture, in base64, from byte `from`. */
    'board.picture': { input: { root: string; path: string; from: number }; output: { type: string; size: number; data: string } }
    /** Opens the board in the browser: why not, or nothing. */
    'board.browse': { input: { root: string }; output: string }
    /** Shows the boards' own window, or opens their tab: why not, or nothing. */
    'boards.open': { input: Record<string, never>; output: string }
    /** The tab's page is still there. */
    'boards.here': { input: Record<string, never>; output: null }
  }
  interface PluginPanelEvents {
    'projects.changed': Projects
  }
}
