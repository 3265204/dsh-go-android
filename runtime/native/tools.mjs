// Android can relocate the native library directory on every update. Refresh
// aliases before starting DSH and keep them outside the two installed layers.
import { constants, accessSync, existsSync, lstatSync, mkdirSync, readFileSync, readlinkSync, realpathSync, renameSync, rmSync,
  symlinkSync, writeFileSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { rootCertificates } from 'node:tls'
import { randomUUID } from 'node:crypto'

const root = realpathSync(process.env.DSH_GO_RUNTIME_ROOT)
const libs = dirname(process.execPath)
function directory(parent, name) {
  const path = join(parent, name)
  mkdirSync(path, { mode: 0o700, recursive: true })
  if (realpathSync(path) !== path) throw Error('Unexpected Android tools directory')
  return path
}
const base = directory(directory(root, 'tmp'), 'dsh-tools')
const bin = directory(base, 'bin')
const commands = directory(base, 'commands')
const extensions = directory(base, 'extensions')

function link(target, path) {
  accessSync(target, constants.R_OK)
  if (lstatSync(path, { throwIfNoEntry: false })?.isSymbolicLink() && readlinkSync(path) === target) return
  const tmp = path + '.' + randomUUID()
  symlinkSync(target, tmp)
  renameSync(tmp, path)
}

function publishCertificates(path, data) {
  const mode = 0o600
  const stat = lstatSync(path, { throwIfNoEntry: false })
  if (stat?.isFile() && (stat.mode & 0o777) === mode && stat.size === Buffer.byteLength(data) &&
      readFileSync(path, 'utf8') === data) return
  const tmp = path + '.' + randomUUID()
  writeFileSync(tmp, data, { mode, flag: 'wx' })
  renameSync(tmp, path)
}

const tools = {
  pip: 'libdshcmd.so', pip3: 'libdshcmd.so', pnpm: 'libdshcmd.so',
  bash: 'libdshbash.so', node: 'libdshnode.so', python: 'libdshpython.so', python3: 'libdshpython.so',
  git: 'libdshgit.so', 'git-upload-pack': 'libdshgit.so', 'git-receive-pack': 'libdshgit.so',
  'git-upload-archive': 'libdshgit.so', 'git-remote-http': 'libdshgitremote.so', 'git-remote-https': 'libdshgitremote.so',
}
for (const [name, file] of Object.entries(tools)) {
  const target = join(libs, file)
  accessSync(target, constants.X_OK)
  // Android 10+ forbids executing files written into the app's data directory.
  // Replace the old shell wrappers atomically with aliases to APK executables.
  link(target, join(bin, name))
}
const python = JSON.parse(readFileSync(join(import.meta.dirname, 'python.json'), 'utf8'))
for (const name of python.extensions) {
  link(join(libs, 'libdshpy_' + name + '.so'), join(extensions, name + '.so'))
}
link(join(import.meta.dirname, '../../pnpm/bin/pnpm.mjs'), join(commands, 'pnpm.mjs'))
// The full and lightweight builds can replace each other on the same device.
const office = join(import.meta.dirname, '../../../dsh/node_modules/@deepseek-ai/libreoffice-kit/lib/cli.js')
const officeCommand = join(bin, 'dsoffice')
const officeEntry = join(commands, 'office.js')
if (existsSync(office)) {
  link(office, officeEntry)
  link(join(libs, 'libdshcmd.so'), officeCommand)
  process.env.DSH_GO_OFFICE = '1'
} else {
  rmSync(officeCommand, { force: true })
  rmSync(officeEntry, { force: true })
  delete process.env.DSH_GO_OFFICE
}
const certificates = join(base, 'ca.pem')
publishCertificates(certificates, rootCertificates.join('\n') + '\n')
Object.assign(process.env, {
  PATH: bin + ':/system/bin',
  SHELL: join(bin, 'bash'),
  LANG: 'C.UTF-8',
  // Android has no /etc/termcap. Readline needs the keys the xterm view sends.
  TERMCAP: 'xterm-256color|xterm:am:co#80:li#24:cl=\\E[H\\E[2J:ce=\\E[K:up=\\E[A:le=^H:nd=\\E[C:ku=\\E[A:kd=\\E[B:kr=\\E[C:kl=\\E[D:',
  GIT_EXEC_PATH: bin,
  GIT_TEMPLATE_DIR: directory(base, 'git-templates'),
  GIT_SSL_CAINFO: certificates,
  PYTHONHOME: join(import.meta.dirname, 'python'),
  PYTHONPATH: extensions + ':' + join(import.meta.dirname, python.pip),
  PIP_CERT: certificates,
  PIP_USER: '1',
  PYTHONDONTWRITEBYTECODE: '1',
  SSL_CERT_FILE: certificates,
})
