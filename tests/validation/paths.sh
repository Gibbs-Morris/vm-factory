#!/usr/bin/env bash
set -euo pipefail
# Exercise the real index policy with empty blobs in a disposable index.
sandbox=$(mktemp -d .tools/index.XXXXXXXX)
trap 'rm -rf -- "$sandbox"' EXIT
export GIT_INDEX_FILE="$PWD/$sandbox/index"
blob=$(git hash-object --stdin </dev/null)
git update-index --add --cacheinfo "100644,$blob,config/examples/base.pkrvars.json"
bash scripts/check-paths.sh
for path in user-data meta-data nested/.env.production secrets/local.yaml \
  config/local/host.json disks/Base.VHDX private.KEY local.pkrvars.hcl \
  seed/network-config images/ubuntu/24.04/local.auto.pkrvars.json .tools/installed/bin/packer; do
  git update-index --add --cacheinfo "100644,$blob,$path"
  if output=$(bash scripts/check-paths.sh 2>&1) || [[ $output != *"$path"* ]]; then
    echo "Expected policy to reject $path, got $output" >&2
    exit 1
  fi
  git update-index --force-remove "$path"
done
