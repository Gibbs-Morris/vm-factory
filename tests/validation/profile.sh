#!/usr/bin/env bash
set -euo pipefail
profile=images/ubuntu/24.04
example=config/examples/base.pkrvars.json
packer validate -syntax-only "$profile"
check_version=scripts/common/Assert-PackerVersion.ps1
packer_version=$(packer version)
pwsh -NoProfile -NonInteractive -File "$check_version" -VersionLine "$packer_version"
if result=$(pwsh -NoProfile -NonInteractive -File "$check_version" -VersionLine "Packer v0.0.0" 2>&1) ||
  [[ $result != *"Expected Packer v"* ]]; then
  echo "Packer version mismatch was not diagnosed: $result" >&2
  exit 1
fi

version=$(jq -er 'select(keys == ["image_version"]) | .image_version | strings' "$example") || {
  echo "Expected only a string image_version in $example" >&2
  exit 1
}
# The profile has no builder yet. Require the example to reach precisely that
# diagnostic after Packer validates its input. Remove this exception at M2.
if ! result=$(packer validate -var-file="$example" "$profile" 2>&1); then
  expected=$'Error: Missing build block\n\nA build block with one or more sources is required for executing a build.'
  if [[ $result != "$expected" ]]; then
    echo "$result" >&2
    exit 1
  fi
fi
name=$(echo local.image_name | packer console -var-file="$example" "$profile")
if [[ $name != "ubuntu-server-24.04-amd64-base-$version" ]]; then
  echo "Unexpected image name: $name" >&2
  exit 1
fi
for invalid in latest 01.2.3 1.2 1.2.3-rc1; do
  if result=$(packer validate -var "image_version=$invalid" "$profile" 2>&1) ||
    [[ $result != *"Use a numeric major.minor.patch"* ]]; then
    echo "Expected a version error for $invalid, got: $result" >&2
    exit 1
  fi
done
