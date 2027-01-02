// Exercise the shipped JSONL backend and workspace schema without a live account.
import assert from 'node:assert/strict'
import { mkdir, mkdtemp, readFile, rm, writeFile } from 'node:fs/promises'
import { join, resolve } from 'node:path'
import { pathToFileURL } from 'node:url'
import { zstdCompressSync } from 'node:zlib'

const root = resolve(process.argv[2] ?? process.env.DSH_GO_RUNTIME_ROOT)
process.env.DSH_GO_RUNTIME_ROOT = root
const modulePath = name => pathToFileURL(join(root, 'opt/dsh/node_modules/@deepseek-ai', name, 'lib/index.js'))
const { Context } = await import(modulePath('cordis'))
const { JsonlSessionPersistence } = await import(modulePath('dsh-session-persistence-jsonl'))
const { sessionFormatCatalog } = await import(modulePath('dsh-session-format-catalog'))
const { workspaceDomainSpec: { tables } } = await import(modulePath('dsh-workspace'))
const oldRoot = '/data/user/10/dsh.go.android/files/runtime/rootfs'
async function checkSession(temp, cwd, project) {
  const id = 'legacy-session'
  const dir = join(temp, project, id)
  await mkdir(dir, { recursive: true })
  const native = join(root, 'root/workspace')
  const version = sessionFormatCatalog.currentVersion
  const header = sessionFormatCatalog.encodeCurrentHeader({
    id, version, createdAt: 1700000000000, isSeeded: false, delegationDepth: 0, cwd,
  }, 0)
  const file = join(dir, 'session.v' + version + '.jsonl.zstd')
  const original = zstdCompressSync(JSON.stringify(header) + '\n')
  await writeFile(file, original)
  const store = new JsonlSessionPersistence(new Context(), { root: temp })
  const rows = await store.list()
  assert.equal(rows.length, 1)
  assert.equal(rows[0].header.cwd, native)
  assert.equal(rows[0].location.path, file)
  assert.equal((await store.stat(id)).header.cwd, native)
  const handle = await store.open(id, 'read')
  try {
    assert.equal(handle.header.cwd, native)
    await handle.read()
  } finally {
    await handle.close()
  }
  await (await store.prepare(id)).commit(snapshot => assert.equal(snapshot.header.cwd, native))
  assert.deepEqual(await readFile(file), original)
  for (const [path, expected] of [
    [cwd, native], ['/root', join(root, 'root')], ['/root/a 空格', join(root, 'root/a 空格')],
    [native, native], ['/sdcard/Download', '/sdcard/Download'], ['/rooted', '/rooted'],
    ['/root/../data', '/root/../data'],
    [oldRoot + '/root', join(root, 'root')],
    ['/data/data/dsh.go.android/files/runtime/rootfs/root/有 空格', join(root, 'root/有 空格')],
    ...[oldRoot + '/root/../other', oldRoot + '/rooted', oldRoot + '/tmp',
      '/data/user/10/dsh.go.android.test/files/runtime/rootfs/root',
      '/data/user/0/example.app/files/runtime/rootfs/root'].map(path => [path, path]),
  ]) {
    const parsed = tables.workspaces.valueSchema.parse({
      path, title: cwd, sessionIds: [id], createdAt: '2026-01-01', updatedAt: '2026-01-01',
    })
    assert.equal(parsed.path, expected)
    assert.equal(parsed.title, cwd)
    const environment = tables.environments.valueSchema.parse({
      resources: [{ kind: 'dir', path }, { kind: 'dir', path: '/root/second' }],
      createdAt: parsed.createdAt, updatedAt: parsed.updatedAt,
    })
    assert.deepEqual(environment.resources.map(r => r.path), [expected, join(root, 'root/second')])
  }
  // The real file-locking addon lives in the APK. Exercise it on the device.
  if (process.platform === 'android') {
    const writer = await store.open(id, 'write')
    try {
      assert.equal(writer.header.cwd, native)
      await writer.append([{ type: 'workspace-root/change', seq: 0, time: 1700000000001, data: { cwd: native } }])
    } finally {
      await writer.close()
    }
    const updated = await readFile(file)
    assert.ok(updated.length > original.length)
    assert.deepEqual(updated.subarray(0, original.length), original)
    const reader = await store.open(id, 'read')
    try {
      assert.equal((await reader.read()).events[0].data.cwd, native)
    } finally {
      await reader.close()
    }
    assert.equal((await store.list()).length, 1)
  }
  // Converting the public cwd must not relax the backend's file identity check.
  await writeFile(file, zstdCompressSync(JSON.stringify({ ...header, cwd: '/root/elsewhere' }) + '\n'))
  await assert.rejects(store.stat(id), /corrupt session log/)
}

const temp = await mkdtemp(join(root, 'session-fixture-'))
try {
  await checkSession(join(temp, 'pre-node'), '/root/workspace', '--root-workspace--')
  await checkSession(join(temp, 'old-app'), oldRoot + '/root/workspace',
    '--data-user-10-dsh.go.android-files-runtime-rootfs-root-workspace--')
  console.log('Native session and workspace upgrades from pre-Node and the old Android package passed')
} finally {
  await rm(temp, { recursive: true, force: true })
}
