#!/usr/bin/env bash
# Installs Terraform, for the step 'Install Terraform' of action.yml.
# Reads INPUT_TERRAFORM_VERSION, and RUNNER_ARCH, which the runner gives as X64 or ARM64.
# Lives in a file, so that a test can run it and read its messages without failing a step.

set -euo pipefail

if [ "$RUNNER_ARCH" = ARM64 ]; then arch=arm64; else arch=amd64; fi
zip="terraform_${INPUT_TERRAFORM_VERSION}_linux_${arch}.zip"
sums="terraform_${INPUT_TERRAFORM_VERSION}_SHA256SUMS"
base_url="https://releases.hashicorp.com/terraform/${INPUT_TERRAFORM_VERSION}"

# Downloads to a new directory, because the repository can contain a file or a directory with the name of the binary.
cd "$(mktemp -d)"
echo "Downloading Terraform binary and checksums..."
curl -fsSL --retry 3 --retry-all-errors -O "${base_url}/${zip}"
curl -fsSL --retry 3 --retry-all-errors -O "${base_url}/${sums}"

echo "Verifying checksum..."
if ! grep " ${zip}$" "$sums" | sha256sum --check --status; then
  echo "::error::Checksum verification failed for ${zip}"
  exit 1
fi
echo "Verification successful!"
unzip -o "$zip"
chmod +x terraform
# Installs in a directory that the job owns, so that a hosted runner or a container needs no root access and no sudo.
mkdir -p "${RUNNER_TEMP}/bin"
mv terraform "${RUNNER_TEMP}/bin/terraform"
echo "${RUNNER_TEMP}/bin" >> "$GITHUB_PATH"
# stops the checkpoint calls, which send the version and platform to HashiCorp, for every later step of the job
echo "CHECKPOINT_DISABLE=1" >> "$GITHUB_ENV"
rm -f "$zip" "$sums"
"${RUNNER_TEMP}/bin/terraform" version
