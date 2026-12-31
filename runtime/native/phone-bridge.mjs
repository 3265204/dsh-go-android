// Only the app-owned phone endpoint participates. Its paths are fixed relative to
// the installed tools layer, never derived from an MCP server or workspace.
import { once } from 'node:events'
import { readFileSync } from 'node:fs'
import { createConnection } from 'node:net'
import { fileURLToPath } from 'node:url'
import { ReadBuffer, serializeMessage } from '@modelcontextprotocol/client'

const relay = fileURLToPath(new URL('../../../dsh-app/phone/relay.cjs', import.meta.url))
const config = fileURLToPath(new URL('../../../../var/lib/dsh-app/phone/bridge.json', import.meta.url))

export function phoneTransport(server) {
  if (server.transport === 'stdio' && server.dshGoPhoneCaller === true && server.serverName === 'phone' &&
      server.command === process.execPath && server.args?.length === 2 &&
      server.args[0] === relay && server.args[1] === config) return new PhoneTransport()
}

// The endpoint is replaced on each engine launch. Only a failed connect may fall
// back to loopback. Once the greeting is sent, never replay a request.
export async function connectPhone(signal) {
  signal?.throwIfAborted()
  if (process.env.DSH_APP_SAFE_MODE === '1') throw Error('Phone bridge unavailable in safe mode')
  let endpoint
  try {
    endpoint = JSON.parse(readFileSync(config, 'utf8'))
  } catch {
    throw Error('Phone bridge unavailable')
  }
  if (endpoint?.v !== 1 || typeof endpoint.token !== 'string' || !endpoint.token) {
    throw Error('Invalid phone bridge configuration')
  }
  const targets = []
  if (typeof endpoint.abstract === 'string' && endpoint.abstract) targets.push({ path: '\0' + endpoint.abstract })
  const port = endpoint.tcpPort
  if (Number.isInteger(port) && port > 0 && port <= 65535) targets.push({ host: '127.0.0.1', port })
  for (const target of targets) {
    const timeout = AbortSignal.timeout(3000)
    const pending = signal ? AbortSignal.any([signal, timeout]) : timeout
    const socket = createConnection(target)
    try {
      await once(socket, 'connect', { signal: pending })
    } catch {
      socket.destroy()
      signal?.throwIfAborted()
      continue
    }
    if (signal?.aborted) {
      socket.destroy()
      signal.throwIfAborted()
    }
    socket.setNoDelay(true)
    socket.write(JSON.stringify({ dshPhone: 1, token: endpoint.token }) + '\n')
    return socket
  }
  throw Error('Phone bridge unreachable')
}

// Android ARM translation can stall inside fork(), before the SDK can start
// its timeout. Use the same MCP framing directly on the authenticated socket.
class PhoneTransport {
  #abort = new AbortController()
  #buffer = new ReadBuffer()
  #socket
  #started = false

  async start() {
    if (this.#started || this.#abort.signal.aborted) throw Error('Phone transport already started or closed')
    this.#started = true
    try {
      const socket = await connectPhone(this.#abort.signal)
      if (this.#abort.signal.aborted) {
        socket.destroy()
        throw Error('Phone transport closed')
      }
      this.#socket = socket
      socket.once('close', () => this.close())
      socket.on('error', error => this.onerror?.(error))
      socket.on('data', chunk => {
        try {
          this.#buffer.append(chunk)
          for (let message; (message = this.#buffer.readMessage()) !== null;) this.onmessage?.(message)
        } catch {
          this.onerror?.(Error('Invalid phone bridge message'))
          this.close()
        }
      })
    } catch (error) {
      await this.close()
      throw error
    }
  }

  async send(message) {
    const socket = this.#socket
    if (!socket || socket.destroyed) throw Error('Phone transport is not connected')
    await new Promise((resolve, reject) => {
      socket.write(serializeMessage(message), error => error ? reject(error) : resolve())
    })
  }

  async close() {
    if (this.#abort.signal.aborted) return
    this.#abort.abort()
    this.#buffer.clear()
    this.#socket?.destroy()
    this.#socket = undefined
    this.onclose?.()
  }
}
