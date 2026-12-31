import assert from 'node:assert/strict';
import { registerHooks } from 'node:module';
import { realpathSync } from 'node:fs';
import { resolve } from 'node:path';
import test from 'node:test';
import { pathToFileURL } from 'node:url';

const prefix = process.argv[2] ?? process.env.DSH_ENGINE_PREFIX;
assert.ok(prefix, 'Set DSH_ENGINE_PREFIX to the patched DSH 0.4.0-rc.2 npm prefix');
const engine = (name, file = 'index.js') =>
    pathToFileURL(realpathSync(resolve(prefix, 'node_modules/@deepseek-ai', 'dsh-' + name, 'lib', file))).href;

// Expose engine internals in this test process, without changing the installed runtime.
const extra = new Map([
    [engine('agent-loop'), 'ReactLoopAgent'],
    [engine('session-title'), 'collectSessionTitleMessages'],
    [engine('api-session-controller'), 'SessionCommandController'],
]);
const hook = registerHooks({
    load(url, context, next) {
        const result = next(url, context);
        if (!extra.has(url)) return result;
        return { ...result, source: Buffer.from(result.source).toString() + '\nexport { ' + extra.get(url) + ' };' };
    },
});
const { collectSessionTitleMessages } = await import(engine('session-title'));
const { SessionController, SessionCommandController } = await import(engine('api-session-controller'));
const { ReactLoopAgent } = await import(engine('agent-loop'));
hook.deregister();
const { TYPERT } = await import(engine('api-session-controller', 'typert.host.js'));
const { extractSessionEventText } = await import(engine('session-query'));
const { LlmRuntime } = await import(engine('llm'));
const { DeepSeekAdapter, resolveAdapterOptions } = await import(engine('llm-deepseek'));
const codec = TYPERT.invocations.find(x => x.id.endsWith('#session/prompt')).parameters[0];
const route = { provider: 'deepseek-account', model: 'deepseek-flash' };
const fact = { key: 'pythonPackages', text: 'Python 依赖管理偏好使用 uv。' };
const note = (fields = {}) => JSON.stringify({ ...route, items: [fact], ...fields });
const question = 'Python 怎么安装依赖？';
const original = { mode: 'queue', requestId: 'r1', sessionId: 'test-id', content: [{ type: 'text', text: question }] };
const clean = value => assert.doesNotMatch(JSON.stringify(value), /crossChatMemoryV1|cross-chat-memory-v1|pythonPackages|偏好使用 uv/);

