#!/usr/bin/env bash
set -euo pipefail
# Always compute the full list. A partial checksum file can pass sha256sum -c.
inputs=(bootstrap/{setup.sh,env.sh,manifest.sh,tools.lock,requirements.txt})
if [[ $# -eq 0 ]]; then
  sha256sum "${inputs[@]}"
else
  sha256sum "${inputs[@]}" | cmp -s - "$1"
fi
