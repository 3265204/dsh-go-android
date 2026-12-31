// Host-only. The runtime test extracts the release layers into a fresh directory.
import assert from 'node:assert/strict'
import { once } from 'node:events'
import { cp, mkdir, writeFile } from 'node:fs/promises'
import { registerHooks } from 'node:module'
import { createServer } from 'node:net'
import { dirname, join, resolve } from 'node:path'
import { createInterface } from 'node:readline'
import { test } from 'node:test'
import { pathToFileURL } from 'node:url'

const root = resolve(process.argv[2])
const moduleDir = join(root, 'opt/dsh-app/phone')
const bridge = join(root, 'var/lib/dsh-app/phone/bridge.json')
const relay = join(moduleDir, 'relay.cjs')
const builtin = {
  serverName: 'phone', dshGoPhoneCaller: true, transport: 'stdio', command: process.execPath, args: [relay, bridge],
}
const mcp = pathToFileURL(join(root, 'opt/dsh/node_modules/@deepseek-ai/dsh-mcp-client/lib/index.js')).href
const hooks = registerHooks({
  load(url, context, next) {
    const result = next(url, context)
    return url === mcp ? { ...result, source: result.source + '\nexport { createTransport };\n' } : result
  },
})
const { createTransport } = await import(mcp)
hooks.deregister()
await mkdir(dirname(bridge), { recursive: true })
// Never overwrite an existing endpoint, even if run outside the test harness.
await writeFile(bridge, 'not JSON', { flag: 'wx' })
await mkdir(moduleDir, { recursive: true })
await cp(new URL('../../src/flutter/android/app/src/main/assets/phone/skills.mjs', import.meta.url),
  join(moduleDir, 'skills.mjs'))
const { nativeBridge } = await import(pathToFileURL(join(moduleDir, 'skills.mjs')))
const { StdioClientTransport } = await import(pathToFileURL(join(root, 'opt/node_modules/@modelcontextprotocol/client/dist/stdio.mjs')))

test('only the built-in phone entry uses the app socket', () => {
  assert.ok(!(createTransport(builtin) instanceof StdioClientTransport))
  for (const overrides of [
    { serverName: 'other' }, { dshGoPhoneCaller: false }, { command: 'node' }, { args: ['other', bridge] },
    { args: [relay, 'other'] }, { args: [relay, bridge, 'extra'] },
  ]) assert.ok(createTransport({ ...builtin, ...overrides }) instanceof StdioClientTransport)
})

test('an invalid endpoint fails closed and reports closure once', async () => {
  const transport = createTransport(builtin)
  let closed = 0
  transport.onclose = () => closed++
  await assert.rejects(transport.start(), /unavailable/)
  await transport.close()
  assert.equal(closed, 1)
  await assert.rejects(transport.send({}), /not connected/)
})

test('safe mode skips the phone connection even with a stale profile', async () => {
  const previous = process.env.DSH_APP_SAFE_MODE
  process.env.DSH_APP_SAFE_MODE = '1'
  try {
    await assert.rejects(createTransport(builtin).start(), /safe mode/)
  } finally {
    if (previous === undefined) delete process.env.DSH_APP_SAFE_MODE
    else process.env.DSH_APP_SAFE_MODE = previous
  }
})

async function serve(t, handle) {
  const sockets = new Set()
  const server = createServer(socket => {
    sockets.add(socket)
    socket.on('close', () => sockets.delete(socket))
    const lines = createInterface({ input: socket })
    let greeted = false
    lines.on('line', text => {
      const row = JSON.parse(text)
      if (!greeted) {
        assert.deepEqual(row, { dshPhone: 1, token: 'fixture' })
        greeted = true
      } else handle(socket, row)
    })
  })
  t.after(() => {
    for (const socket of sockets) socket.destroy()
    server.close()
  })
  server.listen(0, '127.0.0.1')
  await once(server, 'listening')
  await writeFile(bridge, JSON.stringify({
    v: 1, abstract: 'missing-' + process.pid, tcpPort: server.address().port, token: 'fixture',
  }))
}

test('socket handles split messages, closure and cancellation without another process', { timeout: 5000 }, async t => {
  const rows = []
  await serve(t, (socket, request) => {
    assert.equal(request.method, 'ping')
    const reply = id => JSON.stringify({ jsonrpc: '2.0', id, result: {} }) + '\n'
    socket.write(reply(1).slice(0, 4))
    setImmediate(() => socket.end(reply(1).slice(4) + reply(2)))
  })
  const transport = createTransport(builtin)
  const ended = Promise.withResolvers()
  transport.onmessage = row => rows.push(row.id)
  transport.onclose = ended.resolve
  transport.onerror = ended.reject
  await transport.start()
  await transport.send({ jsonrpc: '2.0', id: 1, method: 'ping' })
  await ended.promise
  assert.deepEqual(rows, [1, 2])
  await transport.close()
  await assert.rejects(transport.start())
  const cancelled = createTransport(builtin)
  const pending = cancelled.start()
  await cancelled.close()
  await assert.rejects(pending)
})

test('phone skill calls share a connection and are never replayed after disconnect', { timeout: 5000 }, async t => {
  const ids = []
  const peers = new Set()
  await serve(t, (socket, row) => {
    ids.push(row.id)
    peers.add(socket)
    if (row.id === 2) socket.end()
    else socket.write(JSON.stringify({ jsonrpc: '2.0', id: row.id, result: { op: row.params.op } }) + '\n')
  })
  const client = nativeBridge()
  t.after(() => client.close())
  const first = client.call({ op: 'get' })
  const second = client.call({ op: 'get' })
  assert.deepEqual(await first, { op: 'get' })
  await assert.rejects(second, /UNAVAILABLE/)
  assert.deepEqual(ids, [1, 2])
  assert.equal(peers.size, 1)
  assert.deepEqual(await client.call({ op: 'get' }), { op: 'get' })
  assert.deepEqual(ids, [1, 2, 3])
  assert.equal(peers.size, 2)
  client.close()
  await assert.rejects(client.call({ op: 'get' }), /UNAVAILABLE/)
})
