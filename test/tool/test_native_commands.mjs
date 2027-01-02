// Run using the installed ARM64 APK, with no inherited account or workspace.
import assert from 'node:assert/strict'
import { execFile, spawnSync } from 'node:child_process'
import { mkdir, mkdtemp, readFile, realpath, rm, symlink, writeFile } from 'node:fs/promises'
import { createServer } from 'node:http'
import { dirname, join, resolve } from 'node:path'
import { once } from 'node:events'
import { promisify } from 'node:util'
import { pathToFileURL } from 'node:url'

assert.equal(process.platform, 'android')
assert.equal(process.arch, 'arm64')
const entry = pathToFileURL(resolve(process.argv[2], 'opt/node_modules/@dsh-go/tools/tools.mjs')).href
const tmp = await mkdtemp(resolve('cache/dsh native 中文-'))
const home = join(tmp, 'home')
const repo = join(home, 'git test')
const run = (name, args, status = 0) => {
  const result = spawnSync(name, args, { cwd: repo, timeout: 30000, encoding: 'utf8' })
  assert.ifError(result.error)
  assert.equal(result.status, status, name + ': ' + result.stderr.slice(-420))
  return result.stdout
}
try {
  await mkdir(repo, { recursive: true })
  Object.assign(process.env, { HOME: home, TMPDIR: tmp, DSH_GO_RUNTIME_ROOT: tmp, PATH: '/system/bin' })
  const tools = join(tmp, 'tmp/dsh-tools')
  await mkdir(join(tools, 'bin'), { recursive: true })
  await writeFile(join(tools, 'bin/bash'), 'old shell wrapper', { mode: 0o700 })
  await import(entry)
  for (const name of ['bash', 'python', 'python3', 'git', 'git-remote-https', 'node', 'pnpm', 'pip3', 'pip']) {
    assert.equal(dirname(await realpath(join(tools, 'bin', name))), dirname(process.execPath), name)
  }
  assert.equal(run('bash', ['-c', 'a=(甲 乙); printf "%s" "$1" ":" "$BASH_VERSINFO" ":" "${a[1]}"', '_', 'a b']), 'a b:5:乙')
  assert.equal(run('bash', ['-c', 'echo partial; exit 13'], 13), 'partial\n')
  // Include the final newline when exercising the pipe and temporary-file paths.
  for (const size of [8192, 8193, 65536, 65537]) {
    const text = 'x'.repeat(size - 1) + '\n'
    assert.equal(run('bash', ['-c', "cat <<'END'\n" + text + 'END\n']), text)
  }
  assert.equal(run('node', ['-p', 'process.platform + "/" + process.arch']), 'android/arm64\n')
  const filename = '中文 data.txt'
  await writeFile(join(repo, filename), '甲乙\n')
  run('python3', ['-c', [
    'import sys, platform, sqlite3, ssl, ctypes, zlib, lzma, json, subprocess, pathlib',
    'assert sys.platform == "android" and platform.machine() == "aarch64"',
    'assert ssl.create_default_context().get_ca_certs()',
    'assert sqlite3.connect(":memory:").execute("select 6*7").fetchone()[0] == 42',
    'assert subprocess.check_output(["bash", "-c", "printf ok"]) == b"ok"',
    'assert pathlib.Path(sys.argv[1]).read_text(encoding="utf-8") == "甲乙\\n"',
  ].join('\n'), filename])
  if (process.env.DSH_GO_OFFICE === '1') {
    assert.ok(JSON.parse(run('dsoffice', ['capabilities'])).conversions)
  } else {
    run('bash', ['-c', 'command -v dsoffice'], 1)
  }
  assert.match(run('pnpm', ['--version']), /^11\./)
  assert.match(run('pip3', ['--version']), /^pip \d+/)
  run('python', ['-c', 'raise ValueError("bad input")'], 1)
  assert.equal(run('python', ['-c', 'print(6 * 7)']), '42\n')
  console.log('Bash argv, Unicode, exit status, Android Node, Python extensions, TLS and subprocess passed')

  run('git', ['init', '--quiet', '--initial-branch=main'])
  run('git', ['add', '--', filename])
  run('git', ['-c', 'user.name=Test', '-c', 'user.email=local@example.invalid', 'commit', '-qm', 'local fixture'])
  assert.equal(run('git', ['log', '-1', '--format=%s']), 'local fixture\n')
  run('git', ['clone', '--no-hardlinks', '-q', '.', '../copy'])
  assert.equal(await readFile(join(home, 'copy', filename), 'utf8'), '甲乙\n')
  run('git', ['-C', '../copy', 'fetch', 'origin'])
  run('git', ['checkout', 'invalid-fixture-branch'], 1)
  assert.equal(run('git', ['status', '--porcelain']), '')
  const requests = []
  const http = createServer((req, res) => {
    requests.push(req.url)
    res.writeHead(404).end()
  }).listen(0, '127.0.0.1')
  await once(http, 'listening')
  try {
    await assert.rejects(promisify(execFile)('git', ['ls-remote', 'http://127.0.0.1:' + http.address().port + '/demo.git'],
      { cwd: repo, timeout: 15000 }), error => error.code === 128)
    assert.ok(requests.some(path => path.startsWith('/demo.git/info/refs')))
  } finally {
    http.close()
    http.closeAllConnections()
  }
  console.log('Git commit, clone, fetch, unknown branch and HTTP transport passed')

  await rm(join(tools, 'bin/bash'))
  await symlink('/old/location', join(tools, 'bin/bash'))
  await import(entry + '?upgrade')
  assert.equal(run('bash', ['-c', 'echo updated']), 'updated\n')
  await rm(join(tools, 'bin'), { recursive: true })
  await symlink(repo, join(tools, 'bin'))
  await assert.rejects(import(entry + '?broken'), /Unexpected Android tools directory/)
  assert.equal(run('/system/bin/cat', [filename]), '甲乙\n')
  console.log('Updated native library paths and refusal of redirected command directory passed')
} finally {
  await rm(tmp, { recursive: true, force: true })
}
