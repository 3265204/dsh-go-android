// Run with the APK's Node from the Android test app's private directory after
// one normal start. Read installed code only. Use a fresh HOME, a separate
// server and a loopback-only model fixture. Never use an existing app session.
import assert from 'node:assert/strict'
import { spawn } from 'node:child_process'
import { createHash, randomUUID } from 'node:crypto'
import { once } from 'node:events'
import { mkdir, mkdtemp, readFile, rm, writeFile } from 'node:fs/promises'
import { createServer } from 'node:http'
import { createServer as createSocket } from 'node:net'
import { join, resolve } from 'node:path'
import { setTimeout as wait } from 'node:timers/promises'

assert.equal(process.platform, 'android')
assert.equal(process.arch, 'arm64')
const root = resolve('files/runtime/rootfs')
const engine = join(root, 'opt/dsh')
const overlay = join(root, 'opt/dsh-app')
const tmp = await mkdtemp(resolve('cache/dsh-smoke-'))
const home = join(tmp, 'root')
const cwd = join(home, 'workspace')
const settings = join(tmp, 'test.patch.yml')
const loopback = '127.0.0.1'
let prompts = 0
let leaked = false
const memoryCanary = 'transientMemory' + randomUUID().replaceAll('-', '')

const model = createServer(async (req, res) => {
  if (req.method !== 'POST' || !req.url.startsWith('/v1/messages')) {
    res.writeHead(404)
    return res.end()
  }
  const chunks = []
  for await (const chunk of req) chunks.push(chunk)
  const body = JSON.parse(Buffer.concat(chunks))
  if (JSON.stringify(body).includes(memoryCanary)) leaked = true
  if (JSON.stringify(body.messages).includes('arm64fixture')) prompts++
  const text = 'ondevicefixture'
  const message = {
    id: 'msg_' + randomUUID(), type: 'message', role: 'assistant', content: [], model: body.model,
    stop_reason: null, stop_sequence: null, usage: { input_tokens: 10, output_tokens: 0 },
  }
  if (!body.stream) {
    res.writeHead(200, { 'content-type': 'application/json' })
    return res.end(JSON.stringify({ ...message, stop_reason: 'end_turn', content: [{ type: 'text', text }] }))
  }
  res.writeHead(200, { 'content-type': 'text/event-stream' })
  for (const item of [
    { type: 'message_start', message },
    { type: 'content_block_start', index: 0, content_block: { type: 'text', text: '' } },
    { type: 'content_block_delta', index: 0, delta: { type: 'text_delta', text } },
    { type: 'content_block_stop', index: 0 },
    { type: 'message_delta', delta: { stop_reason: 'end_turn', stop_sequence: null }, usage: { output_tokens: 3 } },
    { type: 'message_stop' },
  ]) res.write('event: ' + item.type + '\ndata: ' + JSON.stringify(item) + '\n\n')
  res.end()
})

let child
async function stop() {
  if (!child || child.exitCode !== null || child.signalCode !== null) return
  const done = once(child, 'exit')
  child.kill('SIGTERM')
  const timer = setTimeout(() => child.kill('SIGKILL'), 5000)
  try {
    await done
  } finally {
    clearTimeout(timer)
  }
}

