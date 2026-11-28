#!/usr/bin/env bash
# Installs Bundler from its gem on rubygems.org, for the step 'Install Bundler' of action.yml.
# Reads INPUT_BUNDLER_VERSION.
# Lives in a file, so that a test can run it and read its messages without failing a step.

set -euo pipefail

# Downloads to a new directory, because the repository can contain a file with the name of the gem.
cd "$(mktemp -d)"
gem_file="bundler-${INPUT_BUNDLER_VERSION}.gem"
curl -fsSL --retry 3 -o "$gem_file" "https://rubygems.org/downloads/${gem_file}"
expected="$(curl -fsSL --retry 3 "https://rubygems.org/api/v2/rubygems/bundler/versions/${INPUT_BUNDLER_VERSION}.json" | jq -r '.sha // empty')"
if [ -z "$expected" ]; then
  echo "::error::rubygems.org gives no checksum for Bundler ${INPUT_BUNDLER_VERSION}"
  exit 1
fi
if ! echo "${expected}  ${gem_file}" | sha256sum --check --status; then
  echo "::error::Checksum verification failed for ${gem_file}"
  exit 1
fi
# Installs in the home of the user, so that the job needs no root access.
gem install --user-install --local --no-document "$gem_file"
bin_dir="$(ruby -e 'print Gem.user_dir')/bin"
echo "$bin_dir" >> "$GITHUB_PATH"
"${bin_dir}/bundle" --version
