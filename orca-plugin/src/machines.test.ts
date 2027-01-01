import { assert, test } from 'orca/testing'
import { repoOf } from './boards'
import { acme, act, bar, farLog, kept, latest, open, setFar, until, worker } from './testboard'

const ask = { id: 'q1', short: 'Keep the tabs?', gist: '', at: 1, who: 'x', holds: [], recommend: true, options: [{ label: 'Yes', note: '' }], steps: 0, pictures: 0, talk: '' as const }
const there = (asks: object[]) => ({ root: 'C:/work/acme', name: 'acme', repo: 'github.com/acme/app', asks, tries: 0, waiting: [], people: [] })
const pc = (asks: object[]) => ({
  'projects.get': { ready: true, projects: [there(asks)], away: [] },
  'board.state': { status: 200, text: '{"project":"acme"}' },
  'board.act': { status: 200, text: '{"ok":true,"how":"chat"}' },
  'board.picture': { type: 'image/png', size: 3, data: 'AAAA' }
})

test('boards on other machines', async () => {
  const off = 'remote_runtime_unavailable'
  await open({ pc: pc([ask]), attic: off, bare: 'plugin_not_found' })
  const w = worker!
  await until('both are in the list', () => latest()?.projects.length === 2 && latest().away.length === 1)
  const [here, far] = latest().projects
  assert.deepEqual([here.machine, far.machine, far.root], [undefined, 'pc', 'pc:C:/work/acme'])
  assert.equal(here.repo, far.repo) // the same project, for the panel
  assert.deepEqual(latest().away, [{ name: 'attic', asks: 0 }]) // `bare` answers, and has no plugin: nothing to say
  assert.equal(bar().text, '5 questions')
  assert.match(bar().tooltip, /^acme: 4 questions, 2 to try\nacme on pc: 1 question$/)

  // Another machine that asks gets only what is here, or two of them would ask each other for ever.
  assert.deepEqual((await w.request('projects.get', { near: true, look: true })).projects.map((p) => p.root), [acme])

  // What its page reads and sends goes there, with the folder as that machine knows it. Nothing of it reaches the board here.
  assert.equal((await w.request('board.state', { root: far.root })).text, '{"project":"acme"}')
  assert.equal((await w.request('board.picture', { root: far.root, path: '/pic/q1/0', from: 0 })).data, 'AAAA')
  assert.match(await w.request('board.browse', { root: far.root }), /opens on pc only/)
  const click = { kind: 'answer', ask: 'q1', choice: 0 }
  await w.request('board.hold', { root: far.root, hold: 'a', click })
  assert.equal(bar().text, '4 questions')
  setFar({ pc: pc([]), attic: off, bare: 'plugin_not_found' })
  assert.equal((await act(click, 'a', far.root)).ok, true)
  assert.deepEqual(farLog().filter((x) => x[1] === 'board.act'), [['pc', 'board.act', { root: 'C:/work/acme', click }]])
  assert.ok(kept().asks.filter((a: any) => a.status === 'open').length === 4)
  await until('it is off the list there', () => latest().projects.find((p) => p.machine)?.asks.length === 0)

  // Switched off: it leaves the list, and says when it was last there. Back on: so is its board.
  setFar({ pc: off, attic: off, bare: 'plugin_not_found' })
  await until('it is away', () => latest().away.some((m) => m.name === 'pc' && m.seen! > Date.now() - 60_000))
  assert.deepEqual(latest().projects.map((p) => p.root), [acme])
  await assert.rejects(w.request('board.state', { root: far.root }))
  setFar({ pc: pc([ask]), attic: off })
  await until('it is back', () => latest().projects.length === 2)
  assert.deepEqual(w.refusals, [])
})

test('the same repository, however it was cloned', () => {
  const at = (url: string) => repoOf(`[core]\n\tbare = false\n[remote "upstream"]\n\turl = https://x.com/a/b\n[remote "origin"]\n\turl = ${url}\n\tfetch = +refs\n`)
  for (const url of ['git@github.com:Acme/app.git', 'https://github.com/acme/app', 'https://me:secret@github.com/acme/app.git', 'ssh://git@github.com/acme/app.git/']) assert.equal(at(url), 'github.com/acme/app')
  for (const url of ['/srv/app.git', '../app', 'file:///srv/app', 'C:/work/app']) assert.equal(at(url), '')
  assert.equal(repoOf(''), '')
})
