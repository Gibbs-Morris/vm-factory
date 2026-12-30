#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(uname -sm) == "Linux x86_64" ]] || {
  echo "Requires Linux x86_64" >&2
  exit 1
}
for tool in git curl jq python3.12 unzip tar sha256sum flock cmp; do
  command -v "$tool" >/dev/null || {
    echo "Missing prerequisite: $tool" >&2
    exit 1
  }
done

bash scripts/check-paths.sh
if [[ -L .tools || -L .tools/cache ]]; then
  echo "Refusing a symlinked tools or cache directory" >&2
  exit 1
fi
# Resolve the base interpreter before replacing a previously activated venv.
python=$(python3.12 -I -c 'import sys; print(sys.base_prefix + "/bin/python3.12")')
mkdir -p .tools/cache
exec 9<.tools
flock -n -x 9 || {
  echo "Setup or validation is using .tools. Retry when it finishes." >&2
  exit 1
}
# Restore the prior toolchain if a download, verification or smoke test fails.
backup=$(mktemp -d .tools/backup.XXXXXXXX)
finish_install() {
  if [[ -d $backup/installed && ! -f .tools/installed/manifest.sha256 ]]; then
    rm -rf -- .tools/installed
    mv "$backup/installed" .tools/installed
  fi
  rm -rf -- "$backup"
}
if [[ -d .tools/installed ]]; then
  mv .tools/installed "$backup/"
fi
trap finish_install EXIT
mkdir -p .tools/installed/{bin,powershell,analyzer}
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
  packer_*) unzip -oq "$archive" packer -d .tools/installed/bin ;;
  powershell-*)
    tar -xzf "$archive" -C .tools/installed/powershell
    chmod +x .tools/installed/powershell/pwsh
    ln -sfn ../powershell/pwsh .tools/installed/bin/pwsh
    ;;
  PSScriptAnalyzer.*) unzip -oq "$archive" -d .tools/installed/analyzer ;;
  shfmt_*) install -m 755 "$archive" .tools/installed/bin/shfmt ;;
  shellcheck-*) tar -xzf "$archive" -C .tools/installed/bin --strip-components=1 --wildcards '*/shellcheck' ;;
  actionlint_* | gitleaks_*) tar -xzf "$archive" -C .tools/installed/bin "$(basename "$archive" | cut -d_ -f1)" ;;
  *)
    echo "Unknown package $archive" >&2; exit 1
    ;;
  esac
done <bootstrap/tools.lock

"$python" -I -m venv .tools/installed/venv
.tools/installed/venv/bin/python -I -m pip install --disable-pip-version-check --no-cache-dir \
  --only-binary=:all: --require-hashes -r bootstrap/requirements.txt

for binary in packer pwsh shellcheck shfmt actionlint gitleaks; do
  [[ -x .tools/installed/bin/$binary ]] || {
    echo "Missing pinned executable: $binary" >&2
    exit 1
  }
done
.tools/installed/venv/bin/python -I -m pip --no-cache-dir check
source bootstrap/env.sh
packer --version
# PowerShell expands these variables.
# shellcheck disable=SC2016
pwsh -NoProfile -NonInteractive -Command '
  $ErrorActionPreference = "Stop"
  $PSVersionTable.PSVersion.ToString()
  Import-Module ./.tools/installed/analyzer/PSScriptAnalyzer.psd1
  (Get-Module PSScriptAnalyzer).Version.ToString()
'
shellcheck --version
shfmt --version
.tools/installed/venv/bin/yamllint --version
actionlint --version
gitleaks version
# Publish the completion marker only after every checksum has been written.
bash bootstrap/manifest.sh >"$backup/manifest.sha256"
mv "$backup/manifest.sha256" .tools/installed/manifest.sha256
