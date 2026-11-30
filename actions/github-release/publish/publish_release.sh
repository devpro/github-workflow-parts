#!/usr/bin/env bash
# Publishes the files as the release of a tag, for the step 'Publish the release' of action.yml.
# Reads INPUT_TAG, INPUT_FILES and INPUT_TOKEN, and GITHUB_API_URL, GITHUB_REPOSITORY, GITHUB_SHA and GITHUB_OUTPUT of the runner.
# Lives in a file, so that a test can run it and read its messages without failing a step.

set -euo pipefail

api="${GITHUB_API_URL:-https://api.github.com}/repos/${GITHUB_REPOSITORY}"
headers=(-H "Authorization: Bearer ${INPUT_TOKEN}" -H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28")

files=()
while IFS= read -r file; do
  [ -n "$file" ] || continue
  if [ ! -f "$file" ]; then
    echo "::error::No file ${file} to upload"
    exit 1
  fi
  files+=("$file")
done <<< "$INPUT_FILES"
if [ ${#files[@]} -eq 0 ]; then
  echo "::error::No file to upload: give at least one path in files"
  exit 1
fi

# skips a tag with a published release, so that a version is released only one time
status="$(curl -sS -o /dev/null -w '%{http_code}' "${headers[@]}" "${api}/releases/tags/${INPUT_TAG}")"
case "$status" in
  200)
    echo "The release ${INPUT_TAG} is already published"
    echo "published=false" >> "$GITHUB_OUTPUT"
    echo "release-url=${GITHUB_SERVER_URL:-https://github.com}/${GITHUB_REPOSITORY}/releases/tag/${INPUT_TAG}" >> "$GITHUB_OUTPUT"
    exit 0
    ;;
  404) ;;
  *)
    echo "::error::GitHub gave the HTTP status ${status} for the release ${INPUT_TAG}"
    exit 1
    ;;
esac

# deletes the drafts of the tag that a failed run left, because a draft can have only some of the assets
drafts="$(curl -fsS "${headers[@]}" "${api}/releases?per_page=100" \
  | jq -r --arg tag "$INPUT_TAG" '.[] | select(.draft and .tag_name == $tag) | .id')"
for id in $drafts; do
  echo "Deleting the draft release ${id} of ${INPUT_TAG}"
  curl -fsS -X DELETE "${headers[@]}" "${api}/releases/${id}"
done

body="$(jq -n --arg tag "$INPUT_TAG" --arg sha "$GITHUB_SHA" \
  '{tag_name: $tag, target_commitish: $sha, name: $tag, draft: true, generate_release_notes: true}')"
release="$(curl -fsS -X POST "${headers[@]}" -d "$body" "${api}/releases")"
id="$(jq -r '.id' <<< "$release")"
upload_url="$(jq -r '.upload_url' <<< "$release")"
upload_url="${upload_url%%\{*}"

for file in "${files[@]}"; do
  name="$(basename "$file")"
  echo "Uploading ${name}"
  curl -fsS -o /dev/null -X POST "${headers[@]}" -H "Content-Type: application/octet-stream" \
    --data-binary "@${file}" "${upload_url}?name=$(jq -rn --arg name "$name" '$name | @uri')"
done

# publishes after the last upload, because an immutable release refuses a new asset once it is published
release_url="$(curl -fsS -X PATCH "${headers[@]}" -d '{"draft": false}' "${api}/releases/${id}" | jq -r '.html_url')"
echo "Published ${release_url}"
echo "published=true" >> "$GITHUB_OUTPUT"
echo "release-url=${release_url}" >> "$GITHUB_OUTPUT"
