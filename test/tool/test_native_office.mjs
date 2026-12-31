import assert from 'node:assert/strict'
import { existsSync } from 'node:fs'
import { writeFile } from 'node:fs/promises'
import { join } from 'node:path'

export async function verifyOffice({ rpc, sessionId, root, cwd }) {
  const { zipSync, strToU8 } = await import(join(root, 'opt/node_modules/fflate/esm/index.mjs'))
  const file = join(cwd, '中文 预览.docx')
  const { skills } = await rpc('skills/list', { request: { sessionId } })
  const render = path => rpc('officeKit/render', { workspaceFileScopeId: sessionId, path, priority: 'foreground' })
  const full = existsSync(join(root, 'opt/dsh/node_modules/@deepseek-ai/libreoffice-kit-wasm/assets/dsoffice.wasm'))
  assert.equal(skills.some(skill => skill.name === 'office'), full)
  if (!full) {
    await assert.rejects(render(file), /HTTP 404/)
    console.log('Lightweight build hides the Office skill and renderer')
    return
  }
  const ns = 'http://schemas.openxmlformats.org'
  const mime = 'application/vnd.openxmlformats-'
  const bytes = zipSync({
    '[Content_Types].xml': strToU8('<Types xmlns="' + ns + '/package/2006/content-types">' +
      '<Default Extension="rels" ContentType="' + mime + 'package.relationships+xml"/>' +
      '<Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ' +
      'ContentType="' + mime + 'officedocument.wordprocessingml.document.main+xml"/></Types>'),
    '_rels/.rels': strToU8('<Relationships xmlns="' + ns + '/package/2006/relationships">' +
      '<Relationship Id="r1" Type="' + ns + '/officeDocument/2006/relationships/officeDocument" ' +
      'Target="word/document.xml"/></Relationships>'),
    'word/document.xml': strToU8('<w:document xmlns:w="' + ns + '/wordprocessingml/2006/main">' +
      '<w:body><w:p><w:r><w:t>ARM64 中文预览</w:t></w:r></w:p></w:body></w:document>'),
  })
  await writeFile(file, bytes)
  const pdf = await render(file)
  assert.ok(Buffer.isBuffer(pdf.data))
  assert.equal(pdf.data.length, pdf.bytes)
  assert.equal(pdf.data.subarray(0, 5).toString(), '%PDF-')
  const again = await render(file)
  assert.deepEqual(again.data, pdf.data)
  await writeFile(file, 'not an Office document')
  await assert.rejects(render(file), /document-render\/failed/)
  await assert.rejects(render(join(cwd, '中文 space.txt')), /document-render\/failed/)
  await assert.rejects(render(join(cwd, 'missing.docx')), /workspace-file\/not-found/)
  console.log('Office skill, document preview, repeat read and invalid input passed')
}
