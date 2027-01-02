// Run on the ARM64 test app after one normal start, or on Linux against the
// extracted layers for the chat regression. Use a fresh HOME and a loopback model.
import assert from 'node:assert/strict'
import { spawn } from 'node:child_process'
import { createHash, randomUUID } from 'node:crypto'
import { once } from 'node:events'
import { existsSync } from 'node:fs'
import { cp, mkdir, mkdtemp, readdir, readFile, rm, writeFile } from 'node:fs/promises'
import { createServer } from 'node:http'
import { createServer as createSocket } from 'node:net'
import { join, resolve } from 'node:path'
import { setTimeout as wait } from 'node:timers/promises'
import { zstdCompressSync, zstdDecompressSync } from 'node:zlib'

const chatOnly = process.argv[2] === '--phone-chat'
const hostChat = chatOnly && process.platform === 'linux'
if (!hostChat) {
  assert.equal(process.platform, 'android')
  assert.equal(process.arch, 'arm64')
}
const root = hostChat ? resolve(process.argv[3]) : resolve('files/runtime/rootfs')
const engine = join(root, 'opt/dsh')
const overlay = join(root, 'opt/dsh-app')
const safeOverlay = join(root, 'var/lib/dsh-app/safe-mode/overlay.patch.yml')
const tmp = await mkdtemp(join(hostChat ? root : resolve('cache'), 'dsh-smoke-'))
const home = join(tmp, 'root')
const cwd = join(home, 'workspace')
const settings = join(tmp, 'test.patch.yml')
const loopback = '127.0.0.1'
let nextTool
let prompts = 0
let blocked = false
let disconnected = false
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
  if (body.stream && !blocked && JSON.stringify(body.messages).includes('cancel-fixture')) {
    blocked = true
    const timeout = setTimeout(() => res.end(), 30000)
    res.once('close', () => { clearTimeout(timeout); disconnected = true })
    res.writeHead(200, { 'content-type': 'text/event-stream' })
    res.write(': waiting\n\n')
    return
  }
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
  if (nextTool && JSON.stringify(body.messages).includes(nextTool.marker)) {
    assert.ok(body.tools.some(tool => tool.name === 'bash'))
    const input = { command: nextTool.command, description: 'Write a number in the temporary workspace',
      sandbox_permissions: 'danger-full-access', justification: 'Run the isolated Android Python fixture' }
    nextTool = null
    for (const item of [
      { type: 'message_start', message },
      { type: 'content_block_start', index: 0, content_block: { type: 'tool_use', id: 'toolu_' + randomUUID(), name: 'bash', input: {} } },
      { type: 'content_block_delta', index: 0, delta: { type: 'input_json_delta', partial_json: JSON.stringify(input) } },
      { type: 'content_block_stop', index: 0 },
      { type: 'message_delta', delta: { stop_reason: 'tool_use', stop_sequence: null }, usage: { output_tokens: 32 } },
      { type: 'message_stop' },
    ]) res.write('event: ' + item.type + '\ndata: ' + JSON.stringify(item) + '\n\n')
    return res.end()
  }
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

let link
async function eventually(test, message) {
  for (let attempt = 0; attempt < 50; attempt++) {
    if (await test()) return
    await wait(400)
  }
  assert.fail(message)
}

// Match the Dart client's ready handshake and live subscription on the same socket.
async function connectMux(url, cookie) {
  const { WebSocket } = await import(join(root, 'opt/node_modules/ws/wrapper.mjs'))
  const socket = new WebSocket(url.replace('http:', 'ws:') + '/api/remote.mux', { headers: { cookie, Origin: url } })
  const frames = []
  let failed
  socket.on('message', data => frames.push(JSON.parse(data.toString())))
  socket.on('error', error => { failed = error })
  const open = (endpoint, args) => {
    const streamId = randomUUID()
    socket.send(JSON.stringify({ type: 'open', streamId, endpoint, payload: { args } }))
    return streamId
  }
  function received(id, type) {
    if (failed) throw failed
    return frames.some(f => f.type === 'item' && f.streamId === id && f.value?.type === type)
  }
  try {
    await once(socket, 'open', { signal: AbortSignal.timeout(10000) })
    const events = open('$events', {})
    await eventually(() => received(events, 'ready'), 'WebSocket did not become ready')
    return { socket, open, received, frames }
  } catch (error) {
    socket.terminate()
    throw error
  }
}

