#!/usr/bin/env bash
# scan-python-versions.sh [-o output.csv] <org>
#
# Report root-level .python-version contents for non-archived Python repos
# in a GitHub org, using each repo's default branch without cloning.
# Output: CSV — repo,python_version (blank when the file is absent).
# Multiline files are preserved as quoted, multiline CSV fields.
#
# Required tools: gh (authenticated via `gh auth login`), jq
#
# Examples:
#   ./bin/scan-python-versions.sh Princeton-CDH
#   ./bin/scan-python-versions.sh -o versions.csv Princeton-CDH

set -euo pipefail

usage() {
  echo "Usage: $0 [-o output.csv] <org>"
}

OUTPUT=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -o)
      if [[ $# -lt 2 || -z "$2" ]]; then
        usage >&2
        exit 1
      fi
      OUTPUT="$2"
      shift 2
      ;;
    -h|--help) usage; exit 0 ;;
    --) shift; break ;;
    -*) usage >&2; exit 1 ;;
    *) break ;;
  esac
done

if [[ $# -ne 1 || -z "$1" ]]; then
  usage >&2
  exit 1
fi
ORG="$1"

for tool in gh jq; do
  command -v "$tool" >/dev/null || {
    echo "Required tool not found: $tool" >&2
    exit 1
  }
done

# Fetch the repo list before writing output so authentication/listing errors
# cannot be mistaken for an empty report.
repos=$(gh repo list "$ORG" --no-archived --language python --limit 500 \
  --json name --jq '.[].name')

if [[ -n "$OUTPUT" ]]; then
  exec > "$OUTPUT"
  echo "Writing output to $OUTPUT" >&2
fi

echo "repo,python_version"
echo "Scanning Python repos in $ORG..." >&2

error_file=$(mktemp)
trap 'rm -f "$error_file"' EXIT

while IFS= read -r repo; do
  [[ -n "$repo" ]] || continue
  echo "--- $repo ---" >&2

  # Treat HTTP 404 as an absent file; other errors stop the scan.
  if version=$(gh repo read-file .python-version --repo "$ORG/$repo" 2> "$error_file"); then
    :
  elif grep -Eq '(^|[^0-9])404([^0-9]|$)' "$error_file"; then
    version=""
    echo "  no .python-version found" >&2
  else
    cat "$error_file" >&2
    exit 1
  fi

  jq -nr --arg repo "$repo" --arg version "$version" \
    '[$repo, $version] | @csv'
done <<< "$repos"
