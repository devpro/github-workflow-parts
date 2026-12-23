#!/usr/bin/env bash
# Tests the verification of IstarCI attestations on local repositories, with keys made for the test.

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
verify="${repo_root}/actions/istarci/verify-attestation/verify_attestation.mjs"
work="$(mktemp -d)"
server=""
cleanup() {
  if [ -n "$server" ]; then kill "$server" 2> /dev/null || true; fi
  rm -rf "$work"
}
trap cleanup EXIT
export GIT_CONFIG_GLOBAL=/dev/null
export GIT_AUTHOR_NAME=T GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=T GIT_COMMITTER_EMAIL=t@example.com

repo="${work}/repo"
git init --quiet -b main "$repo"
ssh-keygen -q -t ed25519 -N '' -C test -f "${work}/key"
ssh-keygen -q -t ed25519 -N '' -C test -f "${work}/other"
mkdir -p "${repo}/.github"
echo "dev@example.com namespaces=\"istarci\" $(cut -d ' ' -f 1,2 "${work}/key.pub")" > "${repo}/.github/istarci_allowed_signers"
git -C "$repo" add -A
git -C "$repo" commit --quiet -m first

# Writes the attestation of a commit, for a statement about another commit when there is a third argument.
attest() {
  local commit="$1" key="$2" subject="${3:-$1}"
  STATEMENT="$(COMMIT="$subject" node -e '
    const annotations = {
      version: "1.0.0", startedOn: "2026-01-01T00:00:00.000Z", finishedOn: "2026-01-01T00:01:30.000Z", remoteRunner: false,
      jobs: [{ name: "build | <img src=x>", status: "success", seconds: 12 }], skipped: [{ job: "deploy", reason: "its condition is not met" }],
    }
    console.log(JSON.stringify({
      _type: "https://in-toto.io/Statement/v1", subject: [{ digest: { gitCommit: process.env.COMMIT } }],
      predicateType: "https://in-toto.io/attestation/test-result/v0.1",
      predicate: { result: "PASSED", configuration: [{ name: "istarci", uri: "pkg:npm/%40devpro/istarci@1.0.0", annotations }] },
    }))')"
  printf '%s' "$STATEMENT" > "${work}/payload"
  ssh-keygen -q -Y sign -f "$key" -n istarci < "${work}/payload" > "${work}/signature" 2> /dev/null
  WORK="$work" node -e '
    const read = (name) => require("node:fs").readFileSync(process.env.WORK + "/" + name)
    console.log(JSON.stringify({ payloadType: "application/vnd.in-toto+json", payload: read("payload").toString("base64"), signature: read("signature").toString(), signer: "" }))
  ' | git -C "$repo" notes --ref=istarci add -f -F - "$commit" 2> /dev/null
}

# Runs the verification of a commit, and checks its state and its exit status.
expect() {
  local label="$1" state="$2" status="$3" commit="$4" required="${5:-false}" got=0
  : > "${work}/output"
  : > "${work}/summary"
  COMMIT="$commit" REQUIRED="$required" TOKEN="${TEST_TOKEN:-}" DEFAULT_BRANCH=main GITHUB_SERVER_URL="${SERVER_URL:-$work}" GITHUB_REPOSITORY="${REMOTE_NAME:-repo}" SIGNERS_FILE=.github/istarci_allowed_signers \
    GITHUB_OUTPUT="${work}/output" GITHUB_STEP_SUMMARY="${work}/summary" "$verify" > "${work}/log" || got=$?
  if [ "$got" != "$status" ] || ! grep -qx "state=${state}" "${work}/output"; then
    echo "ERROR: ${label}: expected ${state} and ${status}, got $(cat "${work}/output") and ${got}" >&2
    cat "${work}/log" >&2
    exit 1
  fi
  echo "OK: ${label}"
}

commit="$(git -C "$repo" rev-parse HEAD)"
expect "a repository without attestations passes" none 0 "$commit"
if grep -q '^::' "${work}/log" || [ -s "${work}/summary" ]; then
  echo "ERROR: a commit without an attestation is annotated" >&2
  exit 1
fi
expect "a repository without attestations fails when one is required" none 1 "$commit" true

attest "$commit" "${work}/key"
expect "an allowed signer is valid" valid 0 "$commit" true
grep -q '^| build &#124; &#60;img src=x&#62; | success | 12 |' "${work}/summary"
grep -q 'in 90 s' "${work}/summary"

git -C "$repo" commit --quiet --allow-empty -m second
second="$(git -C "$repo" rev-parse HEAD)"
expect "another commit has none" none 0 "$second"
attest "$second" "${work}/key" "$commit"
expect "the attestation of another commit fails" invalid 1 "$second"

# Approves the other key on a branch, which must change nothing.
git -C "$repo" checkout --quiet -b feature
echo "me@example.com $(cut -d ' ' -f 1,2 "${work}/other.pub")" >> "${repo}/.github/istarci_allowed_signers"
git -C "$repo" commit --quiet -a -m approve
branch="$(git -C "$repo" rev-parse HEAD)"
attest "$branch" "${work}/other"
expect "a branch cannot approve its own key" unknown-signer 0 "$branch"
if grep -q 'build' "${work}/summary"; then
  echo "ERROR: the summary shows the content of an unknown signer" >&2
  exit 1
fi
expect "an unknown signer fails when an attestation is required" unknown-signer 1 "$branch" true

# Reads the repository as a private one on GitHub is read, over HTTP and with the token only.
attest "$commit" "${work}/key"
node "${repo_root}/test/serve_private_repository.mjs" "$work" test-token > "${work}/port" &
server=$!
for _ in $(seq 50); do
  if [ -s "${work}/port" ]; then break; fi
  sleep 0.1
done
SERVER_URL="http://127.0.0.1:$(cat "${work}/port")"
export SERVER_URL
TEST_TOKEN=test-token expect "a private repository is read with the token" valid 0 "$commit" true
TEST_TOKEN=wrong expect "a private repository is not read with another token" none 1 "$commit" true
grep -q "could not be read" "${work}/log"
unset SERVER_URL

git -C "$repo" notes --ref=istarci show "$commit" | sed 's/"payload":"eyJ/"payload":"eyI/' | git -C "$repo" notes --ref=istarci add -f -F - "$commit" 2> /dev/null
expect "a changed payload fails" invalid 1 "$commit"

REMOTE_NAME=nowhere expect "a remote that cannot be read passes" none 0 "$commit"
grep -q "^::warning .*does not appear to be a git repository" "${work}/log"
