// Each project's Owner board, as bin/board keeps it: where its page runs, what the page shows, and what is sent to it.
import { execFile } from 'node:child_process'
import { readFile, stat } from 'node:fs/promises'
import { request } from 'node:http'
import { join } from 'node:path'
import type { Ask, Click, Person, Project, Reply } from './protocol'

export type Board = { root: string; name: string; repo: string; state: string; port: number; key: string; pid: number; down: boolean; plugin: string }
type Obj = Record<string, any>

/** The board of the project in this folder, or nothing when it never had one. */
export async function boardAt(folder: string): Promise<Board | null> {
  const state = join(folder, '.git', 'dev-team')
  try {
    const s: Obj = JSON.parse(await readFile(join(state, 'board-page-server.json'), 'utf8'))
    if (!s.port || !s.key || !s.root) return null
    // `code` is the plugin's folder, then the time of each of its files.
    const plugin = /^(.+?)(?: \d+)+$/.exec(s.code ?? '')?.[1] ?? ''
    const repo = repoOf(await readFile(join(folder, '.git', 'config'), 'utf8').catch(() => ''))
    return { root: s.root, name: s.project || folder, repo, state, port: s.port, key: s.key, pid: s.pid || 0, down: !!s.down, plugin }
  } catch {
    return null // no board, or its file is being written: the next look finds it
  }
}

/** Where the project comes from, written the same whichever way it was cloned, without any sign-in the address holds. */
export function repoOf(config: string): string {
  const url = /\[remote "origin"\][^[]*?\n\s*url\s*=\s*(\S+)/.exec(config)?.[1] ?? ''
  if (/^(\/|\.|file:|[a-z]:[\\/])/i.test(url)) return '' // a folder on this machine says nothing about another
  return url.replace(/^[a-z+]+:\/\//i, '').replace(/^[^@/]*@/, '').replace(/^([^/:]+):(?!\d+\/)/, '$1/').replace(/(\.git)?\/?$/, '').toLowerCase()
}

/** Changes whenever something is put on the board, answered or withdrawn. */
export async function markOf(b: Board): Promise<string> {
  try {
    const f = await stat(join(b.state, 'board-page.json'))
    return `${b.port} ${b.pid} ${f.mtimeMs} ${f.size}`
  } catch {
    return `${b.port} ${b.pid}`
  }
}

/** One request to the board's page, as its own browser tab makes it. The key stays here: the panel never has it. */
function ask(b: Board, path: string, click?: Click): Promise<{ status: number; type: string; data: Buffer }> {
  const sent = click === undefined ? '' : JSON.stringify(click)
  const more = click && { Origin: `http://127.0.0.1:${b.port}`, 'X-Board': '1', 'Content-Type': 'application/json', 'Content-Length': Buffer.byteLength(sent) }
  return new Promise((done, failed) => {
    const r = request(
      { host: '127.0.0.1', port: b.port, method: click ? 'POST' : 'GET', path, timeout: 20_000, headers: { Cookie: `board${b.port}=${b.key}`, ...more } },
      (res) => {
        const parts: Buffer[] = []
        res.on('data', (p: Buffer) => parts.push(p))
        res.on('end', () => done({ status: res.statusCode ?? 0, type: res.headers['content-type'] ?? '', data: Buffer.concat(parts) }))
        res.on('error', failed)
      }
    )
    r.on('timeout', () => r.destroy(new Error('no answer in 20 seconds')))
    r.on('error', failed)
    r.end(sent)
  })
}

export async function reply(b: Board, path: '/state' | '/act' | '/open', click?: Click): Promise<Reply> {
  const { status, data } = await ask(b, path, click)
  return { status, text: data.toString('utf8') }
}

const PART = 600_000 // an answer to the panel is at most 1 MiB, and base64 adds a third
export async function picture(b: Board, path: string, from: number): Promise<{ type: string; size: number; data: string }> {
  if (!/^\/pic\/q\d+\/\d+$/.test(path)) throw new Error('not a picture on the board')
  const { status, type, data } = await ask(b, path)
  if (status !== 200) throw new Error(`the picture is not there (${status})`)
  return { type, size: data.length, data: data.subarray(from, from + PART).toString('base64') }
}

/** What the list of projects says about it. */
export async function projectOf(b: Board): Promise<Project> {
  const { status, text } = await reply(b, '/state')
  if (status !== 200) throw new Error(text.slice(0, 300))
  const s: Obj = JSON.parse(text)
  const open = s.tests.filter((t: Obj) => t.status !== 'done')
  return {
    root: b.root,
    name: b.name,
    repo: b.repo,
    asks: s.asks.map((a: Obj): Ask => ({
      id: a.id,
      short: a.short,
      gist: a.gist ?? '',
      at: a.at,
      who: a.who,
      holds: a.holds,
      recommend: a.recommend !== false,
      options: a.options.map((o: Obj) => ({ label: o.label, note: o.note ?? '' })),
      steps: a.steps?.length ?? 0,
      pictures: a.pictures?.length ?? 0,
      talk: a.talk?.at(-1)?.by ?? ''
    })),
    tries: open.length,
    waiting: open.filter((t: Obj) => t.status === 'waiting').map((t: Obj) => t.who),
    people: s.people.map((p: Obj): Person => ({ id: p.id, name: p.name, role: p.role, variant: p.variant ?? 0, state: p.state }))
  }
}

export function alive(b: Board): boolean {
  try {
    return b.pid > 0 && process.kill(b.pid, 0)
  } catch (e) {
    return (e as { code?: string }).code === 'EPERM'
  }
}

/** Runs the project's own `board`: what went wrong, or nothing. */
function run(b: Board, ...args: string[]): Promise<string> {
  // A login shell, because an app started from the Dock doesn't have the PATH that finds orca, gh and python3.
  const env = Object.fromEntries(Object.entries(process.env).filter(([k]) => !/^(ORCA_|CLAUDE)/.test(k)))
  return new Promise((done) =>
    execFile(process.env.SHELL || '/bin/sh', ['-lc', 'exec "$0" "$@"', join(b.plugin, 'bin', 'board'), ...args], { cwd: b.root, env, timeout: 30_000 }, (e, _out, err) =>
      done(e ? String(err || e.message).trim().slice(-300) : '')
    )
  )
}
/** Starts a page that ended by itself, as a new session in the project would. One stopped with `board down` stays down. */
export const start = (b: Board): Promise<string> => run(b, 'up', '--hook')
/** Opens the page in the browser, starting it first when it isn't running. */
export const browse = (b: Board): Promise<string> => run(b, 'open')
