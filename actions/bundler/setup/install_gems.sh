#!/usr/bin/env bash
# Installs the gems of a Gemfile.lock, for the step 'Install the gems' of action.yml.
# Runs in the working directory of the action, and reads INPUT_GEMFILE and INPUT_BUNDLER_VERSION.
# Lives in a file, so that a test can run it and read its messages without failing a step.
set -euo pipefail

gemfile="$(realpath "$INPUT_GEMFILE")"
# Gives Ruby a Windows path, because Ruby on Windows does not read the paths of the bash of Git.
if [ "${RUNNER_OS:-}" = Windows ]; then
  gemfile="$(cygpath -m "$gemfile")"
fi
lock="${gemfile}.lock"
if [ ! -f "$lock" ]; then
  echo "::error::${INPUT_GEMFILE}.lock is missing: commit the lock file, so that each run installs the same gems"
  exit 1
fi
# Requires the Bundler of this step, because a Bundler of another version downloads the locked version without verifying it.
locked="$(awk '/^BUNDLED WITH$/ { getline; gsub(/ /, ""); print }' "$lock")"
if [ "$locked" != "$INPUT_BUNDLER_VERSION" ]; then
  echo "::error::${INPUT_GEMFILE}.lock is bundled with Bundler '${locked}', not ${INPUT_BUNDLER_VERSION}: run 'bundle _${INPUT_BUNDLER_VERSION}_ update --bundler'"
  exit 1
fi
# Requires a checksum for each locked gem, because Bundler does not verify a gem that has none.
unchecked="$(awk '
  /^[A-Z]/ { section = $0 }
  section == "GEM" && /^    [^ ]/ { gsub(/^ +/, ""); gems[$0] = 1 }
  section == "CHECKSUMS" && /^  [^ ].* sha256=[0-9a-f]+$/ { gsub(/^ +| sha256=.*$/, ""); sums[$0] = 1 }
  END { for (gem in gems) if (!(gem in sums)) print gem }
' "$lock" | sort)"
if [ -n "$unchecked" ]; then
  echo "::error::${INPUT_GEMFILE}.lock has no checksum for $(echo "$unchecked" | paste -sd ',' | sed 's/,/, /g'): run 'bundle lock --add-checksums'"
  exit 1
fi
{
  echo "BUNDLE_GEMFILE=${gemfile}"
  echo "BUNDLE_PATH=${RUNNER_TEMP}/bundle"
  echo "BUNDLE_FROZEN=true"
} >> "$GITHUB_ENV"
export BUNDLE_GEMFILE="$gemfile" BUNDLE_PATH="${RUNNER_TEMP}/bundle" BUNDLE_FROZEN=true
bundle install --jobs 4 --retry 3
