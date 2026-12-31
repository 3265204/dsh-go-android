// Drive the packaged scheduler and MCP client with a fake stdio peer. No device actions.
import assert from 'node:assert/strict'
import { readdirSync } from 'node:fs'
import { registerHooks } from 'node:module'
import { resolve } from 'node:path'
import { pathToFileURL } from 'node:url'
import { setImmediate as tick } from 'node:timers/promises'

const scope = resolve(process.argv[2], 'opt/dsh/node_modules/@deepseek-ai')
const url = path => pathToFileURL(resolve(scope, path)).href
const shared = readdirSync(resolve(scope, 'dsh-tools/lib')).filter(name => /^shared-[\w-]+\.js$/.test(name))
assert.equal(shared.length, 1)
const tools = url('dsh-tools/lib/' + shared[0])
const mcp = url('dsh-mcp-client/lib/index.js')
const exportsForTest = new Map([[tools, 'executeToolBatch'], [mcp, 'syncTools']])
const hooks = registerHooks({
  load(id, context, next) {
    const loaded = next(id, context)
    const entry = exportsForTest.get(id)
    if (entry) return { ...loaded, source: loaded.source + '\nexport { ' + entry + ' };\n' }
    return loaded
  },
})

async function test() {
  const { executeToolBatch } = await import(tools)
  const { syncTools } = await import(mcp)
  hooks.deregister()
  const key = 'dsh-go/phone-caller'
  const end = 'dsh-go/phone-run-end'
  const ctrl = new AbortController()
  const signal = ctrl.signal
  const events = []
  const listeners = new Map()
  const ctx = {
    on(name, fn) {
      listeners.set(name, fn)
      return () => listeners.delete(name)
    },
    events: { dispatch: () => [(_carrier, name, payload) => listeners.get(name)?.(payload)] },
    logger: { warn() {}, error: assert.fail },
  }
  function createAgent() {
    return {
      ctx,
      session: {
        id: 'chat-1',
        append(type, data) { events.push({ type, data }); return { seq: events.length } },
      },
    }
  }
  const agent = createAgent()
  async function dispatch(agent, turn, name = 'mcp__phone__task') {
    let execution
    await executeToolBatch({
      agent, signal, log: { turn, step: 1 },
      calls: [{ id: 'id-' + turn, name, arguments: '{}' }],
    }, {
      executionMode: () => ({ kind: 'exclusive' }),
      prepare: async exec => ({ kind: 'final-result', exec }),
      complete: async exec => {
        execution = exec
        return { content: [{ type: 'text', text: 'ok' }], isError: false }
      },
    })
    return execution
  }
  const exec = await dispatch(agent, 7)
  assert.ok(exec.phoneCaller, 'scheduler did not capture the active phone task')
  assert.equal(exec.phoneCaller.dispatchSeq, 1)
  assert.equal(events[0].data.phoneRunId, exec.phoneCaller.runId)
  const next = await dispatch(agent, 7, 'mcp__phone__screen')
  assert.equal(next.phoneCaller.runId, exec.phoneCaller.runId)
  assert.equal(next.phoneCaller.dispatchSeq, undefined)
  assert.equal(events[2].data.phoneRunId, undefined)
  assert.notEqual((await dispatch(agent, 8)).phoneCaller.runId, exec.phoneCaller.runId)

  const { PhoneRuns } = await import(url('dsh-mcp-client/lib/phone-runs.js'))
  const calls = []
  const ends = []
  let capability = { v: 1, runLifecycle: 1 }
  const client = {
    getServerCapabilities: () => ({ tools: {}, experimental: { [key]: capability } }),
    listTools: async () => ({ tools: [{ name: 'task', inputSchema: { type: 'object' } }] }),
    async callTool(payload) { calls.push(payload); return { content: [{ type: 'text', text: 'done' }] } },
    async request(payload) { ends.push(payload); return {} },
  }
  let record = { connectedAt: 1, wire: { client, run: fn => fn(signal), lifetime: ctrl } }
  const config = { serverName: 'phone', toolCallTimeoutMs: 500 }
  const runs = new PhoneRuns(ctx, config, () => record)
  async function register(enabled) {
    let tool
    await syncTools(client, ctx, {
      ...config, signal, dshGoPhoneCaller: enabled,
      onPhoneCall: (c, caller) => runs.observe(c, caller),
      registrar: { register(_ctx, value) { tool = value; return () => {} } },
    }, new Map())
    return tool
  }
  const normal = await register(false)
  await normal.execute({}, exec)
  assert.equal(calls.at(-1)._meta, undefined)
  const phone = await register(true)
  assert.equal(phone.host, 'independent')
  for (const unsupported of [undefined, { v: 2 }]) {
    capability = unsupported
    await phone.execute({}, exec)
    assert.equal(calls.at(-1)._meta, undefined)
  }
  capability = { v: 1, runLifecycle: 1 }
  await phone.execute({}, exec)
  assert.deepEqual(calls.at(-1)._meta[key], { v: 1, ...exec.phoneCaller, callId: exec.callId, runLifecycle: 1 })
  const finish = (session, kind) => listeners.get('session/event')(session, {
    type: 'turn/end', data: { turn: 7, reason: { kind } },
  })
  finish({}, 'completed')
  assert.equal(ends.length, 0)
  finish(agent.session, 'aborted')
  finish(agent.session, 'completed')
  await tick()
  assert.deepEqual(ends, [{ method: end, params: { v: 1, sessionId: 'chat-1', runId: exec.phoneCaller.runId, completion: 'other' } }])
  assert.equal(runs.runs.size, 0)
  assert.equal(calls.length, 4)
  // End requests can be retried across reconnects, the task itself cannot.
  const restored = await dispatch(createAgent(), 7)
  assert.notEqual(restored.phoneCaller.runId, exec.phoneCaller.runId)
  await phone.execute({}, restored)
  const online = record
  record = undefined
  finish(restored.agent.session, 'completed')
  assert.equal(ends.length, 1)
  record = online
  runs.flush()
  runs.flush()
  await tick()
  assert.equal(ends.length, 2)
  assert.equal(ends.at(-1).params.runId, restored.phoneCaller.runId)
  assert.equal(ends.at(-1).params.completion, 'completed')
  assert.equal(runs.runs.size, 0)
  ctrl.abort()
  await assert.rejects(phone.execute({}, exec), /disconnected/)
  assert.equal(calls.length, 5)
  runs.dispose()
  assert.equal(listeners.has(end), false)
  console.log('PASS phone task identity, capability negotiation, cancellation and cleanup')
}
await test().catch(error => { console.error(error.stack); process.exitCode = 1 })

