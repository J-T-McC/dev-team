import { existsSync } from 'node:fs'
import { assert, test } from 'orca/testing'
import { acme, askOf, latest, open, openLog, setWindow, until, windowLog, worker } from './testboard'

const hold = (ask: string, page = 'bar') => worker!.request('board.hold', { root: acme, hold: `${page}:${ask}`, click: { kind: 'later', ask } })

test('an answer given just before the panel or Orca closes still arrives', async () => {
  const { projects } = await open()
  const [a, b, c] = projects[0].asks.map((x) => x.id)
  await hold(a)
  await until('the panel is gone, so the worker sends it', () => askOf(a).status === 'held')
  await hold(b)
  await worker!.request('projects.get', { first: 'bar' })
  await until('the panel is open again: the one before it was closed', () => askOf(b).status === 'held')
  await hold(c)
  await worker!.deactivate()
  assert.equal(askOf(c).status, 'held')
})

test('the tab opens a file Git never sees, and leaves the sidebar its undo', async () => {
  const { projects } = await open()
  const [a, b] = projects[0].asks.map((x) => x.id)
  assert.equal(await worker!.request('boards.open', {}), '')
  const [key, view, file] = openLog()[0]
  assert.deepEqual([key, view, file], ['local.dev-team', '--editor', `${acme}/.git/dev-team/dev-team boards`])
  assert.ok(existsSync(file))
  await hold(a)
  await hold(b, 'tab')
  await worker!.request('projects.get', { first: 'tab' })
  assert.equal(askOf(b).status, 'held') // the tab before this one was closed
  assert.equal(askOf(a).status, 'open') // the sidebar is still there, and can take it back
  await worker!.request('board.drop', { hold: `bar:${a}` })
  await new Promise((r) => setTimeout(r, 800))
  assert.equal(askOf(a).status, 'open')
})

test('the boards have a window of their own: it is noticed, shown, and missed when it closes', async () => {
  assert.equal((await open()).own, undefined)
  // you moved the tab to a window, so its page loads again there
  setWindow({ open: true })
  assert.equal((await worker!.request('projects.get', { first: 'tab' })).ready, true)
  await until('the sidebar hears of it', () => latest()?.own)
  assert.equal(await worker!.request('boards.open', {}), '')
  assert.equal(windowLog().at(-1), 'window focus')
  // while its page is there, Orca isn't asked again and again
  const asked = windowLog().length
  for (let i = 0; i < 8; i++) await new Promise((r) => setTimeout(r, 100)).then(() => worker!.request('boards.here', {}))
  assert.equal(windowLog().length, asked)
  setWindow({})
  await until('it closed', () => !latest().own)
  assert.equal(await worker!.request('boards.open', {}), '')
  assert.equal(openLog().length, 1) // the tab
})
