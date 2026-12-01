#!/usr/bin/env bash
# Installs Opengrep, for the step 'Install Opengrep' of action.yml.
# Reads INPUT_OPENGREP_VERSION, INPUT_OPENGREP_SHA256, INPUT_OPENGREP_SHA256_ARM64,
# and RUNNER_ARCH, which the runner gives as X64 or ARM64.
# Lives in a file, so that a test can run it and read its messages without failing a step.

set -euo pipefail

if [ "$RUNNER_ARCH" = ARM64 ]; then
  binary=opengrep_linux_aarch64
  sha256="$INPUT_OPENGREP_SHA256_ARM64"
else
  binary=opengrep_linux_x86
  sha256="$INPUT_OPENGREP_SHA256"
fi

# Downloads to a new directory, because the repository can contain a file or a directory with the name of the binary.
cd "$(mktemp -d)"
curl -fsSL --retry 3 --retry-all-errors -O "https://github.com/opengrep/opengrep/releases/download/${INPUT_OPENGREP_VERSION}/${binary}"
if ! echo "${sha256}  ${binary}" | sha256sum --check --status; then
  echo "::error::Checksum verification failed for ${binary}"
  exit 1
fi
# Installs in a directory that the job owns, so that a hosted runner or a container needs no root access and no sudo.
mkdir -p "${RUNNER_TEMP}/bin"
install -m 0755 "$binary" "${RUNNER_TEMP}/bin/opengrep"
echo "${RUNNER_TEMP}/bin" >> "$GITHUB_PATH"
"${RUNNER_TEMP}/bin/opengrep" --version