// A desktop ICU implementation would hide the Android runtime crash.
Intl.Segmenter.prototype.segment = () => assert.fail('Phone skills reached native Intl.Segmenter')
const { attachPhoneSkills, selectSkills } = await import(pathToFileURL(resolve(process.argv[2], 'opt/dsh-app/phone/skills.mjs')))
const skill = (name, display, extra = {}) => ({
  name, display, description: '', whenToUse: '', apps: [], state: 'active', updatedAt: 1, ...extra,
})
const recent = skill('phone-files', 'Files', { updatedAt: 30 })
const photos = skill('phone-album', '相册 Photos Café')
const contacts = skill('phone-contacts', '通讯录', { apps: ['app.contacts'] })
const disabled = skill('phone-hidden', '照片', { state: 'suspended', updatedAt: 100 })
const catalog = [recent, photos, contacts, disabled]

for (const hint of ['请把相册里的照片打开', '看photos里的图片', 'cafe\u0301', '📷相册️ 👩‍💻', 'photos photos']) {
  assert.equal(selectSkills(catalog, hint)[0].name, photos.name, hint)
}
assert.equal(selectSkills(catalog, '相-册')[0].name, recent.name)
assert.equal(selectSkills(catalog, '👨‍👨‍👦')[0].name, recent.name)
assert.equal(selectSkills(catalog, '用app.contacts搜索相册')[0].name, contacts.name)
assert.equal(selectSkills(catalog, '帮我看通讯录')[0].name, contacts.name)
const plane = skill('phone-rare', '𠮷野')
assert.equal(selectSkills([recent, plane], '搜𠮷野家')[0].name, plane.name)
const many = [...Array.from({ length: 50 }, (_, index) => skill('item-' + index, '', { updatedAt: index + 2 })), photos]
const chosen = selectSkills([...many, disabled], '相册 照片')
assert.equal(chosen.length, 40)
assert.equal(chosen[0].name, photos.name)
assert.ok(!chosen.includes(disabled))
assert.deepEqual(selectSkills([disabled], ''), [])
assert.deepEqual(catalog, [recent, photos, contacts, disabled])
console.log('PASS phone skill selection, mixed scripts, combining marks, disabled entries and top 40')

