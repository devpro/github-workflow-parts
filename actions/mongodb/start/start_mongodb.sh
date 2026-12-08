#!/usr/bin/env bash
# Installs and starts MongoDB, for the step 'Install & start MongoDB' of action.yml.
# Reads INPUT_MONGODB_VERSION, INPUT_MONGOSH_VERSION, INPUT_MONGOSH_SHA256, INPUT_MONGOSH_SHA256_ARM64,
# INPUT_PORT, INPUT_REPLICA_SET, and RUNNER_ARCH, which the runner gives as X64 or ARM64.
# Lives in a file, so that a test can run it and read its messages without failing a step.

set -euo pipefail

# Sets the default version only here, because the workflows that call this action pass an empty input.
mongodb_version="${INPUT_MONGODB_VERSION:-9.0.8}"
if [ "$RUNNER_ARCH" = ARM64 ]; then
  mongodb_archive="mongodb-linux-aarch64-ubuntu2404-${mongodb_version}.tgz"
  mongosh_archive="mongosh-${INPUT_MONGOSH_VERSION}-linux-arm64.tgz"
  mongosh_sha256="$INPUT_MONGOSH_SHA256_ARM64"
else
  mongodb_archive="mongodb-linux-x86_64-ubuntu2404-${mongodb_version}.tgz"
  mongosh_archive="mongosh-${INPUT_MONGOSH_VERSION}-linux-x64.tgz"
  mongosh_sha256="$INPUT_MONGOSH_SHA256"
fi
# uses the default port also when the input is empty, because a reusable workflow passes its own input, empty when unset
port="${INPUT_PORT:-27017}"
replica_set="$INPUT_REPLICA_SET"

# Downloads to a new directory, because the repository can contain a file or a directory with the name of an archive.
cd "$(mktemp -d)"

echo "Downloading MongoDB server and mongosh..."
curl -fsSL --retry 3 --retry-all-errors -O "https://fastdl.mongodb.org/linux/${mongodb_archive}"
curl -fsSL --retry 3 --retry-all-errors -O "https://fastdl.mongodb.org/linux/${mongodb_archive}.sha256"
curl -fsSL --retry 3 --retry-all-errors -O "https://github.com/mongodb-js/mongosh/releases/download/v${INPUT_MONGOSH_VERSION}/${mongosh_archive}"

echo "Verifying checksums..."
if ! sha256sum --check --status "${mongodb_archive}.sha256"; then
  echo "::error::Checksum verification failed for ${mongodb_archive}"
  exit 1
fi
if ! echo "${mongosh_sha256}  ${mongosh_archive}" | sha256sum --check --status; then
  echo "::error::Checksum verification failed for ${mongosh_archive}"
  exit 1
fi

# Installs in a directory that the job owns, so that the job needs no root access and no sudo.
mkdir -p "${RUNNER_TEMP}/bin" "${RUNNER_TEMP}/mongodb/data"
tar xzf "$mongodb_archive" --strip-components=2 -C "${RUNNER_TEMP}/bin" --wildcards "*/bin/mongod"
tar xzf "$mongosh_archive" --strip-components=2 -C "${RUNNER_TEMP}/bin" --wildcards "*/bin/mongosh"
echo "${RUNNER_TEMP}/bin" >> "$GITHUB_PATH"
export PATH="${RUNNER_TEMP}/bin:$PATH"
rm -f "$mongodb_archive" "${mongodb_archive}.sha256" "$mongosh_archive"
# stops the usage data that mongosh sends to MongoDB, before its first start, and keeps the setting in the home folder for the later steps
mongosh --nodb --quiet --eval "disableTelemetry()"

# Starts the server with --fork, because a container has no systemd.
log="${RUNNER_TEMP}/mongodb/mongod.log"
args=(--dbpath "${RUNNER_TEMP}/mongodb/data" --bind_ip 127.0.0.1 --port "$port" --fork --logpath "$log")
check='db.runCommand({ ping: 1 })'
if [[ -n "$replica_set" ]]; then
  args+=(--replSet "$replica_set")
  # Initiates the replica set on the first check that the server answers, then waits for the node to become primary.
  check="try { rs.status() } catch (e) { rs.initiate({ _id: '${replica_set}', members: [{ _id: 0, host: '127.0.0.1:${port}' }] }) }"
  check+=" quit(db.hello().isWritablePrimary ? 0 : 1)"
fi
# Increases the soft limit of open files, because the server keeps one file open for each collection and each index.
# Containers often have a limit of 1024, and the server then stops with "Too many open files".
# MongoDB recommends 64000 in its production notes, but the soft limit cannot exceed the hard limit.
soft="$(ulimit -Sn)"
if [[ "$soft" != unlimited ]] && (( soft < 64000 )); then
  hard="$(ulimit -Hn)"
  if [[ "$hard" == unlimited ]] || (( hard > 64000 )); then
    hard=64000
  fi
  ulimit -Sn "$hard"
fi
# Prints the log when the server does not start, because only the log gives the cause and the runner does not keep it.
if ! mongod "${args[@]}"; then
  cat "$log"
  exit 1
fi
for _ in $(seq 1 30); do
  if mongosh --host "127.0.0.1:${port}" --quiet --eval "$check" >/dev/null 2>&1; then
    mongod --version | head -1
    exit 0
  fi
  echo "MongoDB not ready yet, retrying in 1 second..."
  sleep 1
done
echo "::error::MongoDB was not ready within 30 seconds"
cat "$log"
exit 1
