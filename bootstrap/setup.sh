#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(uname -sm) == "Linux x86_64" ]] || {
  echo "Requires Linux x86_64" >&2
  exit 1
}
for tool in git curl jq python3.12 unzip tar sha256sum; do
  command -v "$tool" >/dev/null || {
    echo "Missing prerequisite: $tool" >&2
    exit 1
  }
done

mkdir -p .tools/{bin,cache,powershell,analyzer}
while read -r digest url; do
  archive=".tools/cache/${url##*/}"
  if [[ ! -f $archive ]]; then
    curl --proto '=https' -fsSL --retry 3 -o "$archive.part" "$url"
    echo "$digest  $archive.part" | sha256sum -c -
    mv "$archive.part" "$archive"
  fi
  echo "$digest  $archive" | sha256sum -c - || {
    echo "Remove the corrupt $archive and retry" >&2
    exit 1
  }
  case ${archive##*/} in
  packer_*) unzip -oq "$archive" packer -d .tools/bin ;;
  powershell-*)
    tar -xzf "$archive" -C .tools/powershell
    chmod +x .tools/powershell/pwsh
    ln -sfn ../powershell/pwsh .tools/bin/pwsh
    ;;
  PSScriptAnalyzer.*) unzip -oq "$archive" -d .tools/analyzer ;;
  shfmt_*) install -m 755 "$archive" .tools/bin/shfmt ;;
  shellcheck-*) tar -xzf "$archive" -C .tools/bin --strip-components=1 --wildcards '*/shellcheck' ;;
  actionlint_* | gitleaks_*) tar -xzf "$archive" -C .tools/bin "$(basename "$archive" | cut -d_ -f1)" ;;
  *)
    echo "Unknown package $archive" >&2; exit 1
    ;;
  esac
done <bootstrap/tools.lock

python3.12 -m venv .tools/venv
.tools/venv/bin/python -m pip install --disable-pip-version-check --no-cache-dir \
  --only-binary=:all: --require-hashes -r bootstrap/requirements.txt

source bootstrap/env.sh
packer --version
# PowerShell expands these variables.
# shellcheck disable=SC2016
pwsh -NoProfile -NonInteractive -Command '
  $ErrorActionPreference = "Stop"
  $PSVersionTable.PSVersion.ToString()
  Import-Module ./.tools/analyzer/PSScriptAnalyzer.psd1
  (Get-Module PSScriptAnalyzer).Version.ToString()
'
shellcheck --version
shfmt --version
yamllint --version
actionlint --version
gitleaks version
