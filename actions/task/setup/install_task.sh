#!/usr/bin/env bash
# Installs Task, for the step 'Install Task' of action.yml.
# Reads INPUT_TASK_VERSION, and RUNNER_ARCH, which the runner gives as X64 or ARM64.
# Lives in a file, so that a test can run it and read its messages without failing a step.

set -euo pipefail

if [ "$RUNNER_ARCH" = ARM64 ]; then arch=arm64; else arch=amd64; fi
tarball="task_linux_${arch}.tar.gz"
sums=task_checksums.txt
base_url="https://github.com/go-task/task/releases/download/${INPUT_TASK_VERSION}"

# Downloads to a new directory, because the repository can contain a file or a directory with the name of the binary.
cd "$(mktemp -d)"
echo "Downloading Task binary and checksums..."
curl -fsSL --retry 3 --retry-all-errors -O "${base_url}/${tarball}"
curl -fsSL --retry 3 --retry-all-errors -O "${base_url}/${sums}"

echo "Verifying checksum..."
if ! grep " ${tarball}$" "$sums" | sha256sum --check --status; then
  echo "::error::Checksum verification failed for ${tarball}"
  exit 1
fi
echo "Verification successful!"
tar -xzf "$tarball" task
# Installs in a directory that the job owns, so that a hosted runner or a container needs no root access and no sudo.
mkdir -p "${RUNNER_TEMP}/bin"
mv task "${RUNNER_TEMP}/bin/task"
echo "${RUNNER_TEMP}/bin" >> "$GITHUB_PATH"
rm -f "$tarball" "$sums"
"${RUNNER_TEMP}/bin/task" --version