async function start({ recovery = false } = {}) {
  const socket = createSocket().listen(0, loopback)
  await once(socket, 'listening')
  const port = socket.address().port
  await new Promise(done => socket.close(done))
  const url = 'http://' + loopback + ':' + port
  const base = 'http://' + loopback + ':' + model.address().port
  await writeFile(settings, '- id: llm-deepseek\n  config:\n    baseURL: ' + base + '\n')
  const args = [
    '--expose-internals', join(engine, 'node_modules/@deepseek-ai/dsh/lib/bin.js'), 'web',
    '--patch', join(overlay, 'auth/auth.patch.yml'), '--patch', join(overlay, 'search.patch.yml'),
    '--patch', settings, '--patch', join(engine, 'android.patch.yml'), '--patch', join(overlay, 'privacy.patch.yml'),
    '--host', loopback, '--port', String(port), '--no-open',
  ]
  const env = {
    ANDROID_ROOT: '/system', ANDROID_DATA: '/data', PATH: '/system/bin', HOME: home, TMPDIR: tmp,
    DSH_HOME: join(home, '.dsh'), DSH_GO_RUNTIME_ROOT: tmp,
    DSH_APP_WORKSPACE_RECOVERY: recovery ? '1' : '0',
    DEEPSEEK_API_KEY: 'fixture-only', DEEPSEEK_BASE_URL: base,
  }
  child = spawn(process.execPath, args, { cwd, env, stdio: ['ignore', 'pipe', 'pipe'] })
  const launchToken = await new Promise((accept, reject) => {
    let output = ''
    const timer = setTimeout(() => reject(Error('DSH startup timed out')), 60000)
    child.once('exit', code => {
      clearTimeout(timer)
      reject(Error('DSH exited during startup, code ' + code))
    })
    child.once('error', reject)
    for (const stream of [child.stdout, child.stderr]) stream.on('data', part => {
      if (output == null) return
      output = (output + part).slice(-65536)
      const match = output.match(/[?&#]token=([A-Za-z0-9._~%-]+)[\s\u001b"'&]/)
      if (match) {
        clearTimeout(timer)
        output = null
        accept(match[1])
      }
    })
  })
  const login = await fetch(url + '/?token=' + launchToken, { redirect: 'manual' })
  assert.ok([302, 303].includes(login.status))
  const cookie = login.headers.getSetCookie()[0].split(';')[0]
  const page = await fetch(url + '/', { headers: { cookie } })
  assert.equal(page.status, 200)
  assert.match(page.headers.get('content-type'), /text\/html/)
  assert.ok((await page.text()).includes('__DSH_BOOT__'), 'browser module table absent')
  const rpc = async (method, args = {}) => {
    const rpcId = randomUUID()
    const res = await fetch(url + '/api/' + method, {
      method: 'POST', headers: { cookie, 'content-type': 'application/json' },
      body: JSON.stringify({ type: 'client-request', method, rpcId, payload: { args } }),
      signal: AbortSignal.timeout(20000),
    })
    if (res.status !== 200) throw Error(method + ' HTTP ' + res.status)
    const body = await res.json()
    if (!body.result?.ok) throw Error(method + ' ' + body.result?.error?.code)
    assert.equal(body.rpcId, rpcId)
    return body.result.value
  }
  rpc.upload = async (query, bytes) => {
    const res = await fetch(url + '/api/session/uploadFileBinary?' + new URLSearchParams(query), {
      method: 'POST', headers: { cookie, 'content-type': 'application/octet-stream' },
      body: bytes, signal: AbortSignal.timeout(20000),
    })
    assert.equal(res.status, 200)
    const body = await res.json()
    if (!body.ok) throw Error('binary upload ' + body.error?.code)
    return body.value
  }
  return rpc
}

async function verify() {
  await mkdir(cwd, { recursive: true })
  await mkdir(join(home, '.dsh'), { recursive: true })
  await writeFile(join(cwd, '中文 space.txt'), 'native file canary\n')
  model.listen(0, loopback)
  await once(model, 'listening')
  const rpc = await start()
  assert.ok((await rpc('settings/describe')).namespaces)
  assert.ok((await rpc('models/catalog')).groups)
  assert.ok((await rpc('llm/listProviders')).length > 0)
  const bundles = await rpc('pluginManager/listBundles')
  assert.ok(bundles.length > 0)
  assert.ok((await rpc('pluginInventory/list')).entries.length > 0)
  const profile = join(home, '.dsh/profiles/web/package.json')
  const before = await readFile(profile, 'utf8')
  for (const [operation, args] of [
    ['installBundle', { spec: './absent.tgz' }],
    ['updateBundle', { name: 'not-installed', version: '1.0.0' }],
    ['removeBundle', { name: 'not-installed' }],
  ]) await assert.rejects(rpc('pluginManager/' + operation, args), /plugin-manager\/install-unavailable/)
  assert.equal(await readFile(profile, 'utf8'), before)
  console.log('Browser frontend, models, plugin inventory and package-manager refusal passed')

  const { sessionId } = await rpc('session/create', { request: { cwd } })
  assert.ok(sessionId)
  const name = '原生 notes.txt'
  const bytes = Buffer.from('中文 attachment fixture\n')
  const binary = await rpc.upload({ sessionId, name }, bytes)
  const inline = await rpc('fileUploads/upload', { agentId: sessionId, request: { name, data: bytes.toString('base64') } })
  assert.ok(binary.receiptId && inline.receiptId)
  assert.notEqual(binary.receiptId, inline.receiptId)
  assert.equal(binary.file.name, name)
  assert.equal(binary.file.bytes, bytes.length)
  assert.ok(binary.file.attachmentId)
  assert.deepEqual(binary.file, inline.file)
  await assert.rejects(rpc.upload({ sessionId: 'absent', name }, bytes), /session\/not-found/)
  // A 1x1 transparent-channel PNG. Admission decodes and may transcode it.
  const png = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=', 'base64')
  const pixel = { name: '像素.png', mediaType: 'image/png' }
  // Reject an unsupported format before reading the body, then reuse the client.
  await assert.rejects(rpc.upload({ sessionId, ...pixel, mediaType: 'image/bmp' }, png), /session\/attachment-invalid/)
  const { image } = await rpc.upload({ sessionId, ...pixel }, png)
  assert.equal(image.width, 1)
  assert.equal(image.height, 1)
  assert.equal(image.name, pixel.name)
  await assert.rejects(rpc.upload({ sessionId, ...pixel }, Buffer.from('broken')), /session\/attachment-invalid/)
  const file = { workspaceFileScopeId: sessionId, path: '中文 space.txt', range: { offset: 1, limit: 20 } }
  assert.equal((await rpc('directoryPicker/list', { path: cwd })).path, cwd)
  const listing = await rpc('workspaceFiles/list', { workspaceFileScopeId: sessionId, path: '.' })
  assert.ok(listing.entries.some(e => e.name === file.path))
  assert.ok(JSON.stringify(await rpc('workspaceFiles/read', file)).includes('native file canary'))
  await assert.rejects(rpc('workspaceFiles/read', { ...file, path: 'missing.txt' }), /not-found/)
  await assert.rejects(rpc('session/search', { request: { query: '' } }), /bad-request/)
  const request = { sessionId, requestId: randomUUID(), mode: 'queue', content: [{ type: 'text', text: 'arm64fixture' }] }
  await assert.rejects(rpc('session/prompt', {
    request: { ...request, requestId: randomUUID(), content: [{ type: 'text', text: '   ' }] },
  }), /bad-request/)
  // This local model is a custom endpoint. Neither the model nor the stored
  // history may receive automatic memory even when a client offers it.
  const crossChatMemoryV1 = JSON.stringify({
    provider: 'deepseek-official', model: 'deepseek-flash', items: [{ key: 'example', text: memoryCanary }],
  })
  await rpc('session/prompt', { request: { ...request, crossChatMemoryV1 } })
  const lookup = { request: { query: 'ondevicefixture' } }
  let found = false
  for (let attempt = 0; attempt < 50; attempt++) {
    await wait(400)
    found = (await rpc('session/search', lookup)).items.some(row => row.sessionId === sessionId)
    if (found) break
  }
  assert.ok(found && prompts > 0, 'loopback model reply not indexed')
  const inlineImage = { type: 'image', ...pixel, data: png.toString('base64') }
  const broken = { ...inlineImage, data: Buffer.from('broken').toString('base64') }
  await assert.rejects(rpc('session/prompt', {
    request: { ...request, requestId: randomUUID(), content: [request.content[0], broken] },
  }), /session\/attachment-invalid/)
  request.content.push({ type: 'file', receiptId: binary.receiptId }, inlineImage)
  await rpc('session/prompt', { request: { ...request, requestId: randomUUID() } })
  // Let the next turn claim the receipt before checking that it cannot be used twice.
  for (let attempt = 0; attempt < 50; attempt++) {
    const row = (await rpc('session/list', { _request: {} })).items.find(r => r.sessionId === sessionId)
    if (row && !row.running && prompts > 1) break
    await wait(400)
  }
  await assert.rejects(rpc('session/prompt', {
    request: { ...request, requestId: randomUUID() },
  }), /session\/attachment-invalid/)
  const title = 'Native ARM64'
  assert.equal((await rpc('session/rename', { request: { sessionId, title } })).title, title)
  const archive = { request: { sessionId } }
  assert.ok((await rpc('workspace/archiveSession', archive)).archivedSessionIds.includes(sessionId))
  assert.ok(!(await rpc('workspace/unarchiveSession', archive)).archivedSessionIds.includes(sessionId))
  await stop()
  const resumed = await start()
  const rows = (await resumed('session/list', { _request: {} })).items
  assert.equal(rows.length, 1)
  assert.equal(rows[0].sessionId, sessionId)
  assert.equal(rows[0].cwd, cwd)
  const history = await resumed('session/page', {
    request: { address: { kind: 'session', sessionId }, throughSeq: rows[0].projections.asOfSeq },
  })
  assert.ok(JSON.stringify(history.records).includes(name))
  assert.ok(JSON.stringify(history.records).includes(image.attachmentId))
  const stored = await resumed('session/attachment', { request: { sessionId, attachment: image } })
  const decoded = Buffer.from(stored.data, 'base64')
  assert.equal(decoded.length, image.bytes)
  assert.equal('sha256:' + createHash('sha256').update(decoded).digest('hex'), image.attachmentId)
  console.log('Image admission, malformed data rejection and normalized bytes after restart passed')
  console.log('Binary and inline uploads, duplicate content, one-use receipts and durable file reference passed')
  assert.equal(rows[0].projections.values.title, title)
  assert.ok((await resumed('session/search', lookup)).items.some(row => row.sessionId === sessionId))
  assert.equal(leaked, false)
  assert.deepEqual((await resumed('session/search', { request: { query: memoryCanary } })).items, [])
  console.log('ARM64 chat, files, search, transient memory exclusion, archive and restart passed')
  await stop()
  const storage = join(home, '.dsh/storages')
  const original = join(storage, 'workspace.json')
  const alternate = join(storage, 'dsh_go_workspace_recovery.json')
  const normal = await readFile(original)
  const damaged = Buffer.from('interrupted write')
  await writeFile(original, damaged)
  const recovery = await start({ recovery: true })
  const recovered = (await recovery('session/list', { _request: {} })).items
  assert.ok(recovered.some(row => row.sessionId === sessionId))
  assert.equal(JSON.parse(await readFile(alternate, 'utf8')).unit.name, 'dsh_go_workspace_recovery')
  assert.deepEqual(await readFile(original), damaged)
  await stop()
  await writeFile(original, normal)
  const restored = await start()
  assert.ok((await restored('session/list', { _request: {} })).items.some(row => row.sessionId === sessionId))
  console.log('Workspace recovery and return to the main index passed')
}

try {
  await verify()
} catch (error) {
  // Some Android launchers do not show uncaught Node exceptions on stderr.
  console.error(error.message)
  process.exitCode = 1
} finally {
  model.close()
  model.closeAllConnections()
  await stop()
  await rm(tmp, { recursive: true, force: true })
}
