import { assert, test } from 'orca/testing'
import { bar, board, latest, open, server, until, worker } from './testboard'

test('brings back a page that stopped, and leaves one that was switched off', async () => {
  await open()
  // The page ends by itself: it is started again, at the same address. Stopped with `board down`: it stays down.
  const { pid, port } = server()
  process.kill(pid, 'SIGKILL')
  await until('the page runs again', () => server().pid && server().pid !== pid)
  assert.equal(server().port, port)
  await until('and answers', () => latest().projects[0]?.asks.length === 4 && !latest().projects[0].problem)
  board(['down'])
  await until('a board that is switched off is not listed', () => latest().projects.length === 0)
  assert.equal(bar().text, 'No questions')
  assert.deepEqual(worker!.refusals, [])
})

