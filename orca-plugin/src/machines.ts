// The other machines saved in Orca (`orca environment list`). Each one's boards come from this same plugin running there, asked
// through Orca's own connection to it, so nothing listens on the network for this. Orca lets `plugin dev request` reach a plugin
// loaded from a folder only, so it has to be loaded that way there too.
import { execFile } from 'node:child_process'
import type { Project, Projects } from './protocol'

const PLUGIN = 'local.dev-team'
export type Machine = {
  name: string
  /** `none`: it answers, but the plugin isn't there. */
  state: 'new' | 'on' | 'off' | 'none'
  seen: number
  missed: number
  next: number
  projects: Project[]
  asking: Promise<void> | null
}
export const machine = (name: string): Machine => ({ name, state: 'new', seen: 0, missed: 0, next: 0, projects: [], asking: null })

export function orca(args: string[], timeout: number): Promise<any> {
  const { ORCA_ENVIRONMENT: _, ORCA_PAIRING_CODE: __, ...env } = process.env
  return new Promise((done, failed) =>
    execFile(process.env.ORCA_CLI_COMMAND || 'orca', [...args, '--json'], { env, timeout, maxBuffer: 8 << 20 }, (e, out) => {
      try {
        const said = JSON.parse(out)
        if (said.ok) return done(said.result)
        failed(Object.assign(new Error(said.error?.message ?? 'it was refused'), { code: said.error?.code }))
      } catch {
        failed(e ?? new Error('Orca said nothing that could be read'))
      }
    })
  )
}

export async function machineNames(): Promise<string[]> {
  return (await orca(['environment', 'list'], 15_000)).environments.map((e: { name: string }) => e.name)
}

const underway = new Map<string, Promise<any>>()
/** Asks the plugin on that machine. The same question isn't asked twice at once: one that is off takes 12 seconds to say so. */
export function far<T>(name: string, request: string, input: Record<string, unknown>): Promise<T> {
  const args = ['plugin', 'dev', 'request', PLUGIN, request, '--data', JSON.stringify(input), '--environment', name]
  const key = args.join('\n')
  const before = request === 'board.act' ? undefined : underway.get(key)
  if (before) return before
  const going = orca(args, 40_000).then((r) => r.result)
  underway.set(key, going)
  const over = (): void => void underway.delete(key)
  going.then(over, over)
  return going
}

/** Reads that machine's boards. One that doesn't answer twice in a row is off. */
export async function askMachine(m: Machine, look: boolean, log: (line: string) => void): Promise<void> {
  try {
    const { projects } = await far<Projects>(m.name, 'projects.get', { near: true, look })
    if (!Array.isArray(projects)) throw new Error('its plugin gave no list of projects')
    m.projects = projects.map((p) => ({ ...p, root: `${m.name}:${p.root}`, machine: m.name }))
    if (m.state !== 'on') log(`${m.name}: reached, ${projects.length} with a board`)
    Object.assign(m, { state: 'on', seen: Date.now(), missed: 0 })
  } catch (e) {
    const { code, message } = e as Error & { code?: string }
    const state = code === 'plugin_not_found' ? 'none' : ++m.missed > 1 || m.state === 'new' ? 'off' : m.state
    if (state !== m.state) log(`${m.name}: ${message}`)
    m.state = state
    if (state === 'none') m.projects = []
  }
}
