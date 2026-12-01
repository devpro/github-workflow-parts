#!/usr/bin/env bash
# Installs Cosign, for the step 'Install Cosign' of action.yml.
# Reads INPUT_COSIGN_VERSION, and RUNNER_ARCH, which the runner gives as X64 or ARM64.
# Lives in a file, so that a test can run it and read its messages without failing a step.

set -euo pipefail

if [ "$RUNNER_ARCH" = ARM64 ]; then arch=arm64; else arch=amd64; fi
binary="cosign-linux-${arch}"
sums=cosign_checksums.txt
base_url="https://github.com/sigstore/cosign/releases/download/${INPUT_COSIGN_VERSION}"

# Downloads to a new directory, because the repository can contain a file or a directory with the name of the binary.
cd "$(mktemp -d)"
echo "Downloading Cosign binary and checksums..."
curl -fsSL --retry 3 --retry-all-errors -O "${base_url}/${binary}"
curl -fsSL --retry 3 --retry-all-errors -O "${base_url}/${sums}"

echo "Verifying checksum..."
if ! grep " ${binary}$" "$sums" | sha256sum --check --status; then
  echo "::error::Checksum verification failed for ${binary}"
  exit 1
fi
echo "Verification successful!"
rm "$sums"
chmod +x "$binary"
# Installs in a directory that the job owns, so that a hosted runner or a container needs no root access and no sudo.
mkdir -p "${RUNNER_TEMP}/bin"
mv "$binary" "${RUNNER_TEMP}/bin/cosign"
echo "${RUNNER_TEMP}/bin" >> "$GITHUB_PATH"
"${RUNNER_TEMP}/bin/cosign" version
