// Runs against the extracted native engine, without network access or a user profile.
import assert from 'node:assert/strict'
import { resolve } from 'node:path'
import { pathToFileURL } from 'node:url'

const root = process.argv[2] ?? process.env.DSH_GO_RUNTIME_ROOT
assert.ok(root, 'Pass the extracted runtime root or set DSH_GO_RUNTIME_ROOT')
const path = resolve(root, 'opt/dsh/node_modules/@deepseek-ai/dsh-llm-deepseek/lib/index.js')
// On desktop a working ICU would otherwise hide the Android regression.
Intl.Segmenter.prototype.segment = () => assert.fail('Model labels reached native Intl.Segmenter')
const { parseModelListing } = await import(pathToFileURL(path))

function badge(text) {
  return parseModelListing({
    data: [{ id: 'test', client_metadata: { 'deepseek-harness': { badge: { text } } } }],
  }).entries[0].badge
}

for (const text of ['A', '新模型', '👩‍🔬'.repeat(12), 'e\u0301'.repeat(12), '🇨🇳'.repeat(12), { en: 'New', zh: '新' }]) {
  const result = badge(text)
  assert.equal(result.kind, 'badge')
  assert.deepEqual(result.badge.text, text)
}
for (const text of ['👩‍🔬'.repeat(13), ' ', 'two\nlines', 'a\u202eb']) {
  assert.equal(badge(text).kind, 'invalid')
}
console.log('Native model listing passed')
