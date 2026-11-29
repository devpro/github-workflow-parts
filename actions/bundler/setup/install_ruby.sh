#!/usr/bin/env bash
# Installs Ruby and the build tools when one is missing, for the step 'Install Ruby' of action.yml.
# Reads INPUT_RUBY_VERSION and INPUT_RUBY_SHA256 on Windows only.
# Lives in a file, so that a test can run it and read its messages without failing a step.

set -euo pipefail

# Installs Ruby+Devkit of RubyInstaller on Windows, because a Windows image has no package manager,
# and the Devkit gives the MSYS2 tools that compile the native extensions of the gems.
if [ "${RUNNER_OS:-}" = Windows ]; then
  wanted="${INPUT_RUBY_VERSION%-*}"
  if command -v ruby > /dev/null && [ "$(ruby -e 'print RUBY_VERSION')" = "$wanted" ]; then
    ruby --version
    exit 0
  fi
  # Downloads to a new directory, because the repository can contain a file with the name of the installer.
  cd "$(mktemp -d)"
  installer="rubyinstaller-devkit-${INPUT_RUBY_VERSION}-x64.exe"
  curl -fsSL --retry 3 -o "$installer" \
    "https://github.com/oneclick/rubyinstaller2/releases/download/RubyInstaller-${INPUT_RUBY_VERSION}/${installer}"
  if ! echo "${INPUT_RUBY_SHA256}  ${installer}" | sha256sum --check --status; then
    echo "::error::Checksum verification failed for ${installer}"
    exit 1
  fi
  ruby_dir="$(cygpath -w "${RUNNER_TEMP}/ruby")"
  echo "Installing Ruby ${INPUT_RUBY_VERSION} with its Devkit in ${ruby_dir}..."
  # Keeps the options as they are, because the bash of Git converts an argument that starts with a slash to a path.
  MSYS2_ARG_CONV_EXCL='*' "./${installer}" /verysilent /currentuser "/dir=${ruby_dir}" \
    /tasks=noassocfiles,nomodpath,noridkinstall /components=ruby,msys2
  # Starts the first login shell of MSYS2, which creates the keyring of pacman, because RubyInstaller installs with pacman the MSYS2 packages a gem asks for,
  # libffi for fiddle, and the bash of Git never starts that shell.
  # Stops the gpg-agent that the keyring started, because it keeps the output of the step open and the step never ends.
  MSYSTEM=MSYS CHERE_INVOKING=1 "$(cygpath -u "${ruby_dir}")/msys64/usr/bin/bash.exe" -lc 'gpgconf --homedir /etc/pacman.d/gnupg --kill all'
  printf '%s\\bin\n' "$ruby_dir" >> "$GITHUB_PATH"
  "$(cygpath -u "${ruby_dir}")/bin/ruby" --version
  exit 0
fi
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
