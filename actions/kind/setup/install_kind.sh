#!/usr/bin/env bash
# Installs kind and kubectl, for the step 'Install kind and kubectl' of action.yml.
# Reads INPUT_KIND_VERSION, INPUT_KUBECTL_VERSION, and RUNNER_ARCH, which the runner gives as X64 or ARM64.
# Lives in a file, so that a test can run it and read its messages without failing a step.

set -euo pipefail

if [ "$RUNNER_ARCH" = ARM64 ]; then arch=arm64; else arch=amd64; fi
kind_binary="kind-linux-${arch}"
kubectl_url="https://dl.k8s.io/release/${INPUT_KUBECTL_VERSION}/bin/linux/${arch}/kubectl"

# Downloads to a new directory, because the repository can contain a file or a directory with the name of the binary.
cd "$(mktemp -d)"
curl -fsSL --retry 3 --retry-all-errors -O "https://github.com/kubernetes-sigs/kind/releases/download/${INPUT_KIND_VERSION}/${kind_binary}"
curl -fsSL --retry 3 --retry-all-errors -O "https://github.com/kubernetes-sigs/kind/releases/download/${INPUT_KIND_VERSION}/${kind_binary}.sha256sum"
if ! sha256sum --check --status "${kind_binary}.sha256sum"; then
  echo "::error::Checksum verification failed for ${kind_binary}"
  exit 1
fi
curl -fsSL --retry 3 --retry-all-errors -O "$kubectl_url"
# Adds the file name, because the checksum file of kubectl contains only the hash.
kubectl_sha256="$(curl -fsSL --retry 3 --retry-all-errors "${kubectl_url}.sha256")"
if ! echo "${kubectl_sha256}  kubectl" | sha256sum --check --status; then
  echo "::error::Checksum verification failed for kubectl"
  exit 1
fi
# Installs in a directory that the job owns, so that a hosted runner or a container needs no root access and no sudo.
mkdir -p "${RUNNER_TEMP}/bin"
install -m 0755 "$kind_binary" "${RUNNER_TEMP}/bin/kind"
install -m 0755 kubectl "${RUNNER_TEMP}/bin/kubectl"
echo "${RUNNER_TEMP}/bin" >> "$GITHUB_PATH"
"${RUNNER_TEMP}/bin/kind" version
"${RUNNER_TEMP}/bin/kubectl" version --client
