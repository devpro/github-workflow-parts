#!/usr/bin/env bash
# Installs Ruby and the build tools when one is missing, for the step 'Install Ruby' of action.yml.
# Lives in a file, so that a test can run it and read its messages without failing a step.

set -euo pipefail

missing=()
command -v ruby > /dev/null || missing+=(ruby)
# Checks the headers and libffi, because gems with native extensions compile against them, fiddle for example.
if command -v ruby > /dev/null && ! ruby -rmkmf -e '' > /dev/null 2>&1; then
  missing+=(ruby-dev)
fi
if ! compgen -G '/usr/include/ffi.h' > /dev/null && ! compgen -G '/usr/include/*/ffi.h' > /dev/null; then
  missing+=(libffi-dev)
fi
command -v make > /dev/null || missing+=(make)
command -v g++ > /dev/null || missing+=(g++)
if [ ${#missing[@]} -eq 0 ]; then
  ruby --version
  exit 0
fi
# Uses sudo only when a package is missing, because a job must not need root access when the runner has Ruby.
if ! sudo -n true 2> /dev/null; then
  echo "::error::Missing packages ${missing[*]}, and sudo is not available to install them: use a runner or an image that has Ruby"
  exit 1
fi
echo "Installing ${missing[*]} from the packages of the runner OS..."
sudo apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends ruby ruby-dev libffi-dev make g++
ruby --version
