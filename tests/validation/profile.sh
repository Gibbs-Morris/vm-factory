#!/usr/bin/env bash
set -euo pipefail
profile=images/ubuntu/24.04
example=config/examples/base.pkrvars.json
packer validate -syntax-only "$profile"
version=$(jq -er 'select(keys == ["image_version"]) | .image_version |
  strings | select(test("^(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)$"))' "$example") || {
  echo "Expected only a numeric major.minor.patch image_version in $example" >&2
  exit 1
}
name=$(echo local.image_name | packer console -var-file="$example" "$profile")
if [[ $name != "ubuntu-server-24.04-amd64-base-$version" ]]; then
  echo "Unexpected image name: $name" >&2
  exit 1
fi
# Console evaluates locals without applying variable validation.
if result=$(packer validate -var image_version=latest "$profile" 2>&1) ||
  [[ $result != *"Use a numeric major.minor.patch"* ]]; then
  echo "Expected a version error for latest, got: $result" >&2
  exit 1
fi
