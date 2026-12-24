#!/usr/bin/env bash
# scans the licenses of the production dependencies of a directory, for the step 'Run Trivy license scan' of action.yml.
# reads the INPUT_ variables, which have the names of the inputs of the action.
# lives in a file, so that a test can run it and read its messages without failing a step.

set -euo pipefail

# gives an empty ignore file by default, because without one Trivy reads .trivyignore from the working directory
ignore_file="${INPUT_IGNORE_FILE:-/dev/null}"
# stops when the ignore file does not exist, because Trivy continues without it and hides an incorrect path
if [ ! -e "$ignore_file" ]; then
  echo "ERROR: Ignore file ${ignore_file} not found" >&2
  exit 1
fi

report="$(mktemp)"
trap 'rm -f "$report"' EXIT

args=(--scanners license --list-all-pkgs --disable-telemetry --no-progress --severity "$INPUT_SEVERITY" --ignorefile "$ignore_file")
if [ -n "${INPUT_SKIP_DIRS:-}" ]; then
  args+=(--skip-dirs "$INPUT_SKIP_DIRS")
fi
trivy fs "${args[@]}" --format json --output "$report" "$INPUT_TARGET"

# converts the report, so that one scan gives both the requested format and the lists below
args=(--quiet --format "$INPUT_FORMAT" --ignorefile "$ignore_file")
if [ -n "${INPUT_OUTPUT_FILE:-}" ]; then
  args+=(--output "$INPUT_OUTPUT_FILE")
fi
trivy convert "${args[@]}" "$report"

# warns about these packages, because Trivy has no finding for a package without a license, and an ignore file cannot accept it
missing="$(jq -r '[.Results[]?.Packages[]? | select((.Licenses // []) == []) | "\(.Name)@\(.Version)"] | unique | join(", ")' "$report")"
if [ -n "$missing" ]; then
  echo "::warning::No license found, check by hand: ${missing}"
fi

findings="$(jq -r '[.Results[]?.Licenses[]? | "\(.PkgName) (\(.Name))"] | unique | join(", ")' "$report")"
if [ -n "$findings" ] && [ "$INPUT_EXIT_CODE" != 0 ]; then
  echo "ERROR: Licenses to review: ${findings}" >&2
  exit "$INPUT_EXIT_CODE"
fi
