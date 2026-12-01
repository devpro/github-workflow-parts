#!/usr/bin/env bash
# Applies the examples of a module two times, for the step 'Apply the examples' of action.yml.
# Runs in the folder of the module, and reads INPUT_EXAMPLES.
# Lives in a file, so that a test can run it and read its messages without failing a step.
set -euo pipefail

shopt -s nullglob
manifests=("${INPUT_EXAMPLES}"/*.pp)
if [ ${#manifests[@]} -eq 0 ]; then
  echo "::error::No manifest in ${INPUT_EXAMPLES}"
  exit 1
fi
# Puts the module and the modules of .fixtures.yml in one folder, because puppet apply finds the classes by module path.
bundle exec rake fixtures:prep
module_path="${PWD}/spec/fixtures/modules"
# Gives Puppet a Windows path, because Ruby on Windows does not read the paths of the bash of Git.
if [ "${RUNNER_OS:-}" = Windows ]; then
  module_path="$(cygpath -m "$module_path")"
fi
failed=()
for manifest in "${manifests[@]}"; do
  echo "::group::${manifest}"
  # Reads the detailed exit codes: 0 is no change, 2 is a change, 4 and 6 are failures.
  for run in first second; do
    if bundle exec puppet apply --detailed-exitcodes --modulepath "$module_path" "$manifest"; then
      code=0
    else
      code=$?
    fi
    if [ "$run" = first ] && [ "$code" != 0 ] && [ "$code" != 2 ]; then
      echo "::error file=${manifest}::The first run failed with the exit code ${code}"
      failed+=("$manifest")
      break
    fi
    if [ "$run" = second ] && [ "$code" != 0 ]; then
      echo "::error file=${manifest}::The second run is not idempotent, with the exit code ${code}"
      failed+=("$manifest")
    fi
  done
  echo "::endgroup::"
done
bundle exec rake fixtures:clean
if [ ${#failed[@]} -gt 0 ]; then
  echo "::error::The examples failed: ${failed[*]}"
  exit 1
fi
