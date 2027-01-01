// For the worker's tests: a real board page in a made-up project (tests/board-project.py), with stand-ins for Orca and GitHub:
// nothing here reaches a real project, chat or repository.
import { execFileSync } from 'node:child_process'
import { chmodSync, mkdirSync, mkdtempSync, readFileSync, realpathSync, rmSync, symlinkSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { afterEach, assert, mockHost, mountWorker, type TestWorker } from 'orca/testing'
import * as main from './worker'
import type { Click, Projects } from './protocol'

const REPO = realpathSync(process.env.DEV_TEAM_REPO ?? join(process.cwd(), '..'))
let dir = ''
export let acme = ''
export let worker: TestWorker | undefined

for (const k of Object.keys(process.env)) if (/^(ORCA_|CLAUDE)/.test(k)) delete process.env[k]
Object.assign(process.env, { DEV_TEAM_LOOK_MS: '50', DEV_TEAM_FIND_MS: '400', DEV_TEAM_HOLD_MS: '600', DEV_TEAM_FAR_MS: '300', DEV_TEAM_QUIET_MS: '300', DEV_TEAM_WATCH_POLL: '0' })

export const board = (a: string[], input?: string): string => execFileSync(join(REPO, 'bin/board'), a, { cwd: acme, encoding: 'utf8', input })
export const kept = () => JSON.parse(readFileSync(join(acme, '.git/dev-team/board-page.json'), 'utf8'))
export const server = () => JSON.parse(readFileSync(join(acme, '.git/dev-team/board-page-server.json'), 'utf8'))
export const until = async (what: string, is: () => unknown): Promise<void> => {
  for (let i = 0; i < 200; i++) {
    if (await is()) return
    await new Promise((r) => setTimeout(r, 50))
  }
  assert.fail(`never happened: ${what}. The worker said: ${worker?.logs.join(' | ')}`)
}

export const setFar = (far: object): void => writeFileSync(join(dir, 'far.json'), JSON.stringify(far))
export const openLog = (): string[][] => readFileSync(join(dir, 'open.log'), 'utf8').trim().split('\n').map((l) => JSON.parse(l))
export const setWindow = (w: object): void => writeFileSync(join(dir, 'window.json'), JSON.stringify(w))
export const windowLog = (): string[] => readFileSync(join(dir, 'window.log'), 'utf8').trim().split('\n').map((l) => JSON.parse(l).slice(0, 2).join(' '))
export const farLog = (): any[] => readFileSync(join(dir, 'far.log'), 'utf8').trim().split('\n').map((l) => JSON.parse(l))

export async function open(far?: object): Promise<Projects> {
  dir = realpathSync(mkdtempSync(join(tmpdir(), 'dev-team-plugin-')))
  acme = join(dir, 'acme')
  mkdirSync(join(dir, 'bin'))
  symlinkSync(join(REPO, 'tests/fake-gh'), join(dir, 'bin', 'gh'))
  // Orca, with the other machines in far.json: each request's answer, or the error code the machine gives.
  writeFileSync(
    join(dir, 'bin/orca'),
    `#!/usr/bin/env python3
import json, os, sys
a, d = sys.argv[1:], ${JSON.stringify(dir)}
far = json.load(open(d + '/far.json')) if os.path.exists(d + '/far.json') else {}
if a[:2] == ['environment', 'list']:
    print(json.dumps({'ok': True, 'result': {'environments': [{'name': n} for n in far]}}))
elif a[:3] == ['plugin', 'dev', 'request']:
    name, m = a[4], far[a[a.index('--environment') + 1]]
    open(d + '/far.log', 'a').write(json.dumps([a[a.index('--environment') + 1], name, json.loads(a[a.index('--data') + 1])]) + '\\n')
    if isinstance(m, str):
        print(json.dumps({'ok': False, 'error': {'code': m, 'message': m}})); sys.exit(1)
    print(json.dumps({'ok': True, 'result': {'pluginKey': a[3], 'name': name, 'result': m[name]}}))
elif a[:2] == ['plugin', 'open']:
    open(d + '/open.log', 'a').write(json.dumps(a[2:]) + '\\n')
elif a[0] == 'window':
    # one window or none, by window.json. Orca names a window after its tab, and doesn't say which tab that is.
    w = json.load(open(d + '/window.json')) if os.path.exists(d + '/window.json') else {}
    open(d + '/window.log', 'a').write(json.dumps(a) + '\\n')
    said = lambda ok, x: (print(json.dumps({'ok': ok, 'result' if ok else 'error': x})), sys.exit(0 if ok else 1))
    if a[1] == 'list':
        said(True, {'windows': [{'windowKey': 'main', 'kind': 'main', 'title': 'Main Window', 'live': True}] + ([{'windowKey': 'w1', 'kind': 'tab', 'live': True, 'title': '.git/dev-team/dev-team boards'}] if w.get('open') else [])})
    if a[1] == 'focus' and w.get('open') and a[2] == 'w1': said(True, {'focused': True})
    said(False, {'code': 'window_not_found', 'message': 'not there'})
else:
    os.execv(${JSON.stringify(join(REPO, 'tests/fake-orca'))}, ['orca', *a])
`
  )
  writeFileSync(join(dir, 'bin/shell'), '#!/bin/sh\nshift\nexec /bin/sh -c "$@"\n') // no login shell: it would find the real Orca
  for (const n of ['open', 'xdg-open']) writeFileSync(join(dir, 'bin', n), `#!/bin/sh\necho "$1" >> "${join(dir, 'opened')}"\n`) // no browser
  if (far) setFar(far)
  for (const n of ['orca', 'shell', 'open', 'xdg-open']) chmodSync(join(dir, 'bin', n), 0o755)
  Object.assign(process.env, { PATH: `${join(dir, 'bin')}:${process.env.PATH}`, SHELL: join(dir, 'bin/shell'), FAKE_ORCA_DIR: join(acme, '.orca') })
  execFileSync('python3', [join(REPO, 'tests/board-project.py'), acme])
  board(['up', '--hook'])
  const other = { id: '2', name: 'other', kind: 'git', hostId: 'ssh:x', path: acme }
  const host = mockHost({
    results: {
      'project.list': { projects: [{ id: '1', name: 'acme', kind: 'git', hostId: 'local', path: acme }, { ...other }, { ...other, id: '3', hostId: 'local', path: dir }], truncated: false },
      'statusBar.update': { ok: true },
      'workspace.readContext': { workspaceId: `1::${acme}`, branch: 'main', displayName: 'acme', terminals: [] }
    }
  })
  worker = await mountWorker(main, { host })
  return worker.request('projects.get', { first: 'bar' })
}

afterEach(async () => {
  await worker?.deactivate()
  if (acme) board(['down'])
  if (dir) rmSync(dir, { recursive: true, force: true })
  dir = acme = ''
})

export const bar = () => worker!.host.callsOf('statusBar.update').at(-1) as { text: string; tooltip: string }
export const latest = () => worker!.posts.filter((p) => p.event === 'projects.changed').at(-1)?.payload as Projects
export const opened = () => readFileSync(join(dir, 'opened'), 'utf8').trim()
export const askOf = (id: string) => kept().asks.find((a: any) => a.id === id)
export const act = async (click: Click, hold?: string, root = acme) => JSON.parse((await worker!.request('board.act', { root, click, hold })).text)
