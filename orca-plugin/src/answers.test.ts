import { readFileSync } from 'node:fs'
import { join } from 'node:path'
import { assert, test } from 'orca/testing'
import { acme, act, askOf, bar, board, kept, latest, open, opened, server, until, worker } from './testboard'

test('lists each project, and carries what its board shows and is sent', async () => {
  const first = await open()
  const w = worker!

  assert.deepEqual(first.projects.map((p) => p.name), ['acme']) // not the one on another machine, nor the folder with no board
  const [p] = first.projects
  const keep = p.asks[0]
  assert.equal(keep.short, 'Keep deleted invoices for 90 days?')
  assert.equal(p.people.find((x) => x.id === keep.who)?.name, 'Nils')
  assert.match(keep.gist, /^Someone deletes an invoice by mistake/)
  assert.deepEqual(keep.options[1], { label: '30 days', note: 'misses some requests' })
  assert.ok(p.asks.some((a) => a.pictures === 3))
  assert.equal(p.tries, 2)
  assert.equal(bar().text, '4 questions')
  assert.equal(bar().tooltip, 'acme: 4 questions, 2 to try')
  assert.ok(!JSON.stringify(first).includes(server().key)) // the key stays with the worker

  // What the page reads, as its own server gives it.
  const state = await w.request('board.state', { root: acme })
  assert.equal(state.status, 200)
  assert.equal(JSON.parse(state.text).asks.length, 4)
  assert.equal((await w.request('board.state', { root: '/elsewhere' })).status, 404)
  const pic = await w.request('board.picture', { root: acme, path: `/pic/${p.asks.find((a) => a.pictures === 3)!.id}/0`, from: 0 })
  assert.equal(pic.type, 'image/svg+xml')
  assert.equal(Buffer.from(pic.data, 'base64').length, pic.size)
  await assert.rejects(w.request('board.picture', { root: acme, path: '/state', from: 0 }))
  assert.equal(await w.request('board.browse', { root: acme }), '')
  assert.match(opened(), new RegExp(`^http://127.0.0.1:${server().port}/\\?k=`))

  // Undone: it leaves the list while it waits, comes back, and nothing reaches the board.
  await w.request('board.hold', { root: acme, hold: 'a', click: { kind: 'answer', ask: keep.id, choice: 0 } })
  assert.equal(latest().projects[0].asks.length, 3)
  assert.equal(bar().text, '3 questions')
  await w.request('board.hold', { root: acme, hold: 'c', click: { kind: 'about', about: p.asks[1].id, text: 'Why?' } })
  assert.equal(latest().projects[0].asks.length, 3, 'one the Owner asks about stays on the list')
  await w.request('board.drop', { hold: 'c' })
  await w.request('board.drop', { hold: 'a' })
  assert.equal(latest().projects[0].asks.length, 4)
  await new Promise((r) => setTimeout(r, 900))
  assert.equal(askOf(keep.id).status, 'open')

  // Sent: the board has the answer, once, and the coordinator's chat was told.
  const click = { kind: 'answer', ask: keep.id, choice: 0 }
  await w.request('board.hold', { root: acme, hold: 'b', click })
  assert.equal((await act(click, 'b')).ok, true)
  await act(click, 'b')
  assert.equal(askOf(keep.id).status, 'answered')
  assert.equal(kept().inbox.filter((x: any) => x.text === '90 days').length, 1)
  assert.match(readFileSync(join(acme, '.orca/calls.log'), 'utf8'), /agent.*send.*90 days/s)
  await until('it is off the list', () => latest().projects[0].asks.length === 3)

  // Something new on the board shows by itself; something answered elsewhere can't be answered twice.
  board(['ask'], JSON.stringify({ question: 'Use Postgres 18?', situation: 'The app runs on 16.', why: 'It needs a short stop.', options: ['Yes', 'No'] }))
  await until('the new question shows', () => latest().projects[0].asks.length === 4)
  const pg = kept().asks.find((a: any) => a.question === 'Use Postgres 18?').id
  board(['done', pg, '--answer', 'yes'])
  await until('it is gone', () => !latest().projects[0].asks.some((a) => a.id === pg))
  assert.equal((await act({ kind: 'answer', ask: pg, choice: 0 })).ok, false)
  assert.deepEqual(w.refusals, [])
})
