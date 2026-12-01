#!/usr/bin/env bash
# Installs kube-linter, for the step 'Install kube-linter' of action.yml.
# Reads INPUT_KUBE_LINTER_VERSION, INPUT_KUBE_LINTER_SHA256, INPUT_KUBE_LINTER_SHA256_ARM64,
# and RUNNER_ARCH, which the runner gives as X64 or ARM64.
# Lives in a file, so that a test can run it and read its messages without failing a step.

set -euo pipefail

if [ "$RUNNER_ARCH" = ARM64 ]; then
  tarball=kube-linter-linux_arm64.tar.gz
  sha256="$INPUT_KUBE_LINTER_SHA256_ARM64"
else
  tarball=kube-linter-linux.tar.gz
  sha256="$INPUT_KUBE_LINTER_SHA256"
fi

# Downloads to a new directory, because the repository can contain a file or a directory with the name of the binary.
cd "$(mktemp -d)"
curl -fsSL --retry 3 --retry-all-errors -O "https://github.com/stackrox/kube-linter/releases/download/${INPUT_KUBE_LINTER_VERSION}/${tarball}"
if ! echo "${sha256}  ${tarball}" | sha256sum --check --status; then
  echo "::error::Checksum verification failed for ${tarball}"
  exit 1
fi
tar -xzf "$tarball" kube-linter
# Installs in a directory that the job owns, so that a hosted runner or a container needs no root access and no sudo.
mkdir -p "${RUNNER_TEMP}/bin"
mv kube-linter "${RUNNER_TEMP}/bin/kube-linter"
echo "${RUNNER_TEMP}/bin" >> "$GITHUB_PATH"
"${RUNNER_TEMP}/bin/kube-linter" version
