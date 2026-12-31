// Only synthetic, locally generated bundles run in the temporary profile.
import assert from 'node:assert/strict'
import { createHash } from 'node:crypto'
import { once } from 'node:events'
import { createServer } from 'node:http'
import { existsSync } from 'node:fs'
import { mkdir, readFile, writeFile } from 'node:fs/promises'
import { join } from 'node:path'

async function packageFile({ root, tmp }, name, version, manifest = {}) {
  const { create: archive } = await import(join(root, 'opt/node_modules/tar/dist/esm/index.js'))
  const folder = join(tmp, name + '-' + version)
  const source = join(folder, 'package')
  await mkdir(source, { recursive: true })
  const pkg = {
    name, version, main: './index.js', type: 'module',
    dsh: { bundle: { patch: './cordis.patch.yml', platforms: ['android'] } }, ...manifest,
  }
  await writeFile(join(source, 'package.json'), JSON.stringify(pkg))
  await writeFile(join(source, 'cordis.patch.yml'), '- insert:\n    - id: ' + name + '\n      name: ' + name + '\n')
  await writeFile(join(source, 'index.js'), [
    'import { writeFileSync } from "node:fs"',
    'import { join } from "node:path"',
    'export default function activate() { writeFileSync(join(process.env.HOME, "' + name + '.txt"), "' + version + '") }',
  ].join('\n'))
  const file = join(folder, 'package.tgz')
  await archive({ file, cwd: folder, gzip: true }, ['package'])
  return { file, pkg }
}

export async function verifyPlugins(context) {
  const { tmp, home, start, stop } = context
  const dshHome = join(tmp, 'plugin-profile')
  const profile = join(dshHome, 'profiles/web')
  const snapshot = () => Promise.all(['package.json', 'pnpm-lock.yaml'].map(file => readFile(join(profile, file), 'utf8')))
  const name = 'dsh-test-android-bundle'
  const { file } = await packageFile(context, name, '1.0.0')
  const rpc = await start({ dshHome })
  const initial = await rpc('pluginManager/listBundles')
  assert.deepEqual(initial.filter(b => b.official && b.error).map(b => b.name), [])
  const market = initial.find(b => b.name === '@deepseek-ai/dsh-experimental-plugin-market-bundle')
  assert.equal(market.optional, true)
  assert.equal(market.enabled, false)
  for (const enabled of [true, false]) {
    const change = await rpc('pluginManager/setBundleEnabled', { name: market.name, enabled })
    assert.equal(change.application, 'applied')
    assert.equal((await rpc('pluginManager/listBundles')).find(b => b.name === market.name).enabled, enabled)
    if (enabled) {
      const rows = await rpc('pluginManager/listPlugins')
      for (const moduleName of ['@deepseek-ai/dsh-plugin-market', '@deepseek-ai/dsh-client-ui-plugin-market']) {
        assert.equal(rows.find(row => row.moduleName === moduleName)?.fiberPhase, 'active', moduleName)
      }
    }
  }
  const installed = await rpc('pluginManager/installBundle', { spec: file })
  assert.equal(installed.application, 'applied')
  assert.equal(installed.packageResult.exitCode, 0)
  assert.equal(await readFile(join(home, name + '.txt'), 'utf8'), '1.0.0')
  const row = (await rpc('pluginManager/listPlugins')).find(p => p.moduleName === name)
  assert.equal(row.fiberPhase, 'active')
  assert.equal((await rpc('pluginManager/listBundles')).find(b => b.name === name).removable, true)
  const removed = await rpc('pluginManager/removeBundle', { name })
  assert.equal(removed.packageResult.exitCode, 0)
  assert.ok(['applied', 'restart-required'].includes(removed.application))
  await stop()

  const resumed = await start({ dshHome })
  assert.ok(!(await resumed('pluginManager/listBundles')).some(b => b.name === name))
  const before = await snapshot()
  const invalid = await packageFile(context, 'dsh-test-invalid', '1.0.0', { dsh: {} })
  const rejected = await resumed('pluginManager/installBundle', { spec: invalid.file })
  assert.equal(rejected.error.code, 'not-bundle')
  assert.deepEqual(await snapshot(), before)

  const scripted = await packageFile(context, 'dsh-test-build', '1.0.0', {
    scripts: { postinstall: 'node -e "require(\'fs\').writeFileSync(process.env.HOME+\'/build.test\',\'approved\')"' },
  })
  const blocked = await resumed('pluginManager/installBundle', { spec: scripted.file })
  assert.equal(blocked.packageResult.kind, 'build-blocked')
  assert.equal(blocked.pendingBuilds.length, 1)
  assert.equal(existsSync(join(home, 'build.test')), false)
  assert.deepEqual(await snapshot(), before)
  const approved = await resumed('pluginManager/installBundle', {
    spec: scripted.file, options: { approvedBuilds: blocked.pendingBuilds },
  })
  assert.equal(approved.packageResult.exitCode, 0)
  assert.equal(await readFile(join(home, 'build.test'), 'utf8'), 'approved')
  await stop()
  console.log('Local DSH plugin activation, removal, profile rollback and build approvals passed')
  await verifyRegistry(context)
}