// Use the shipped prompt and tool services so an engine API change fails before a user sends a message.
async function testSkillPrompt() {
  const { Context } = await import(url('cordis/lib/index.js'))
  const { createScope } = await import(url('dsh-scope/lib/index.js'))
  const { assembleContextFor } = await import(url('dsh-agent/lib/index.js'))
  const { SystemPrompt } = await import(url('dsh-system-prompt/lib/index.js'))
  const { SkillRegistry, renderSkillContent } = await import(url('dsh-skill/lib/index.js'))
  const { ToolsService } = await import(url('dsh-tools/lib/index.js'))
  const { NativeToolRegistry, ToolStep } = await import(url('dsh-tools/lib/pipeline.js'))
  const { PtcToolRegistry } = await import(url('dsh-tool-registry-ptc/lib/index.js'))
  const ctx = new Context()
  const agent = { session: { id: 'new-chat', deriveMessages: () => [] } }
  ctx.provide('sessionProjections', { register: () => ({ stateOf: () => undefined }) })
  ctx.provide('agents', { list: () => [agent] })
  ctx.provide('llm', {})
  await ctx.plugin(SystemPrompt)
  await ctx.plugin(ToolsService)
  await ctx.plugin(SkillRegistry)
  agent.ctx = createScope(ctx, agent).ctx
  const removeNative = ctx.tools.setRoot(new NativeToolRegistry())
  let control = true
  const calls = []
  await attachPhoneSkills(ctx, {
    async call({ op }) { calls.push(op); return { control, skills: [photos] } },
    close() {},
  }, renderSkillContent, async () => [])

  async function prompt() {
    const context = assembleContextFor(agent)
    const toolStep = ToolStep.capture(ctx.tools, agent)
    const assembly = await ctx.systemPrompt.assemble({ ...context, toolStep })
    const refreshed = ctx.systemPrompt.refreshContext(assembly, context)
    return refreshed.contexts.find(entry => entry.name === 'dsh-go:phone-skills').text
  }

  try {
    assert.equal(await prompt(), '')
    assert.deepEqual(calls, [])
    const removeScreen = ctx.tools.register({
      name: 'mcp__phone__screen', description: 'Screen', parameters: { type: 'object' },
      output: { schema: { type: 'string' }, render: String }, execute: assert.fail,
    })
    assert.match(await prompt(), /phone-album/)
    const restricted = agent.ctx.plugin({ inject: ['tools'], apply(local) { local.tools.restrict({ allow: [] }) } })
    await restricted
    assert.equal(await prompt(), '')
    assert.deepEqual(calls, ['catalog'])
    await restricted.dispose()

    removeNative()
    ctx.tools.setRoot(new PtcToolRegistry(ctx, { name: 'run_code', runtime: { language: 'typescript' } }))
    assert.deepEqual(ToolStep.capture(ctx.tools, agent).declarations.map(tool => tool.name), ['run_code'])
    assert.match(await prompt(), /phone-album/)
    control = false
    assert.equal(await prompt(), '')
    removeScreen()
    assert.equal(await prompt(), '')
    assert.deepEqual(calls, ['catalog', 'catalog', 'catalog'])
  } finally {
    await ctx.fiber.dispose()
  }
}
await testSkillPrompt()
console.log('PASS phone skill prompt with absent, restricted, native and PTC tools')
