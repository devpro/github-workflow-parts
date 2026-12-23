#!/usr/bin/env node
// Serves the repositories of a folder over HTTP to the holder of a token, as GitHub serves a private repository.
// Usage: serve_private_repository.mjs <folder> <token>, prints the port it listens on

import { spawn } from 'node:child_process'
import { createServer } from 'node:http'

const [folder, token] = process.argv.slice(2)
const expected = `basic ${Buffer.from(`x-access-token:${token}`).toString('base64')}`

const server = createServer((request, response) => {
  if (request.headers.authorization?.toLowerCase() !== expected.toLowerCase()) {
    response.writeHead(401, { 'WWW-Authenticate': 'Basic realm="test"' }).end()
    return
  }
  const { pathname, search } = new URL(request.url, 'http://localhost')
  const backend = spawn('git', ['http-backend'], {
    env: {
      ...process.env,
      GIT_PROJECT_ROOT: folder,
      GIT_HTTP_EXPORT_ALL: '1',
      GIT_PROTOCOL: request.headers['git-protocol'] ?? '',
      HTTP_CONTENT_ENCODING: request.headers['content-encoding'] ?? '',
      REQUEST_METHOD: request.method,
      PATH_INFO: pathname,
      QUERY_STRING: search.slice(1),
      CONTENT_TYPE: request.headers['content-type'] ?? '',
    },
  })
  const chunks = []
  backend.stdout.on('data', (chunk) => chunks.push(chunk))
  backend.on('close', () => {
    const answer = Buffer.concat(chunks)
    const end = answer.indexOf('\r\n\r\n')
    const headers = Object.fromEntries(answer.subarray(0, end).toString().split('\r\n').map((line) => line.split(/: (.*)/s, 2)))
    const { Status: status = '200', ...others } = headers
    response.writeHead(Number.parseInt(status, 10), others).end(answer.subarray(end + 4))
  })
  request.pipe(backend.stdin)
})
server.listen(0, '127.0.0.1', () => console.log(server.address().port))
