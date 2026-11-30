#!/usr/bin/env bash
# Builds the package of the module of the current folder and writes its sha256, for the step 'Build the package' of action.yml.
# Reads INPUT_OUTPUT_DIRECTORY, and GITHUB_OUTPUT to give the paths of the files.
# Lives in a file, so that a test can run it and read its messages without failing a step.

set -euo pipefail

if [ ! -f metadata.json ]; then
  echo "::error::No metadata.json in $(pwd): set working-directory to the folder of the module"
  exit 1
fi
if ! bundle info puppet-modulebuilder > /dev/null 2>&1; then
  echo "::error::The bundle has no puppet-modulebuilder: add gem 'puppet-modulebuilder' to the Gemfile, then run 'bundle lock --add-checksums'"
  exit 1
fi

mkdir -p "$INPUT_OUTPUT_DIRECTORY"
output_directory="$(cd "$INPUT_OUTPUT_DIRECTORY" && pwd)"
# uses puppet-modulebuilder, so that the package leaves out the files that .pdkignore, .pmtignore or .gitignore name, as on the Forge
package="$(bundle exec ruby -e 'require "puppet/modulebuilder"; puts Puppet::Modulebuilder::Builder.new(Dir.pwd, ARGV[0]).build' "$output_directory")"
name="$(basename "$package")"
# writes the format of sha256sum, so that 'sha256sum --check' verifies a download
(cd "$output_directory" && sha256sum "$name" > "${name}.sha256")
echo "Built ${package}"
cat "${package}.sha256"

echo "package-path=${package}" >> "$GITHUB_OUTPUT"
echo "sha256-path=${package}.sha256" >> "$GITHUB_OUTPUT"
