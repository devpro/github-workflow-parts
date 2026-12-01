#!/usr/bin/env bash
# Installs chart-releaser, for the step 'Install chart-releaser' of action.yml.
# Reads INPUT_CHART_RELEASER_VERSION, INPUT_CHART_RELEASER_SHA256, INPUT_CHART_RELEASER_SHA256_ARM64,
# and RUNNER_ARCH, which the runner gives as X64 or ARM64.
# Lives in a file, so that a test can run it and read its messages without failing a step.

set -euo pipefail

if [ "$RUNNER_ARCH" = ARM64 ]; then
  arch=arm64
  sha256="$INPUT_CHART_RELEASER_SHA256_ARM64"
else
  arch=amd64
  sha256="$INPUT_CHART_RELEASER_SHA256"
fi
tarball="chart-releaser_${INPUT_CHART_RELEASER_VERSION#v}_linux_${arch}.tar.gz"

# Downloads to a new directory, because the repository can contain a file or a directory with the name of the binary.
cd "$(mktemp -d)"
curl -fsSL --retry 3 --retry-all-errors -O "https://github.com/helm/chart-releaser/releases/download/${INPUT_CHART_RELEASER_VERSION}/${tarball}"
if ! echo "${sha256}  ${tarball}" | sha256sum --check --status; then
  echo "::error::Checksum verification failed for ${tarball}"
  exit 1
fi
tar -xzf "$tarball" cr
# Installs in a directory that the job owns, so that a hosted runner or a container needs no root access and no sudo.
mkdir -p "${RUNNER_TEMP}/bin"
mv cr "${RUNNER_TEMP}/bin/cr"
echo "${RUNNER_TEMP}/bin" >> "$GITHUB_PATH"
"${RUNNER_TEMP}/bin/cr" version
