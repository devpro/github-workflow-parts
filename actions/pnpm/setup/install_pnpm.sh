#!/usr/bin/env bash
# Installs pnpm, for the step 'Install pnpm' of action.yml.
# Reads INPUT_PNPM_VERSION, INPUT_PNPM_SHA256, INPUT_PNPM_SHA256_ARM64,
# and RUNNER_ARCH, which the runner gives as X64 or ARM64.
# Lives in a file, so that a test can run it and read its messages without failing a step.

set -euo pipefail

if [ "$RUNNER_ARCH" = ARM64 ]; then
  tarball=pnpm-linux-arm64.tar.gz
  sha256="$INPUT_PNPM_SHA256_ARM64"
else
  tarball=pnpm-linux-x64.tar.gz
  sha256="$INPUT_PNPM_SHA256"
fi

# Downloads to a new directory, because the repository can contain a file or a directory with the name of the archive.
cd "$(mktemp -d)"
curl -fsSL --retry 3 --retry-all-errors -O "https://github.com/pnpm/pnpm/releases/download/v${INPUT_PNPM_VERSION}/${tarball}"
if ! echo "${sha256}  ${tarball}" | sha256sum --check --status; then
  echo "::error::Checksum verification failed for ${tarball}"
  exit 1
fi
# Installs the whole archive in a directory of its own, because the binary loads the files of dist next to it.
# Uses a directory that the job owns, so that a hosted runner or a container needs no root access and no sudo.
rm -rf "${RUNNER_TEMP}/pnpm"
mkdir -p "${RUNNER_TEMP}/pnpm"
tar -xzf "$tarball" -C "${RUNNER_TEMP}/pnpm"
rm -f "$tarball"
echo "${RUNNER_TEMP}/pnpm" >> "$GITHUB_PATH"
"${RUNNER_TEMP}/pnpm/pnpm" --version
