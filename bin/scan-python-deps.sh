#!/usr/bin/env bash
# scan-python-deps.sh [--no-deps] [-o output.csv] <org>
#
# Lists non-archived Python repos in a GitHub org, finds dependency files
# without cloning, and resolves pinned versions with uv pip compile.
# Output: CSV — repo,file,package,version
#
# Required tools:
#   gh    GitHub CLI (https://cli.github.com), authenticated via `gh auth login`
#   uv    Python package manager (https://docs.astral.sh/uv/getting-started/installation/)
#   jq    JSON processor (https://jqlang.org), usually available via brew/apt
#
# Options:
#   --no-deps        only report direct dependencies, not transitive ones
#   -o output.csv    write CSV output to a file (default: stdout)
#
# Examples:
#   # print all deps (direct + transitive) to stdout
#   ./scan-python-deps.sh my-github-org
#
#   # write to a CSV file
#   ./scan-python-deps.sh -o deps.csv my-github-org
#
#   # direct deps only, errors to a log file
#   ./scan-python-deps.sh --no-deps -o deps.csv my-github-org 2>errors.log

set -euo pipefail

NO_DEPS=""
OUTPUT=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-deps) NO_DEPS="--no-deps"; shift ;;
    -o) OUTPUT="$2"; shift 2 ;;
    *) break ;;
  esac
done

ORG="${1:?Usage: $0 [--no-deps] [-o output.csv] <org>}"

# Redirect stdout to file if -o was specified
if [[ -n "$OUTPUT" ]]; then
  exec > "$OUTPUT"
  echo "Writing output to $OUTPUT" >&2
fi

# Patterns of dependency files to look for
DEP_PATTERN='requirements.*\.txt$|pyproject\.toml$|setup\.cfg$'

# Parse "package==version" lines from uv pip compile output into CSV
compile_to_csv() {
  local repo="$1" filepath="$2"
  grep -E '^[A-Za-z]' \
    | grep '==' \
    | awk -F'==' -v repo="$repo" -v file="$filepath" \
        '{print repo "," file "," $1 "," $2}'
}

echo "repo,file,package,version"
echo "Scanning Python repos in $ORG..." >&2

gh repo list "$ORG" \
  --no-archived \
  --language python \
  --limit 500 \
  --json name \
  --jq '.[].name' | while read -r repo; do

  echo "--- $repo ---" >&2

  # Find dep files via git tree API — no clone needed
  dep_files=$(
    gh api "repos/$ORG/$repo/git/trees/HEAD?recursive=1" 2>/dev/null \
      | jq -r --arg pat "$DEP_PATTERN" '.tree[] | select(.path | test($pat)) | .path' \
      || true
  )

  if [ -z "$dep_files" ]; then
    echo "  no dep files found" >&2
    continue
  fi

  while read -r filepath; do
    echo "  compiling $filepath" >&2

    # Fetch file content (base64-encoded) without cloning
    raw=$(
      gh api "repos/$ORG/$repo/contents/$filepath" \
        --jq '.content' 2>/dev/null | base64 -d
    ) || { echo "  failed to fetch $filepath" >&2; continue; }

    ext="${filepath##*.}"

    if [[ "$ext" == "toml" || "$ext" == "cfg" ]]; then
      # uv pip compile requires the file be named pyproject.toml / setup.cfg
      # (not a random tmpfile name) — use a tmpdir to preserve the filename
      tmpdir=$(mktemp -d)
      filename=$(basename "$filepath")
      echo "$raw" > "$tmpdir/$filename"
      uv pip compile "$tmpdir/$filename" --quiet $NO_DEPS 2>/dev/null \
        | compile_to_csv "$repo" "$filepath" || true
      rm -rf "$tmpdir"
    else
      # requirements*.txt can be piped via stdin
      echo "$raw" \
        | uv pip compile - --quiet $NO_DEPS 2>/dev/null \
        | compile_to_csv "$repo" "$filepath" || true
    fi

  done <<< "$dep_files"
done
