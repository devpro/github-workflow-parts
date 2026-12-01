#!/usr/bin/env bash
# Replaces curl in a test, so that a script of an action gets the downloads of the test, without the network.
# A test puts a link named curl to this file first on the PATH,
# and puts in the folder FAKE_CURL_FILES a file for each URL, named as the last part of the URL.
# Writes that file to the file of -o, to the last part of the URL with -O, or to the standard output.
# Fails as curl --fail does for a URL without a file, so that a test gives only the downloads it needs.

set -euo pipefail

output=""
remote_name=false
url=""
while [ $# -gt 0 ]; do
  case "$1" in
    -o)
      output="$2"
      shift
      ;;
    -O)
      remote_name=true
      ;;
    --retry)
      shift
      ;;
    -*)
      ;;
    *)
      url="$1"
      ;;
  esac
  shift
done
if [ -z "$url" ]; then
  echo "fake curl: no URL" >&2
  exit 2
fi
source_file="${FAKE_CURL_FILES:?the folder of the downloads}/${url##*/}"
if [ ! -f "$source_file" ]; then
  echo "curl: (22) The requested URL returned error: 404" >&2
  exit 22
fi
if [ "$remote_name" = true ]; then
  output="${url##*/}"
fi
if [ -n "$output" ]; then
  cp "$source_file" "$output"
else
  cat "$source_file"
fi
