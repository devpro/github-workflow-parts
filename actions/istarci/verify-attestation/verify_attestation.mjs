#!/usr/bin/env node
// Verifies the IstarCI attestations of a commit and shows the best one in the job summary.
// Fails on an invalid attestation, and on any other answer than a valid one only when REQUIRED is "true".

import { spawnSync } from 'node:child_process'
import { appendFileSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'

const NOTES_REF = 'refs/notes/istarci'
const NAMESPACE = 'istarci'
const STATEMENT_TYPE = 'https://in-toto.io/Statement/v1'
const PREDICATE_TYPE = 'https://in-toto.io/attestation/test-result/v0.1'
const RANK = ['valid', 'unknown-signer', 'invalid', 'none']

const { COMMIT = '', SIGNERS_FILE = '', REQUIRED, TOKEN, DEFAULT_BRANCH = 'main' } = process.env
const REPOSITORY_URL = `${process.env.GITHUB_SERVER_URL}/${process.env.GITHUB_REPOSITORY}`
const directory = mkdtempSync(join(process.env.RUNNER_TEMP || tmpdir(), 'istarci-attestation-'))
const repository = join(directory, 'repository.git')

function run(command, args, input = '') {
  const env = { ...process.env, LC_ALL: 'C', GIT_TERMINAL_PROMPT: '0' }
  delete env.TOKEN
  if (TOKEN && /^https?:/.test(REPOSITORY_URL)) {
    // gives the token in the environment, because the arguments of a process are readable by the other processes
    env.GIT_CONFIG_COUNT = '1'
    env.GIT_CONFIG_KEY_0 = `http.${new URL(REPOSITORY_URL).origin}/.extraheader`
    env.GIT_CONFIG_VALUE_0 = `AUTHORIZATION: basic ${Buffer.from(`x-access-token:${TOKEN}`).toString('base64')}`
  }
  const result = spawnSync(command, args, { env, input, timeout: 120_000, maxBuffer: 64 * 1024 * 1024 })
  if (result.error) throw new Error(`${command}: ${result.error.message}`)
  return { ok: result.status === 0, output: result.stdout.toString('utf8'), error: result.stderr.toString('utf8').trim() }
}

const git = (...args) => run('git', ['-C', repository, ...args])

// Answers whether the remote has the ref, and fails when the remote cannot be read.
function fetchRef(ref, target, ...options) {
  const { ok, error } = git('fetch', '--quiet', '--no-tags', ...options, REPOSITORY_URL, `+${ref}:${target}`)
  if (!ok && !/couldn't find remote ref/i.test(error)) throw new Error(error.split('\n')[0])
  return ok
}

function readStatement(payload) {
  const statement = JSON.parse(payload.toString('utf8'))
  const { result, configuration = [] } = statement.predicate ?? {}
  if (statement._type !== STATEMENT_TYPE || statement.predicateType !== PREDICATE_TYPE) throw new Error('is not a test result')
  if (statement.subject?.length !== 1 || statement.subject[0].digest?.gitCommit !== COMMIT) throw new Error('is about another commit')
  if (!['PASSED', 'WARNED'].includes(result)) throw new Error('is not about a run that passed')
  const facts = configuration.find((entry) => entry.uri?.startsWith('pkg:npm/%40devpro/istarci@'))?.annotations ?? {}
  return { result, facts, images: configuration.filter((entry) => entry.digest?.sha256) }
}

function check(line, signers) {
  let payload
  const signature = join(directory, 'signature')
  try {
    const envelope = JSON.parse(line)
    payload = Buffer.from(envelope.payload, 'base64')
    writeFileSync(signature, envelope.signature)
  } catch {
    return { state: 'invalid', reason: 'is not an attestation of IstarCI' }
  }
  if (!run('ssh-keygen', ['-Y', 'check-novalidate', '-n', NAMESPACE, '-s', signature], payload).ok) {
    return { state: 'invalid', reason: 'does not have the signature of its content' }
  }
  let statement
  try {
    statement = readStatement(payload)
  } catch (error) {
    return { state: 'invalid', reason: error instanceof SyntaxError ? 'is not JSON' : error.message }
  }
  const found = run('ssh-keygen', ['-Y', 'find-principals', '-s', signature, '-f', signers])
  const signer = found.ok ? found.output.split('\n')[0].trim() : ''
  if (signer && run('ssh-keygen', ['-Y', 'verify', '-f', signers, '-I', signer, '-n', NAMESPACE, '-s', signature], payload).ok) {
    return { state: 'valid', signer, ...statement }
  }
  // gives nothing of its content, because anybody who can push a note can write it
  return { state: 'unknown-signer', reason: `has a key that ${SIGNERS_FILE} of ${DEFAULT_BRANCH} does not allow` }
}

function verify() {
  run('git', ['init', '--quiet', '--bare', repository])
  if (!fetchRef(NOTES_REF, NOTES_REF)) return { state: 'none', reason: 'the repository has no attestation' }
  const note = git('notes', `--ref=${NOTES_REF}`, 'show', COMMIT)
  if (!note.ok) return { state: 'none', reason: 'the commit has no attestation' }
  const signers = join(directory, 'allowed_signers')
  fetchRef(`refs/heads/${DEFAULT_BRANCH}`, 'refs/heads/default', '--depth=1', '--filter=blob:none')
  writeFileSync(signers, git('show', `refs/heads/default:${SIGNERS_FILE}`).output)
  const answers = note.output.split('\n').filter((line) => line.trim()).map((line) => check(line, signers))
  return answers.sort((a, b) => RANK.indexOf(a.state) - RANK.indexOf(b.state))[0] ?? { state: 'none', reason: 'the note of the commit is empty' }
}

// Writes a value as plain text, because a statement can contain Markdown, HTML or a line that the runner reads as a command.
const plain = (value) => String(value ?? '').replace(/[^\x20-\x7e]/g, ' ').replace(/[&<>|`*_[\]\\@#:]/g, (character) => `&#${character.codePointAt(0)};`)

function summaryOf(answer) {
  const { state, reason, signer, result, facts, images } = answer
  const title = '### Local run attested by IstarCI\n\n'
  if (state !== 'valid') return `${title}**${state === 'none' ? 'No attestation' : state === 'invalid' ? 'Invalid attestation' : 'Unknown signer'}**: ${plain(reason)}.\n`
  const jobs = Array.isArray(facts.jobs) ? facts.jobs : []
  const skipped = Array.isArray(facts.skipped) ? facts.skipped : []
  const seconds = Math.round((Date.parse(facts.finishedOn) - Date.parse(facts.startedOn)) / 1000)
  const notes = (job) => [job.kept ? 'kept from an earlier run' : '', job.ofTheMachine ? 'checks the machine, not the commit' : ''].filter(Boolean).join(', ')
  return [
    `${title}**${result === 'PASSED' ? 'Passed' : 'Passed, with less than the CI'}** on ${facts.remoteRunner ? 'a remote runner' : 'the machine'} of ${plain(signer)}`,
    ` in ${Number.isFinite(seconds) ? seconds : '?'} s, on ${plain(facts.finishedOn)}, with IstarCI ${plain(facts.version)}.\n\n`,
    '| Job | Result | Seconds | Note |\n|---|---|---|---|\n',
    ...jobs.map((job) => `| ${plain(job.name)} | ${plain(job.status)} | ${plain(job.seconds)} | ${notes(job)} |\n`),
    ...(skipped.length ? ['\n<details><summary>Not run</summary>\n\n', ...skipped.map((part) => `- ${plain(part.job)}${part.action ? `, ${plain(part.action)}` : ''}: ${plain(part.reason)}\n`), '\n</details>\n'] : []),
    ...(images.length ? ['\n<details><summary>Images</summary>\n\n', ...images.map((image) => `- ${plain(image.name)}, sha256 ${plain(image.digest.sha256)}\n`), '\n</details>\n'] : []),
    '\nThis is a claim of the signer, not a control: the CI still decides.\n',
  ].join('')
}

let answer
try {
  answer = verify()
} catch (error) {
  answer = { state: 'none', unreadable: true, reason: `the attestations could not be read: ${error.message}` }
} finally {
  rmSync(directory, { recursive: true, force: true })
}

const failed = answer.state === 'invalid' || (REQUIRED === 'true' && answer.state !== 'valid')
// annotates only what needs a look, because a commit without an attestation is an ordinary one
const level = failed ? 'error' : answer.state === 'unknown-signer' || answer.unreadable ? 'warning' : ''
if (process.env.GITHUB_STEP_SUMMARY && (level || answer.state === 'valid')) appendFileSync(process.env.GITHUB_STEP_SUMMARY, summaryOf(answer))
if (process.env.GITHUB_OUTPUT) appendFileSync(process.env.GITHUB_OUTPUT, `state=${answer.state}\n`)

const short = COMMIT.slice(0, 7).replace(/[^0-9a-f]/g, '')
const detail = (answer.state === 'valid' ? `attested by ${answer.signer}` : answer.reason).replace(/[^\x20-\x7e]/g, ' ')
const text = `${short} is ${answer.state}: ${detail}`
console.log(level ? `::${level} title=IstarCI attestation::${text.replaceAll('%', '%25')}` : text)
process.exitCode = failed ? 1 : 0
