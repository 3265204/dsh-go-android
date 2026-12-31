import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { test } from 'node:test'
import vm from 'node:vm'

const script = path => readFileSync(new URL('../../' + path, import.meta.url), 'utf8')
const adapter = script('runtime/native/plugin_page.js')
const open = script('src/flutter/assets/web/dsh_web_open.js')

function environment({ embedded = false, content = null } = {}) {
  const calls = []
  const events = {}
  const window = { DshAppOpen: { postMessage: value => calls.push(value) } }
  const subscriptions = new Set()
  const subscribe = listener => {
    subscriptions.add(listener)
    return () => subscriptions.delete(listener)
  }
  if (embedded) window.DshPluginCatalog = { postMessage: value => calls.push(value) }
  let now = 0
  const context = vm.createContext({
    window,
    document: {
      addEventListener(name, fn) { events[name] = fn },
      querySelector() { return null },
    },
    // Keep startup delays and missing-slot timeouts deterministic.
    Date: { now: () => now },
    setTimeout(cb, ms) { now += ms; queueMicrotask(cb) },
  })
  const navigation = {
    openList: () => calls.push('list'),
    openBundle: name => calls.push(name),
    openItem: id => calls.push('item:' + id),
  }
  let dispose, cleanup
  const register = vm.runInContext('(' + adapter + ')', context)
  const render = register({
    get: key => key === 'pluginNavigation' ? navigation : undefined,
    effect(fn) { dispose = fn() },
  }, { actions: { setTab: id => calls.push(id), setView: view => calls.push(view.rowId) } }, {
    subscribe,
    getSnapshot: () => ({
      bundles: new Set(['@example/box']), items: [{ id: 'shell', label: 'Terminal' }], rows: new Set(['@example/box#clock']),
    }),
  }, {
    subscribe,
    getSnapshot: () => [{ id: 'counter', label: 'Counter' }],
  }, {
    useSyncExternalStore: (_, snapshot) => snapshot(),
    useRef: current => ({ current: content ?? current }),
    useLayoutEffect: fn => { cleanup?.(); cleanup = fn() },
    createElement: (type, props, body) => ({ type, props, body }),
  }, 'Manager')
  vm.runInContext(open, context)
  return { window, calls, render, dispose, events, context, subscriptions }
}

test('a body dialog can open and close without resizing a short embedded form', () => {
  const content = {}
  const { window, calls, render, context } = environment({ embedded: true, content })
  const body = context.document.body = {}
  let modal = true, resize, changed
  context.document.querySelector = selector => {
    assert.ok(selector.includes('[role="dialog"][aria-modal="true"]'))
    return modal ? {} : null
  }
  context.ResizeObserver = class {
    constructor(fn) { resize = height => fn([{ contentRect: { height } }]) }
    observe(target) { assert.equal(target, content) }
    disconnect() { resize = null }
  }
  context.MutationObserver = class {
    constructor(fn) { changed = fn }
    observe(target, options) { assert.equal(target, body); assert.equal(options.childList, true) }
    disconnect() { changed = null }
  }
  const api = window.__dshAndroidPlugins
  api.open({ name: '@example/box', inline: true })
  render({ renderSlot: () => null })
  calls.length = 0
  changed()
  resize(164.5)
  changed()
  modal = false
  changed()
  resize(165)
  modal = true
  changed()
  resize(0)
  assert.deepEqual(calls.map(message => JSON.parse(message)), [
    { name: '@example/box', height: 165, modal: true },
    { name: '@example/box', height: 165, modal: false },
    { name: '@example/box', height: 165, modal: true },
    { name: '@example/box', height: 1, modal: true },
  ])
  api.open({ tab: 'counter' })
  render({})
  assert.equal(resize, null)
  assert.equal(changed, null)
})

test('late registration signals a new read only in the embedded directory', () => {
  const { subscriptions, calls, dispose } = environment({ embedded: true })
  for (const listener of subscriptions) listener()
  assert.deepEqual(calls, ['changed'])
  dispose()
  assert.equal(subscriptions.size, 0)
  assert.equal(environment().subscriptions.size, 0)
})