// A custom registry must survive service restarts. Route accidental fallback
// to a separate loopback path so the test never asks npm for the fixture.
async function verifyRegistry(context) {
  const { tmp, home, start, stop } = context
  const dshHome = join(tmp, 'registry-profile')
  const name = 'dsh-test-registry-bundle'
  const versions = {}
  const files = new Map()
  const requests = []
  const server = createServer((req, res) => {
    requests.push(req.url)
    if (files.has(req.url)) return res.writeHead(200, { 'content-type': 'application/octet-stream' }).end(files.get(req.url))
    if (req.url === '/custom/' + name) return res.writeHead(200, { 'content-type': 'application/json' }).end(JSON.stringify({
      name, 'dist-tags': { latest: '1.1.0' }, versions,
      time: Object.fromEntries(Object.keys(versions).map(version => [version, '2024-01-01T00:00:00Z'])),
    }))
    res.writeHead(404).end('{}')
  }).listen(0, '127.0.0.1')
  await once(server, 'listening')
  try {
    const base = 'http://127.0.0.1:' + server.address().port
    const registry = base + '/custom/'
    const launch = () => start({ dshHome, registry: base + '/default/' })
    for (const version of ['1.0.0', '1.1.0', '1.2.0', '2.0.0']) {
      const metadata = version === '2.0.0' ? { engines: { dsh: '>=99.0.0' } } : {}
      // A valid registry manifest can still point at a broken bundle.
      if (version === '1.2.0') metadata.dsh = { bundle: { patch: './missing.yml' } }
      const { file, pkg } = await packageFile(context, name, version, metadata)
      const bytes = await readFile(file)
      files.set('/custom/' + version + '.tgz', bytes)
      const integrity = 'sha512-' + createHash('sha512').update(bytes).digest('base64')
      versions[version] = { ...pkg, dist: { tarball: registry + version + '.tgz', integrity } }
    }
    const initial = await launch()
    const installed = await initial('pluginManager/installBundle', {
      spec: name + '@1.0.0', options: { registry, saveExact: true },
    })
    assert.equal(installed.application, 'applied')
    assert.equal(await readFile(join(home, name + '.txt'), 'utf8'), '1.0.0')
    await stop()

    const resumed = await launch()
    const update = version => resumed('pluginManager/updateBundle', { name, version })
    const upgraded = await update('1.1.0')
    assert.equal(upgraded.result.packageResult?.exitCode, 0)
    assert.equal(upgraded.result.version, '1.1.0')
    assert.equal((await update('2.0.0')).result.error.code, 'incompatible-version')
    assert.equal((await update('1.0.0')).result.error.code, 'invalid-spec')
    const broken = await update('1.2.0')
    assert.equal(broken.step, 'install')
    assert.equal(broken.restore?.packageResult?.exitCode, 0)
    assert.equal(broken.result.application, 'failed')
    assert.equal((await resumed('pluginManager/listBundles')).find(b => b.name === name).version, '1.1.0')
    await stop()

    const updated = await launch()
    assert.equal(await readFile(join(home, name + '.txt'), 'utf8'), '1.1.0')
    const removed = await updated('pluginManager/removeBundle', { name })
    assert.equal(removed.packageResult?.exitCode, 0)
    await stop()
    const cleaned = await launch()
    assert.ok(!(await cleaned('pluginManager/listBundles')).some(b => b.name === name))
    const registryFile = join(dshHome, 'profiles/web/.plugin-manager/registries.json')
    assert.deepEqual(JSON.parse(await readFile(registryFile, 'utf8')), {})
    assert.ok(requests.includes('/custom/1.1.0.tgz'))
    assert.ok(requests.every(path => path.startsWith('/custom/')))
    await stop()
    console.log('Custom registry, version checks, upgrade and removal across restarts passed')
  } finally {
    server.close()
    server.closeAllConnections()
  }
}