async function search(url, cookie, { request }) {
  const { socket, open, received, frames } = await connectMux(url, cookie)
  try {
    const id = open('session/searchStream', { request: { archived: 'include', ...request } })
    await eventually(() => {
      const error = frames.find(f => f.streamId === id && f.type === 'error')
      if (error) throw Error('session/searchStream ' + error.error?.code)
      return received(id, 'done')
    }, 'search did not finish')
    const replies = frames.filter(f => f.streamId === id && f.type === 'item').map(f => f.value)
    assert.equal(replies.at(-1).available, true)
    return { items: replies.flatMap(f => f.items ?? []), complete: replies.at(-1).complete }
  } finally {
    socket.terminate()
  }
}

async function follow(url, cookie, sessionId) {
  const { socket, open, received, frames } = await connectMux(url, cookie)
  link = socket
  const stream = open('session/follow', { request: { address: { kind: 'session', sessionId }, assistantStream: true } })
  await eventually(() => received(stream, 'snapshot'), 'session snapshot not received')
  return {
    streamed: () => received(stream, 'assistant-stream') && frames.some(f =>
      f.streamId === stream && f.value?.type === 'assistant-stream' &&
      f.value.frame.chunk?.type === 'text-delta' && f.value.frame.chunk.text === 'ondevicefixture'),
    has: text => frames.some(f => f.streamId === stream && JSON.stringify(f.value).includes(text)),
  }
}

