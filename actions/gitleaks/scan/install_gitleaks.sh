#!/usr/bin/env bash
# installs gitleaks, for the step 'Install gitleaks' of action.yml
# reads INPUT_GITLEAKS_VERSION, and RUNNER_ARCH, which the runner gives as X64 or ARM64
# lives in a file, so that a test can run it and read its messages without failing a step

set -euo pipefail

if [ "$RUNNER_ARCH" = ARM64 ]; then arch=arm64; else arch=x64; fi
tarball="gitleaks_${INPUT_GITLEAKS_VERSION}_linux_${arch}.tar.gz"
sums="gitleaks_${INPUT_GITLEAKS_VERSION}_checksums.txt"
base_url="https://github.com/gitleaks/gitleaks/releases/download/v${INPUT_GITLEAKS_VERSION}"

# downloads to a new directory, because the repository can contain a file or a directory with the name of the binary
cd "$(mktemp -d)"
echo "Downloading gitleaks binary and checksums..."
curl -fsSL --retry 3 --retry-all-errors -O "${base_url}/${tarball}"
curl -fsSL --retry 3 --retry-all-errors -O "${base_url}/${sums}"

echo "Verifying checksum..."
if ! grep " ${tarball}$" "$sums" | sha256sum --check --status; then
  echo "::error::Checksum verification failed for ${tarball}"
  exit 1
fi
echo "Verification successful!"
tar -xzf "$tarball" gitleaks
chmod +x gitleaks
# installs in a directory that the job owns, so that a hosted runner or a container needs no root access and no sudo
mkdir -p "${RUNNER_TEMP}/bin"
mv gitleaks "${RUNNER_TEMP}/bin/gitleaks"
echo "${RUNNER_TEMP}/bin" >> "$GITHUB_PATH"
rm -f "$tarball" "$sums"
"${RUNNER_TEMP}/bin/gitleaks" version
