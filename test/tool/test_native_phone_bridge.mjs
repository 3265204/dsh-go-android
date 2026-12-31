// Read the real Android bridge's capabilities. Deliberately never invoke a phone tool.
import assert from 'node:assert/strict'
import { mkdir, mkdtemp, readFile, rm } from 'node:fs/promises'
import { resolve, join } from 'node:path'
import { pathToFileURL } from 'node:url'

async function test() {
  const root = resolve(process.argv[2])
  const moduleDir = join(root, 'opt/dsh-app/phone')
  const relay = join(moduleDir, 'relay.cjs')
  const bridge = join(root, 'var/lib/dsh-app/phone/bridge.json')
  const overlay = await readFile(join(moduleDir, 'phone.patch.yml'), 'utf8')
  for (const value of [relay, bridge, 'dshGoPhoneCaller: true', join(moduleDir, 'skills.mjs')]) {
    assert.ok(overlay.includes(value), 'missing native phone integration ' + value)
  }
  const home = await mkdtemp(join(root, 'phone-fixture-'))
  try {
    process.env.DSH_HOME = home
    const { guestPhoneNames } = await import(pathToFileURL(join(moduleDir, 'skills.mjs')))
    assert.deepEqual(await guestPhoneNames(), [])
    for (const name of ['phone-test', 'other', 'phone-']) await mkdir(join(home, 'skills', name), { recursive: true })
    assert.deepEqual(await guestPhoneNames(), ['phone-test'])
  } finally {
    await rm(home, { recursive: true })
  }
  const { phoneTransport } = await import(pathToFileURL(join(root, 'opt/node_modules/@dsh-go/tools/phone-bridge.mjs')))
  const transport = phoneTransport({
    transport: 'stdio', serverName: 'phone', dshGoPhoneCaller: true, command: process.execPath, args: [relay, bridge],
  })
  const responses = new Map()
  const done = Promise.withResolvers()
  transport.onmessage = row => {
    if (row.id) responses.set(row.id, row.result)
    if (responses.size === 3) done.resolve()
  }
  transport.onclose = done.resolve
  const timer = setTimeout(done.resolve, 10000)
  try {
    await transport.start()
    for (const [id, method] of [[1, 'initialize'], [2, 'ping'], [3, 'tools/list']]) {
      await transport.send({ jsonrpc: '2.0', id, method, params: {} })
    }
    await done.promise
    assert.equal(responses.size, 3, 'incomplete Android phone bridge handshake')
    assert.equal(responses.get(1)?.capabilities?.experimental?.['dsh-go/phone-caller']?.runLifecycle, 1)
    assert.deepEqual(responses.get(2), {})
    assert.ok(Array.isArray(responses.get(3)?.tools))
    console.log('PASS Android phone socket, native skill directory and read-only MCP handshake')
  } finally {
    clearTimeout(timer)
    await transport.close()
  }
}
await test().catch(error => { console.error(error.stack); process.exitCode = 1 })
