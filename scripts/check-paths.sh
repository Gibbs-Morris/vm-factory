#!/usr/bin/env bash
set -euo pipefail
# Use the repository policy even for force-added files. Do not consult a
# contributor's global excludes. Match Windows case variants on Linux too.
blocked=$(git -c core.ignoreCase=true ls-files --cached --ignored --exclude-from=.gitignore)
if [[ -n $blocked ]]; then
  printf 'Tracked files violate .gitignore policy:\n%s\n' "$blocked" >&2
  exit 1
fi