test('example contributes a working counter to its own bundle, component and tab', () => {
  const sample = path => script('test/tool/fixtures/web-plugin/' + path)
  const { name } = JSON.parse(sample('package.json'))
  const slots = new Map()
  let count = 0
  const React = {
    useState: () => [count, fn => { count = fn(count) }],
    createElement: (type, props, ...children) => ({ type, props, children }),
  }
  const loader = { load({ id, factory }) {
    assert.equal(id, name)
    const client = factory(module => {
      assert.equal(module, 'react')
      return React
    })
    client.apply({ slots: {
      inject: (_slot, fn) => fn(),
      register: (options, component) => slots.set(options.name, { options, component }),
    } })
  } }
  vm.runInNewContext(sample('client.js'), { window: { __ModuleLoader__: loader } })
  const config = slots.get('plugins.bundle.config')
  assert.equal(config.options.key, name)
  assert.equal(slots.get('plugins.row.config').options.key, name + '#' + name)
  assert.equal(slots.get('plugins.tab').options.label(), 'Counter')
  const button = () => config.component().children.find(c => c.type === 'button')
  assert.equal(button().children[0], 'Count: 0')
  button().props.onClick()
  assert.equal(button().children[0], 'Count: 1')
})

test('the manager opens the exact bundle regardless of language or title collisions', async () => {
  const { window, calls } = environment()
  window.__dshAppOpen({ pluginPackage: '@example/box', pluginItem: ['Other', '插件'] })
  assert.equal(await window.__dshAppOpening, true)
  assert.deepEqual(calls, ['booted', '@example/box', '{"ok":true,"step":null}'])
})

test('only the live registered tab opens and no untrusted URL is loaded', async () => {
  const { window, calls, dispose } = environment()
  window.__dshAppOpen({ panel: 'plugins', pluginsTab: 'counter' })
  assert.equal(await window.__dshAppOpening, true)
  assert.deepEqual(calls.slice(0, 3), ['booted', 'list', 'counter'])
  calls.length = 0
  window.__dshAppOpen({ panel: 'plugins', pluginsTab: 'extra-counter' })
  assert.equal(await window.__dshAppOpening, false)
  assert.deepEqual(calls, ['booted', '{"ok":false,"step":"pluginsTab"}'])
  dispose()
  assert.equal(window.__dshAndroidPlugins, undefined)
})

test('the embedded config renders through the owner slot and leaving restores the manager', () => {
  const { window, render } = environment()
  const api = window.__dshAndroidPlugins
  assert.deepEqual(JSON.parse(JSON.stringify(api.inventory())), {
    configs: ['@example/box'], tabs: [{ id: 'counter', label: 'Counter' }],
    items: [{ id: 'shell', label: 'Terminal' }], rows: ['@example/box#clock'],
  })
  assert.equal(api.open({ name: 'other', inline: true }), false)
  assert.equal(api.open({ name: '@example/box', tab: 'counter', inline: true }), false)
  assert.equal(api.open({ name: '@example/box', inline: true }), true)
  const page = render({ renderSlot: (slot, owner, target) => [slot, owner.view, target.entryKey] })
  assert.deepEqual(page.body.body, ['plugins.bundle.config', 'page', '@example/box'])
  assert.equal(api.open({ tab: 'counter' }), true)
  assert.equal(render({}).type, 'Manager')
})

test('built-in and component pages require the current DSH registration and exact owner', () => {
  const { window, calls } = environment()
  const api = window.__dshAndroidPlugins
  assert.equal(api.open({ item: 'unknown' }), false)
  assert.equal(api.open({ name: 'other', row: 'clock' }), false)
  assert.equal(api.open({ item: 'shell', tab: 'counter' }), false)
  assert.equal(api.open({ item: 'shell' }), true)
  assert.equal(api.open({ name: '@example/box', row: 'clock' }), true)
  assert.deepEqual(calls, ['item:shell', '@example/box', 'clock'])
})

test('cancelling a stale request never opens the old plugin behind a newer selection', async () => {
  const { window, calls } = environment()
  window.__dshAppOpen({ pluginPackage: 'old' })
  const first = window.__dshAppOpening
  window.__dshAppOpen({ pluginPackage: '@example/box' })
  await Promise.all([first, window.__dshAppOpening])
  assert(!calls.includes('old'))
  assert.equal(calls.filter(v => v === '@example/box').length, 1)
})
