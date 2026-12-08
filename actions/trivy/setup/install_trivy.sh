#!/usr/bin/env bash
# Installs Trivy, for the step 'Install Trivy' of action.yml and of ../scan/action.yml.
# Reads INPUT_TRIVY_VERSION, and RUNNER_ARCH, which the runner gives as X64 or ARM64.
# Lives in a file, so that a test can run it and read its messages without failing a step.

set -euo pipefail

if [ "$RUNNER_ARCH" = ARM64 ]; then arch=ARM64; else arch=64bit; fi
tarball="trivy_${INPUT_TRIVY_VERSION}_Linux-${arch}.tar.gz"
sums="trivy_${INPUT_TRIVY_VERSION}_checksums.txt"
base_url="https://github.com/aquasecurity/trivy/releases/download/v${INPUT_TRIVY_VERSION}"

# Downloads to a new directory, because the repository can contain a file or a directory with the name of the binary.
cd "$(mktemp -d)"
echo "Downloading Trivy binary and checksums..."
curl -fsSL --retry 3 --retry-all-errors -O "${base_url}/${tarball}"
curl -fsSL --retry 3 --retry-all-errors -O "${base_url}/${sums}"

echo "Verifying checksum..."
if ! grep " ${tarball}$" "$sums" | sha256sum --check --status; then
  echo "::error::Checksum verification failed for ${tarball}"
  exit 1
fi
echo "Verification successful!"
tar -xzf "$tarball" trivy
chmod +x trivy
# Installs in a directory that the job owns, so that a hosted runner or a container needs no root access and no sudo.
mkdir -p "${RUNNER_TEMP}/bin"
mv trivy "${RUNNER_TEMP}/bin/trivy"
echo "${RUNNER_TEMP}/bin" >> "$GITHUB_PATH"
# stops the usage data that Trivy sends to Aqua, for every later step of the job, so that a scan the caller runs is also covered
echo "TRIVY_DISABLE_TELEMETRY=true" >> "$GITHUB_ENV"
rm -f "$tarball" "$sums"
"${RUNNER_TEMP}/bin/trivy" version
