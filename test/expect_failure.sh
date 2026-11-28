#!/usr/bin/env bash
# Runs a command that must fail, and passes only when it fails and a line of its output is the expected line.
# Matches a whole line, so that a failure for another reason, or for one more reason, fails the test.
# Usage: test/expect_failure.sh <expected line> <command> [<argument>...]
# Writes the output of the command to a file, so that the runner does not read its workflow commands as errors of the step.

set -euo pipefail

if [ $# -lt 2 ]; then
  echo "Usage: $0 <expected line> <command> [<argument>...]" >&2
  exit 2
fi
expected="$1"
shift

output="$(mktemp)"
trap 'rm -f "$output"' EXIT
code=0
"$@" > "$output" 2>&1 || code=$?

# prefixes each line, so that the runner does not read a workflow command in the output
show_output() {
  sed 's/^/  | /' "$output"
}

if [ "$code" -eq 0 ]; then
  show_output
  echo "ERROR: '$*' passed, but it must fail with '${expected}'" >&2
  exit 1
fi
if ! grep -qxF -- "$expected" "$output"; then
  show_output
  echo "ERROR: '$*' failed with the exit code ${code}, but no line of its output is '${expected}'" >&2
  exit 1
fi
echo "'$*' failed with the exit code ${code} and '${expected}', as expected"
