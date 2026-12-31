// Only synthetic, locally generated bundles run in the temporary profile.
import assert from 'node:assert/strict'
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
}