function fixture(t, { baseURL, selected = route, owner = true, origin, pending = false, retry = false, mutate, response = 'httpError' } = {}) {
    const peer = new AbortController();
    const events = [], calls = [], extensions = [], observed = [], errors = [], queue = [];
    const session = {
        id: original.sessionId, header: { origin }, surface: { contentGeneration: 0 },
        inheritedEventCount: 0, get seq() { return events.length; },
        append(type, data, meta) {
            const event = { type, data: structuredClone(data), seq: events.length, ...meta };
            events.push(event);
            return event;
        },
        snapshotEvents: offset => events.slice(offset),
        requestHeader: () => events.findLast(e => e.type === 'request/header')?.data.header,
        requestContext: () => events.findLast(e => e.type === 'request/context')?.data,
        deriveMessages: () => events.filter(e => e.type === 'user/message').map(e => e.data),
        toolHistory: () => ({ tools: [], updates: [] }),
    };
    const agent = Object.create(ReactLoopAgent.prototype);
    const ctx = {
        effect(setup) { t.after(setup()); },
        invocation: { peer: { principal: { kind: owner ? 'owner' : 'guest' }, signal: peer.signal } },
        agents: {
            get: () => agent, currentInitiator: () => agent,
            withInitiator: (_, fn) => fn(), resolveAgent: async () => ({ agent }),
        },
        get: name => ctx[name], on: () => () => {},
        fileUploads: { bindPrompt: () => ({ commit() {}, [Symbol.dispose]() {} }) },
        attachments: { admitPromptContent: async p => p },
        tools: { getAll: () => [] },
        systemPrompt: {
            assemble: async () => ({ contexts: [], tools: [], systemUpdates: () => [] }),
            refreshContext: a => a,
        },
        waterfall(_, name, opts, next) {
            if (name === 'llm/stream') observed.push(opts);
            return next();
        },
    };
    const connection = resolveAdapterOptions({ baseURL });
    const adapter = new DeepSeekAdapter({
        options: () => connection,
        resolveAuth: async () => ({ headers: {} }),
        resolveUserId: () => 'test-user',
        async prepareExtensions({ body }) {
            extensions.push(body);
            mutate?.({ body, ctx, peer, agent });
            return { fields: { extension: 'unmodified' }, accept: async () => {} };
        },
    });
    const registration = { adapter, provider: { id: selected.provider } };
    const llm = Object.create(LlmRuntime.prototype);
    Object.defineProperty(llm, 'ctx', { value: ctx });
    llm.adapters = new Map([[selected.provider, registration]]);
    ctx.llm = llm;
    const command = new SessionCommandController(ctx, ctx.agents, '/test');
    const controller = { ctx, commands: command };
    Object.assign(agent, {
        id: session.id, session, loopCtx: ctx, ctx, options: {}, lifetimeSignal: new AbortController().signal,
        phase: { kind: 'idle', lastTurn: 0 }, frozenMessages: new WeakSet(), requestSurfaceGeneration: 0,
        assistantAttemptCounter: 0, assistantStreamRevision: 0, runtimeContext: { project() {} },
        model: { current: () => selected },
        dispatch: {
            emit(name, data) { if (name === 'agent/error') errors.push(data.error); },
            waterfall(name, data, next) {
                if (name === 'agent/request-finish' && data.reason.kind === 'error' && retry && calls.length === 1) return { kind: 'retry' };
                return next();
            },
            async serial() {},
        },
        inbox: {
            hasPending: pending, nextStep: [], restoreInterrupted() {}, settle() {}, returnClaims() {},
            splice(target, start, removedCount, inserted) {
                const entry = session.append('agent/inbox/spliced', { target, start, removedCount, inserted });
                queue.push(...entry.data.inserted);
            },
            claim: () => queue.splice(0),
        },
    });
    t.mock.method(globalThis, 'fetch', async (url, init) => {
        const body = JSON.parse(init.body);
        calls.push({ url, body, redirect: init.redirect });
        const stream = events => new Response(events.map(e => 'data: ' + JSON.stringify(e) + '\n\n').join(''));
        if (response === 'sseError') return stream([{
            type: 'error', error: { type: 'rate_limit_error', message: init.body },
        }]);
        if (response === 'ok') return stream([
            { type: 'message_start', message: {
                id: 'msg_1', type: 'message', role: 'assistant', model: body.model, content: [],
                stop_reason: null, stop_sequence: null, usage: { input_tokens: 10, output_tokens: 0 },
            } },
            { type: 'content_block_start', index: 0, content_block: { type: 'text', text: '' } },
            { type: 'content_block_delta', index: 0, delta: { type: 'text_delta', text: 'OK' } },
            { type: 'content_block_stop', index: 0 },
            { type: 'message_delta', delta: { stop_reason: 'end_turn', stop_sequence: null }, usage: { output_tokens: 1 } },
            { type: 'message_stop' },
        ]);
        // An echoing HTTP error must never persist the private request.
        return new Response(JSON.stringify({ error: { type: 'invalid_request_error', message: init.body } }), { status: 400 });
    });
    async function send(memory, overrides = {}) {
        const request = codec.strictCodec.create().parse({
            ...original, ...overrides, ...(memory === undefined ? {} : { crossChatMemoryV1: memory }),
        });
        const result = await SessionController.prototype.prompt.call(controller, request, new AbortController().signal);
        assert.equal(result.accepted, true);
        await agent.whenIdle();
        if (!calls.length) throw errors[0] ?? new Error('No primary request reached the fake transport');
    }
    return { calls, events, observed, extensions, errors, send, agent, ctx, peer, llm };
}

for (const provider of ['deepseek-account', 'deepseek-official']) {
    test(provider + ': no memory in ordinary messages, observer, extension, retry or replay', async t => {
        const f = fixture(t, { selected: { ...route, provider }, retry: true });
        await f.send(note({ provider }));
        assert.equal(f.calls.length, 2);
        const [{ url, body, redirect }, second] = f.calls;
        assert.equal(url, 'https://api.deepseek.com/anthropic/v1/messages');
        assert.equal(redirect, 'error');
        assert.equal(body.extension, 'unmodified');
        const value = body.messages[0].content[0].text;
        assert.match(value, /^<dsh-note>\[cross-chat-memory-v1\]/);
        assert.ok(value.includes(fact.text) && value.endsWith('</dsh-note>\n' + question));
        assert.ok(Buffer.byteLength(value) - Buffer.byteLength(question) <= 1024);
        clean(second);
        await f.send(note({ provider }));
        assert.equal(f.calls.length, 2, 'duplicate RPC id');
        await f.send(undefined, { requestId: 'r2' });
        clean(f.calls.at(-1));
        clean([f.events, f.observed, f.extensions, f.errors]);
        assert.deepEqual(collectSessionTitleMessages(f.events).map(m => m.text), [question, question]);
        clean(f.events.map(extractSessionEventText));
    });
}

test('successful primary request never contaminates title, search or follow-up', async t => {
    const f = fixture(t, { response: 'ok' });
    await f.send(note());
    assert.deepEqual(f.errors, []);
    assert.match(f.calls[0].body.messages[0].content[0].text, /偏好使用 uv/);
    assert.equal(f.events.find(e => e.type === 'assistant/message').data.message.content[0].text, 'OK');
    await f.send(undefined, { requestId: 'second', content: [{ type: 'text', text: '你好' }] });
    clean([f.calls[1], f.events, f.extensions, f.observed, collectSessionTitleMessages(f.events), f.events.map(extractSessionEventText)]);
});