let child
async function stop() {
  link?.terminate()
  link = null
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

async function start({ recovery = false, safe = false, registry, phone = false, dshHome = join(home, '.dsh') } = {}) {
  const socket = createSocket().listen(0, loopback)
  await once(socket, 'listening')
  const port = socket.address().port
  await new Promise(done => socket.close(done))
  const url = 'http://' + loopback + ':' + port
  const base = 'http://' + loopback + ':' + model.address().port
  const source = registry ? '- id: plugin-manager\n  config:\n    registry: ' + registry + '\n    fallbackRegistries: []\n' : ''
  // Load the real skill hook without the MCP transport or a connection to a user's phone.
  const skills = phone ? '- insert:\n    - id: dsh-app-phone-skills\n      name: ' +
    JSON.stringify(join(overlay, 'phone/skills.mjs')) + '\n' : ''
  const privacy = hostChat ? '- id: session-log-deepseek\n  config:\n    enabled: false\n' : ''
  await writeFile(settings, source + skills + privacy + '- id: llm-deepseek\n  config:\n    baseURL: ' + base + '\n')
  const profile = safe
    ? ['--profile', 'dsh-app-safe', '--from-default-profile', 'web', '--patch', safeOverlay]
    : ['web', '--patch', join(overlay, 'auth/auth.patch.yml'), '--patch', join(overlay, 'search.patch.yml')]
  const args = [
    '--expose-internals', ...(safe || hostChat ? [] : ['--import', join(root, 'opt/node_modules/@dsh-go/tools/tools.mjs')]),
    join(engine, 'node_modules/@deepseek-ai/dsh/lib/bin.js'), ...(hostChat ? ['web'] : profile),
    '--patch', settings, '--patch', join(engine, 'android.patch.yml'),
    ...(hostChat ? [] : ['--patch', join(overlay, 'privacy.patch.yml')]),
    '--host', loopback, '--port', String(port), '--no-open',
  ]
  const env = {
    ...(hostChat ? { PATH: process.env.PATH } : { ANDROID_ROOT: '/system', ANDROID_DATA: '/data', PATH: '/system/bin' }),
    HOME: home, TMPDIR: tmp,
    DSH_HOME: dshHome, DSH_GO_RUNTIME_ROOT: tmp,
    DSH_APP_WORKSPACE_RECOVERY: recovery ? '1' : '0',
    DEEPSEEK_API_KEY: 'fixture-only', DEEPSEEK_BASE_URL: base,
  }
  if (safe) {
    env.DSH_APP_ORIGINAL_HOME = env.DSH_HOME
    env.DSH_HOME = join(tmp, 'safe/home')
    env.DSH_AGENTS_HOME = join(tmp, 'safe/agents')
    env.DSH_APP_SAFE_MODE = '1'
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
    const office = method === 'officeKit/render'
    const res = await fetch(url + '/api/' + method, {
      method: 'POST', headers: { cookie, 'content-type': 'application/json' },
      body: JSON.stringify({ type: 'client-request', method, rpcId, payload: { args } }),
      signal: AbortSignal.timeout(office ? 150000 : method.startsWith('pluginManager/') ? 120000 : 20000),
    })
    if (res.status !== 200) throw Error(method + ' HTTP ' + res.status)
    const form = office && res.headers.get('content-type')?.includes('multipart/form-data') ? await res.formData() : null
    const body = form ? JSON.parse(form.get('metadata')) : await res.json()
    if (!body.result?.ok) throw Error(method + ' ' + body.result?.error?.code)
    assert.equal(body.rpcId, rpcId)
    if (form) {
      assert.equal(body.attachments.length, 1)
      const { path, codec, part } = body.attachments[0]
      assert.deepEqual(path, ['data'])
      assert.equal(codec, 'bytes')
      body.result.value.data = Buffer.from(await form.get(part).arrayBuffer())
    }
    return body.result.value
  }
  rpc.mux = () => connectMux(url, cookie)
  rpc.search = args => search(url, cookie, args)
  rpc.follow = sessionId => follow(url, cookie, sessionId)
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

async function verifyChat(rpc, sessionId, preset) {
  if (preset) {
    const { result } = await rpc('commands/execute', {
      agentId: sessionId, line: '/permission ' + preset, submittedAttachments: [],
    })
    assert.equal(result.kind, 'success')
  }
  const stream = await rpc.follow(sessionId)
  const content = [{ type: 'text', text: '你好啊' }]
  const request = { sessionId, requestId: randomUUID(), mode: 'queue', content }
  assert.equal((await rpc('session/prompt', { request })).accepted, true)
  let events
  await eventually(async () => {
    const projection = await rpc('session/projections', { request: { sessionId } })
    if (preset) assert.equal(projection.values.permissions.currentValue, preset)
    const history = await rpc('session/events', {
      request: { address: { kind: 'session', sessionId }, throughSeq: projection.asOfSeq },
    })
    events = history.records.filter(row => row.type === 'event').map(row => row.event)
    const end = events.find(event => event.type === 'turn/end')
    if (!end) return false
    assert.equal(end.data.reason.kind, 'completed', end.data.reason.error?.message)
    return stream.streamed()
  }, 'phone chat did not complete and stream under ' + (preset ?? 'default permissions'))
  const user = events.find(event => event.type === 'user/message' && event.data.source.kind === 'user')
  assert.deepEqual(user?.data.content, content)
  const answer = events.find(event => event.type === 'assistant/message')
  assert.equal(answer?.data.message.content[0].text, 'ondevicefixture')
  link.terminate()
}

async function verifyPhoneChat() {
  const rpc = await start({ phone: true, dshHome: join(tmp, 'phone-chat') })
  const inventory = await rpc('pluginInventory/list')
  const entry = inventory.entries.find(row => row.entryId === 'include:dsh-app-phone-skills')
  assert.equal(entry?.fiberPhase, 'active', 'phone skills did not load')
  for (const preset of ['danger-full-access', 'workspace-write', null]) {
    const { sessionId } = await rpc('session/create', { request: { cwd } })
    await verifyChat(rpc, sessionId, preset)
  }
  await stop()
  console.log('PASS phone skills, permission switch, prompt, streaming reply and durable history')
}

// Present a real conversation to a fresh profile using its original project key.
// The header needs its own Zstandard frame. Do not rewrite message text or paths in it.
async function verifyLegacyChat(sessionId, title, oldCwd, image) {
  const sessions = join(home, '.dsh/sessions')
  const match = (await readdir(sessions, { recursive: true })).filter(
    p => p.endsWith('/' + sessionId + '/session.v4.jsonl.zstd'),
  )
  assert.equal(match.length, 1)
  const raw = zstdDecompressSync(await readFile(join(sessions, match[0]))).toString('utf8')
  const [first, ...events] = raw.trimEnd().split('\n')
  const header = JSON.parse(first)
  assert.equal(header.cwd, cwd)
  assert.ok(events.length > 1)
  header.cwd = oldCwd
  const oldBytes = Buffer.concat([
    zstdCompressSync(JSON.stringify(header) + '\n'),
    zstdCompressSync(events.join('\n') + '\n'),
  ])
  const dshHome = await mkdtemp(join(tmp, 'legacy-'))
  const project = '--' + oldCwd.slice(1).replaceAll('/', '-') + '--'
  const dir = join(dshHome, 'sessions', project, sessionId)
  const log = join(dir, 'session.v4.jsonl.zstd')
  await mkdir(dir, { recursive: true })
  await writeFile(log, oldBytes)
  if (image) await cp(join(home, '.dsh/attachments'), join(dshHome, 'attachments'), { recursive: true })
  const rpc = await start({ dshHome })
  assert.equal(await rpc('workspace/initializeDefault'), undefined)
  const [row] = (await rpc('session/list', { _request: {} })).items
  assert.equal(row.sessionId, sessionId)
  assert.equal(row.blank, false)
  assert.equal(row.cwd, cwd)
  const projections = await rpc('session/projections', { request: { sessionId } })
  assert.equal(projections.values.title, title)
  assert.equal(projections.values.workingDirectory, cwd)
  if (image) {
    const stored = await rpc('session/attachment', { request: { sessionId, attachment: image } })
    assert.equal('sha256:' + createHash('sha256').update(Buffer.from(stored.data, 'base64')).digest('hex'), image.attachmentId)
  }
  const page = await rpc('session/events', {
    request: { address: { kind: 'session', sessionId }, throughSeq: projections.asOfSeq },
  })
  assert.ok(JSON.stringify(page.records).includes('ondevicefixture'))
  await eventually(async () => (await rpc.search({ request: { query: 'ondevicefixture' } }))
    .items.some(item => item.sessionId === sessionId), 'legacy search did not converge')
  assert.deepEqual(await readFile(log), oldBytes)
  await rpc('session/rename', { request: { sessionId, title: '迁移后' } })
  await stop()
  const appended = await readFile(log)
  assert.ok(appended.length > oldBytes.length)
  assert.deepEqual(appended.subarray(0, oldBytes.length), oldBytes)
  console.log('Populated legacy conversation, title, search and append at original path passed')
}

async function verifyTerminal(rpc, sessionId) {
  assert.deepEqual(await rpc('terminal/list', { sessionId }), [])
  const shells = await rpc('terminal/shells', { agentId: sessionId })
  assert.ok(shells[0].path.endsWith('/bash'))
  const tty = { id: randomUUID(), rows: 23, cols: 82 }
  const created = await rpc('terminal/create', { agentId: sessionId, request: tty })
  assert.equal(created.id, tty.id)
  const mux = await rpc.mux()
  try {
    const streamId = mux.open('terminal/attach', { agentId: sessionId, id: tty.id })
    await eventually(() => mux.received(streamId, 'snapshot'), 'terminal snapshot missing')
    const send = value => mux.socket.send(JSON.stringify({ type: 'item', streamId, value }))
    send({ type: 'resize', sequence: 1, rows: 30, cols: 99 })
    send({ type: 'write', sequence: 2, data: 'stty size; id -u; git --version; python3 -c "print(67*83)"\r' })
    const output = () => mux.frames.filter(f => f.streamId === streamId && f.value?.type === 'output')
      .map(f => f.value.data).join('').replaceAll('\r', '')
    await eventually(() => output().includes('5561\n'), 'terminal command failed')
    assert.ok(output().includes('30 99\n'))
    assert.ok(output().includes('\n' + process.getuid() + '\n'))
    assert.ok(output().includes('git version '))
  } finally {
    mux.socket.terminate()
    await rpc('terminal/close', { agentId: sessionId, id: tty.id })
  }
  await assert.rejects(rpc('terminal/create', { agentId: sessionId, request: tty }), /unavailable/)
  console.log('Terminal resize, UID, Git and Python, close and closed ID rejection passed')
}

async function verifyShellApproval(rpc) {
  const { sessionId } = await rpc('session/create', { request: { cwd, agentPreset: 'standard' } })
  const mux = await rpc.mux()
  try {
    const clientId = mux.frames.find(f => f.value?.type === 'ready').value.clientId
    const file = join(cwd, 'shell-result.txt')
    for (const decision of ['rejected', 'allowed-once']) {
      const command = 'python3 -c "print(67*83)" > shell-result.txt'
      const marker = 'commandfixture-' + randomUUID()
      nextTool = { command, marker }
      const begin = mux.frames.length
      await rpc('session/prompt', { request: { sessionId, requestId: randomUUID(), mode: 'queue',
        content: [{ type: 'text', text: marker }] } })
      const find = () => mux.frames.slice(begin).find(f => f.value?.event === 'approval/request')?.value
      await eventually(find, 'no Bash approval request')
      const event = find()
      assert.equal(event.agentId, sessionId)
      assert.equal(event.request.toolName, 'bash')
      assert.ok(event.request.callId)
      assert.match(event.request.reason, /Run the isolated Android Python fixture/)
      assert.ok(!existsSync(file))
      await rpc('$events/result', { clientId, eventId: event.eventId, outcome: { kind: 'result', value: decision } })
      await eventually(async () => {
        const rows = (await rpc('session/list', { _request: {} })).items
        return rows.find(row => row.sessionId === sessionId)?.running === false
      }, 'approved turn did not end')
      if (decision === 'rejected') assert.ok(!existsSync(file))
      else assert.equal(await readFile(file, 'utf8'), '5561\n')
    }
    console.log('Model Bash call waited for a decision, rejection kept files unchanged, one-shot execution passed')
  } finally {
    mux.socket.terminate()
  }
}

// DSH Web asks for the default before any session exists. Embedded and
// expanded views may make the same request during their first load.
async function verifyDefaultWorkspace(rpc) {
  const initialize = () => rpc('workspace/initializeDefault')
  const [{ workspace }, second] = await Promise.all([initialize(), initialize()])
  assert.ok(workspace.workspaceId)
  assert.equal(second.workspace.workspaceId, workspace.workspaceId)
  assert.equal(workspace.path, join(cwd, 'deepseek-harness', 'default-workspace'))
  assert.deepEqual(workspace.sessionIds, [])
  const file = join(workspace.path, 'keep.txt')
  await writeFile(file, 'preserve')
  assert.equal((await rpc('workspace/delete', { request: { workspaceId: workspace.workspaceId } })).deleted, true)
  assert.equal(await initialize(), undefined)
  assert.equal(await readFile(file, 'utf8'), 'preserve')
  console.log('Default Web workspace, concurrent first use and explicit removal passed')
}

async function verify() {
  await mkdir(cwd, { recursive: true })
  await mkdir(join(home, '.dsh'), { recursive: true })
  await writeFile(join(cwd, '中文 space.txt'), 'native file canary\n')
  model.listen(0, loopback)
  await once(model, 'listening')
  await verifyPhoneChat()
  if (chatOnly) return
  const rpc = await start()
  await verifyDefaultWorkspace(rpc)
  assert.ok((await rpc('settings/describe')).namespaces)
  assert.ok((await rpc('models/catalog')).groups)
  assert.ok((await rpc('llm/listProviders')).length > 0)
  assert.ok((await rpc('appAuth/list')).providers.length > 0)
  assert.equal((await rpc('appAuth/poll', { attemptId: 'never-started' })).phase, 'failed')
  const presets = (await rpc('agentPresets/list')).presets.map(p => p.id)
  assert.ok(presets.includes('standard') && presets.includes('ptc'))
  assert.ok(!presets.includes('minimal'))
  const bundles = await rpc('pluginManager/listBundles')
  assert.ok(bundles.length > 0)
  assert.ok((await rpc('pluginInventory/list')).entries.length > 0)
  const id = 'include:ui-settings-web-search'
  const enabledState = async () => (await rpc('pluginManager/listPlugins')).find(p => p.entryId === id)?.enabled
  assert.equal(await enabledState(), true)
  for (const enabled of [false, true]) {
    const result = await rpc('pluginManager/setPluginEnabled', { id, enabled })
    assert.equal(result.application, 'applied')
    assert.equal(await enabledState(), enabled)
  }
  const unknown = await rpc('pluginManager/setPluginEnabled', { id: 'missing', enabled: true })
  assert.equal(unknown.error.code, 'unknown-plugin')
  console.log('Browser, providers, presets, models and bundled plugin toggles passed')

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
  const { verifyOffice } = await import('./test_native_office.mjs')
  await verifyOffice({ rpc, sessionId, root, cwd })
  await assert.rejects(rpc('skills/list', { request: { sessionId: 'missing' } }), /session\/not-found/)
  assert.deepEqual(await rpc('schedule/catalog'), [])
  assert.deepEqual((await rpc('schedule/list', { request: { sessionId } })).items, [])
  await assert.rejects(rpc('job/kill', { request: { sessionId, jobId: 'absent' } }), /job\/not-found/)
  await verifyTerminal(rpc, sessionId)
  const createDirectory = { path: cwd, name: '第二工作区' }
  const path = await rpc('directoryPicker/createDirectory', createDirectory)
  assert.equal(path, join(cwd, createDirectory.name))
  await assert.rejects(rpc('directoryPicker/createDirectory', createDirectory), /directory-picker\/exists/)
  const create = { request: { path } }
  const { workspaceId } = (await rpc('workspace/create', create)).workspace
  assert.ok(workspaceId)
  assert.equal((await rpc('workspace/create', create)).workspace.workspaceId, workspaceId)
  const rename = title => rpc('workspace/rename', { request: { workspaceId, title } })
  assert.equal((await rename('测试 2')).workspace.title, '测试 2')
  await assert.rejects(rename(' '), /gateway\/bad-request/)
  const kept = join(path, 'kept.txt')
  await writeFile(kept, 'preserve')
  assert.equal((await rpc('workspace/delete', { request: { workspaceId } })).deleted, true)
  assert.equal(await readFile(kept, 'utf8'), 'preserve')
  const session = { request: { sessionId } }
  assert.ok((await rpc('workspace/pinSession', session)).pinnedSessionIds.includes(sessionId))
  assert.ok(!(await rpc('workspace/unpinSession', session)).pinnedSessionIds.includes(sessionId))
  await assert.rejects(rpc('session/rename', { request: { sessionId, title: '' } }), /session\/title-invalid/)
  await assert.rejects(rpc('session/fork', { request: { sessionId: 'none' } }), /session\/not-found/)
  await assert.rejects(rpc('session/fork', session), /session\/fork-unavailable/)
  console.log('Workspaces, pinning, skills, jobs, schedules and invalid requests passed')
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
  const context = (await rpc('session/projections', { request: { sessionId } })).values
  assert.equal(context.workingDirectory, cwd)
  assert.equal(context.workingDirectoryHost, null)
  const scope = { workspaceFileScopeId: sessionId }
  const fixtureName = '中文 space.txt'
  const file = { ...scope, location: { path: join(cwd, fixtureName) } }
  const range = { offset: 1, limit: 20 }
  assert.equal((await rpc('directoryPicker/list', { path: cwd })).path, cwd)
  await assert.rejects(rpc('workspaceFiles/list', { ...scope, path: '.' }), /gateway\/arguments-invalid/)
  const listing = await rpc('workspaceFiles/list', { ...scope, location: { path: cwd } })
  assert.ok(listing.entries.some(e => e.name === fixtureName))
  assert.equal((await rpc('workspaceFiles/stat', file)).absolutePath, file.location.path)
  assert.ok(JSON.stringify(await rpc('workspaceFiles/read', { ...file, range })).includes('native file canary'))
  await assert.rejects(rpc('workspaceFiles/read', { ...scope, range, location: { path: join(cwd, 'missing.txt') } }), /not-found/)
  console.log('Session-bound workspace, file listing, metadata and UTF-8 preview passed')
  await assert.rejects(rpc.search({ request: { query: '' } }), /bad-request/)
  const request = { sessionId, requestId: randomUUID(), mode: 'queue', content: [{ type: 'text', text: 'arm64fixture' }] }
  await assert.rejects(rpc('session/prompt', {
    request: { ...request, requestId: randomUUID(), content: [{ type: 'text', text: '   ' }] },
  }), /bad-request/)
  const stream = await rpc.follow(sessionId)
  // This local model is a custom endpoint. Neither the model nor the stored
  // history may receive automatic memory even when a client offers it.
  const crossChatMemoryV1 = JSON.stringify({
    provider: 'deepseek-official', model: 'deepseek-flash', items: [{ key: 'example', text: memoryCanary }],
  })
  await rpc('session/prompt', { request: { ...request, crossChatMemoryV1 } })
  const lookup = { request: { query: 'ondevicefixture' } }
  await eventually(async () => (await rpc.search(lookup)).items.some(row => row.sessionId === sessionId),
    'loopback model reply not indexed')
  assert.ok(prompts > 0)
  await eventually(stream.streamed, 'WebSocket reply missing')
  assert.equal(stream.has(memoryCanary), false)
  const inlineImage = { type: 'image', ...pixel, data: png.toString('base64') }
  const broken = { ...inlineImage, data: Buffer.from('broken').toString('base64') }
  await assert.rejects(rpc('session/prompt', {
    request: { ...request, requestId: randomUUID(), content: [request.content[0], broken] },
  }), /session\/attachment-invalid/)
  request.content.push({ type: 'file', receiptId: binary.receiptId }, inlineImage)
  await rpc('session/prompt', { request: { ...request, requestId: randomUUID() } })
  await eventually(async () => {
    const row = (await rpc('session/list', { _request: {} })).items.find(r => r.sessionId === sessionId)
    return row && !row.running && prompts > 1
  }, 'attachment turn did not complete')
  await assert.rejects(rpc('session/prompt', {
    request: { ...request, requestId: randomUUID() },
  }), /session\/attachment-invalid/)
  const title = 'Native ARM64'
  assert.equal((await rpc('session/rename', { request: { sessionId, title } })).title, title)
  assert.ok((await rpc('workspace/archiveSession', session)).archivedSessionIds.includes(sessionId))
  assert.ok(!(await rpc('workspace/unarchiveSession', session)).archivedSessionIds.includes(sessionId))
  await stop()
  const resumed = await start()
  const rows = (await resumed('session/list', { _request: {} })).items
  assert.equal(rows.length, 1)
  assert.equal(rows[0].sessionId, sessionId)
  assert.equal(rows[0].cwd, cwd)
  const history = await resumed('session/events', {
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
  assert.ok((await resumed.search(lookup)).items.some(row => row.sessionId === sessionId))
  assert.equal(leaked, false)
  await eventually(async () => {
    const result = await resumed.search({ request: { query: memoryCanary } })
    assert.deepEqual(result.items, [])
    return result.complete
  }, 'memory exclusion search did not converge')
  console.log('ARM64 chat, files, search, transient memory exclusion, archive and restart passed')
  const reconnected = await resumed.follow(sessionId)
  assert.ok(reconnected.has('ondevicefixture'))
  const send = text => resumed('session/prompt', {
    request: { sessionId, requestId: randomUUID(), mode: 'queue', content: [{ type: 'text', text }] },
  })
  const running = async () => {
    const rows = (await resumed('session/list', { _request: {} })).items
    return rows.find(row => row.sessionId === sessionId)?.running
  }
  await send('cancel-fixture')
  await eventually(() => blocked, 'slow response did not start')
  assert.equal(await running(), true)
  assert.ok((await resumed('session/cancel', session)).accepted)
  await eventually(async () => disconnected && await running() === false, 'model request not canceled')
  await assert.rejects(resumed('session/cancel', { request: { sessionId: 'missing' } }), /session\/not-found/)
  const beforeResume = prompts
  await send('arm64fixture after cancel')
  await eventually(async () => prompts > beforeResume && await running() === false, 'failed to resume after cancel')
  const branch = (await resumed('session/fork', session)).sessionId
  assert.ok(branch && branch !== sessionId)
  const branchInfo = await resumed('session/projections', { request: { sessionId: branch } })
  const branchPage = await resumed('session/events', {
    request: { address: { kind: 'session', sessionId: branch }, throughSeq: branchInfo.asOfSeq },
  })
  assert.ok(JSON.stringify(branchPage.records).includes('arm64fixture after cancel'))
  console.log('WebSocket snapshot, live reply, reconnect, mid-stream cancel, resume and fork passed')
  link.terminate()
  await verifyShellApproval(resumed)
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
  await stop()
  await verifyLegacyChat(sessionId, title, '/root/workspace')
  await verifyLegacyChat(sessionId, title, '/data/user/0/dsh.go.android/files/runtime/rootfs/root/workspace', image)
  const { verifyPlugins } = await import('./test_native_plugins.mjs')
  await verifyPlugins({ root, tmp, home, start, stop })
  if (!existsSync(safeOverlay)) {
    console.log('Safe profile skipped. Start Safe mode and return to normal once to test its overlay.')
    return
  }
  const rescue = await start({ safe: true })
  assert.ok(!(await rescue('session/list', { _request: {} })).items.some(r => r.sessionId === sessionId))
  const emergency = await rescue('session/create', { request: { cwd } })
  assert.equal(emergency.agentPreset, 'ptc')
  await verifyChat(rescue, emergency.sessionId)
  assert.ok((await rescue('models/catalog')).groups)
  await assert.rejects(rescue('terminal/list', { sessionId: emergency.sessionId }), /HTTP 404/)
  await assert.rejects(rescue('pluginManager/listPlugins'), /HTTP 404/)
  await assert.rejects(rescue('pluginManager/installBundle', { spec: './missing.tgz' }), /HTTP 404/)
  await assert.rejects(rescue('officeKit/render', {
    workspaceFileScopeId: emergency.sessionId, path: join(cwd, '中文 预览.docx'), priority: 'foreground',
  }), /HTTP 404/)
  await assert.rejects(rescue('appAuth/list'), /HTTP 404/)
  console.log('Safe profile, isolated history, chat, preset and disabled integrations passed')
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
