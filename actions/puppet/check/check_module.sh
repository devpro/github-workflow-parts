#!/usr/bin/env bash
# Runs the checks of voxpupuli-test, for the step 'Run the checks' of action.yml.
# Runs in the folder of the module.
# Lives in a file, so that a test can run it and read its messages without failing a step.
set -euo pipefail

failed=()
# Runs the Rake tasks of voxpupuli-test one by one, because its test task stops at the first failure.
for task in check validate lint rubocop spec; do
  echo "::group::rake ${task}"
  bundle exec rake "$task" || failed+=("$task")
  echo "::endgroup::"
done
if [ ${#failed[@]} -gt 0 ]; then
  echo "::error::The Puppet checks failed: ${failed[*]}"
  exit 1
fi