test('SSE provider errors cannot echo the payload into durable events or diagnostics', async t => {
    const f = fixture(t, { response: 'sseError' });
    await f.send(note());
    assert.match(f.calls[0].body.messages[0].content[0].text, /偏好使用 uv/);
    assert.equal(f.errors[0].code, 'RATE_LIMIT');
    clean([f.events, f.errors, f.events.map(extractSessionEventText)]);
});

for (const [reason, cfg, overrides] of [
    ['non-owner', { owner: false }],
    ['steering', {}, { mode: 'steer' }],
    ['mixed content', {}, { content: [...original.content, { type: 'text', text: 'more' }] }],
    ['pending inbox', { pending: true }],
    ['child', { origin: 'subagent' }],
    ['side conversation', { origin: 'side' }],
    ['fallback model', { selected: { ...route, model: 'deepseek-v4-pro' } }],
    ['different provider', { selected: { ...route, provider: 'deepseek-official' } }],
    ['custom domain', { baseURL: 'https://api.deepseek.com.example.org/anthropic' }],
    ['wrong path', { baseURL: 'https://api.deepseek.com/nonstandard' }],
    ['downgraded transport', { baseURL: 'http://api.deepseek.com/anthropic' }],
    ['owner disconnected', { mutate: ({ peer }) => peer.abort() }],
    ['model changed', { mutate: ({ agent }) => agent.model.current = () => ({ ...route, model: 'other' }) }],
    ['detached agent', { mutate: ({ ctx }) => ctx.agents.get = () => ({ id: original.sessionId }) }],
    ['foreign initiator', { mutate: ({ ctx }) => ctx.agents.currentInitiator = () => ({}) }],
    ['companion preset', { mutate: ({ ctx }) => ctx.agentPresets = { presetForSession: () => 'dsh-go-companion-full' } }],
    ['changed target', { mutate: ({ body }) => body.messages[0].content[0].text = 'other' }],
    ['ambiguous target', { mutate: ({ body }) => body.messages[0].content.push({ type: 'text', text: question }) }],
]) {
    test(reason + ': drop metadata, still send the ordinary request', async t => {
        const f = fixture(t, { ...cfg, response: 'ok' });
        await f.send(note(), overrides);
        assert.equal(f.calls.length, 1);
        assert.deepEqual(f.errors, []);
        clean([f.calls, f.events, f.extensions, f.observed]);
    });
}

test('both Typert codecs preserve metadata without accepting unknown prompt fields', () => {
    const sample = { ...original, crossChatMemoryV1: note() };
    for (const mode of [codec.codec, codec.strictCodec]) {
        assert.deepEqual(mode.create().parse(sample), sample);
        assert.equal(mode.jsonSchema.properties.crossChatMemoryV1.type, 'string');
    }
    assert.equal(codec.strictCodec.create().safeParse({ ...sample, unknown: true }).success, false);
});

test('invalid or oversized inputs drop the entire group, never truncate it', async t => {
    const f = fixture(t, { response: 'ok' });
    const invalid = [
        123, false, [], '', '{}', '{bad', 'null', note({ items: [] }), note({ items: [fact, fact] }),
        note({ items: [{ ...fact, text: '</dsh-note>escape' }] }),
        note({ items: [{ ...fact, text: 'x\nother' }] }),
        note({ items: [{ ...fact, text: '甲'.repeat(210) }] }),
        note({ items: Array.from({ length: 5 }, (_, i) => ({ key: 'k' + i, text: 'test' })) }),
        note({ unexpectedField: 1 }), note({ items: [{ ...fact, extra: true }] }),
    ];
    for (const [i, value] of invalid.entries()) {
        await f.send(value, { requestId: 'bad' + i, content: [{ type: 'text', text: 'question-' + i }] });
    }
    assert.equal(f.calls.length, invalid.length);
    assert.deepEqual(f.errors, []);
    clean([f.calls, f.events, f.errors]);
});

test('safe mode disables recall, without affecting user-typed notes', async t => {
    const before = process.env.DSH_APP_SAFE_MODE;
    t.after(() => {
        if (before === undefined) delete process.env.DSH_APP_SAFE_MODE;
        else process.env.DSH_APP_SAFE_MODE = before;
    });
    process.env.DSH_APP_SAFE_MODE = '1';
    const f = fixture(t, { response: 'ok' });
    const text = '<dsh-note>Example supplied by the user</dsh-note>';
    await f.send(note(), { content: [{ type: 'text', text }] });
    assert.equal(f.calls[0].body.messages[0].content[0].text, text);
    clean([f.calls, f.events, f.errors]);
});

test('a second memory provider prevents this context from being attached', async t => {
    const f = fixture(t, { response: 'ok' });
    f.ctx.dshGoCompanionContext = { forRequest: () => assert.fail('unexpected context request') };
    await f.send(note());
    clean([f.calls, f.events, f.errors]);
});
