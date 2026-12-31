import assert from 'node:assert/strict';
import { resolve } from 'node:path';
import test from 'node:test';
import { pathToFileURL } from 'node:url';

const prefix = process.argv[2] ?? process.env.DSH_ENGINE_PREFIX;
assert.ok(prefix, 'Set DSH_ENGINE_PREFIX to a patched DSH 0.4.0-rc.2 npm prefix');
const modulePath = resolve(prefix, 'node_modules/@deepseek-ai/dsh-compaction-basic/lib/index.js');
const { BasicCompactionEngine } = await import(pathToFileURL(modulePath).href);
const enableKey = 'DSH_GO_CONTEXT_OPTIMIZATION';
const safeKey = 'DSH_APP_SAFE_MODE';
const signal = new AbortController().signal;
const route = { provider: 'fake', model: 'large' };

function fixture({ enable = '1', safe = false, config = {}, window = 1_000_000, maxTokens = 32_000, finish = 'stop' } = {}) {
    const header = { config: { ...route, maxTokens } };
    const message = (role, text) => ({ role, source: { kind: role }, content: [{ type: 'text', text }] });
    const user = message('user', 'Older facts');
    const assistant = { role: 'assistant', content: [{ type: 'tool-call', id: 'call' }] };
    const tool = { ...message('tool', 'Tool result'), callId: 'call' };
    const recent = message('user', 'Recent request');
    const system = message('system', 'Protected instructions');
    const rows = [
        { type: 'system/message', data: { message: system }, price: 1000 },
        { type: 'turn/start', data: { turn: 1 } },
        { type: 'user/message', data: { message: user, source: { kind: 'user' } }, price: 550_000 },
        { type: 'assistant/message', data: { message: assistant }, price: 30_000 },
        { type: 'tool/result', data: { message: tool }, price: 50_000 },
        { type: 'user/message', data: { message: recent, source: { kind: 'user' } }, price: 125_000 },
    ].map((event, seq) => ({ seq, ...event }));
    const surface = { nodes: [0, 2, 3, 4, 5], replaceGeneration: 0 };
    const session = {
        surface,
        get seq() { return rows.length; },
        eventAt: (seq) => rows[seq],
        deriveEventMessage: (event) => event.data.message,
        requestHeader: () => header,
        toolHistory: () => [],
        append(type, data, metadata) {
            const event = { type, data, seq: rows.length, price: 300 };
            rows.push(event);
            if (metadata?.surfaceOp) {
                const { startSeq, endSeq } = metadata.surfaceOp;
                const start = surface.nodes.indexOf(startSeq);
                surface.nodes.splice(start, surface.nodes.indexOf(endSeq) - start + 1, event.seq);
                surface.replaceGeneration++;
            }
            return event;
        },
    };
    const requests = [];
    const ctx = {
        reflect: { provide() {} },
        sessionProjections: { async register() { return { stateOf: () => route }; } },
        on() {},
        get() {},
        waterfall: (_event, _payload, next) => next(),
        tokenMeter: {
            measure() {
                const nodes = surface.nodes.map(seq => ({ seq, tokens: rows[seq].price, heuristicTokens: rows[seq].price }));
                const surfaceTokens = nodes.reduce((total, node) => total + node.tokens, 0);
                return { nodes, surfaceTokens, totalTokens: surfaceTokens };
            },
            estimateMessage: () => 300,
        },
        llm: {
            async resolveModelInfo() { return { context: { contextWindow: window } }; },
            async *stream(options) {
                requests.push(options);
                yield { type: 'text-delta', index: 0, text: 'Short handoff' };
                yield { type: 'finish', reason: { kind: finish } };
            },
        },
    };

    const original = [process.env[enableKey], process.env[safeKey]];
    const set = (key, value) => value === undefined ? delete process.env[key] : process.env[key] = value;
    try {
        set(enableKey, enable);
        set(safeKey, safe ? '1' : undefined);
        const engine = new BasicCompactionEngine(ctx, BasicCompactionEngine.Config(config));
        return { rows, requests, surface, run: () => engine.compactIfNeeded({ session, model: { current: () => route } }, 'pressure', signal) };
    } finally {
        set(enableKey, original[0]);
        set(safeKey, original[1]);
    }
}

test('opt-in compacts the older span earlier and keeps the system, recent request, and tool pair', async () => {
    const { rows, run, requests, surface } = fixture();
    const result = await run();
    assert.deepEqual(result.shadowedSeqs, [2]);
    assert.deepEqual(surface.nodes, [0, 8, 3, 4, 5]);
    assert.equal(requests.length, 1);
    assert.equal(requests[0].maxTokens, 8192);
    assert.equal(requests[0].purpose, 'compaction');
    assert.deepEqual(requests[0].messages.slice(0, -1), [0, 2].map(seq => rows[seq].data.message));
    assert.deepEqual(rows.slice(6).map(({ type }) => type),
        ['compaction/start', 'compaction/summary', 'user/message', 'compaction/end']);
});

test('off, unknown, and rescue launches keep upstream pressure', async () => {
    for (const options of [{enable: '0'}, {enable: 'yes'}, {safe: true}]) {
        const { run, requests, rows } = fixture(options);
        assert.equal(await run(), null);
        assert.equal(requests.length, 0);
        assert.equal(rows.length, 6);
    }
});

test('explicit global and exact model policies win, including inherited summary caps', async () => {
    for (const config of [
        { retainRatio: 0.2 },
        { summaryToolResultLimits: { thresholdChars: 3000 } },
        { modelPolicies: [{ ...route, maxPressureFailures: 2 }] },
    ]) {
        const { run, requests } = fixture({ config });
        assert.equal(await run(), null);
        assert.equal(requests.length, 0);
    }
    const { run, requests } = fixture({ config: { thresholdRatio: 0.7, maxTokens: 4000 } });
    assert.ok(await run());
    assert.equal(requests[0].maxTokens, 4000);
});

test('small context capacity keeps native validation and cannot corrupt history', async () => {
    const { run, requests, surface } = fixture({ window: 32_000, maxTokens: 4096 });
    await assert.rejects(run, /leaving no pressure budget/);
    assert.equal(requests.length, 0);
    assert.deepEqual(surface.nodes, [0, 2, 3, 4, 5]);
});

test('a summary that reaches the cap is not installed', async () => {
    const { rows, run, surface } = fixture({ finish: 'max-tokens' });
    await assert.rejects(run, { code: 'MAX_TOKENS' });
    assert.deepEqual(surface.nodes, [0, 2, 3, 4, 5]);
    assert.deepEqual(rows.slice(6).map(({ type }) => type), ['compaction/start', 'compaction/end']);
});
