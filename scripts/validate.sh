#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash scripts/check-paths.sh
if [[ ! -d .tools || -L .tools || -L .tools/installed ]]; then
  echo "Expected local .tools directories. Run bash bootstrap/setup.sh" >&2
  exit 1
fi
exec 9<.tools
flock -n -s 9 || {
  echo "Setup is replacing the tools. Retry after it finishes." >&2
  exit 1
}
bash bootstrap/manifest.sh .tools/installed/manifest.sha256 || {
  echo "Run bash bootstrap/setup.sh first" >&2
  exit 1
}

source bootstrap/env.sh
for tool in packer pwsh shellcheck shfmt actionlint gitleaks yamllint; do
  if [[ $(command -v "$tool") != "$PWD/.tools/installed/"* ]]; then
    echo "Missing pinned $tool. Run bash bootstrap/setup.sh" >&2
    exit 1
  fi
done
bash tests/validation/paths.sh

# Include new source files locally, excluding ignored caches and private inputs.
files=$(mktemp -d .tools/scan.XXXXXXXX)
trap 'rm -rf -- "$files"' EXIT
head -n 1 .tools/installed/manifest.sha256 >"$files/partial"
if bash bootstrap/manifest.sh "$files/partial"; then
  echo "Incomplete setup manifest accepted" >&2
  exit 1
fi
mkdir "$files/source"
git ls-files -co --exclude-standard -z >"$files/paths"
shell=() yaml=() powershell=() hcl=()
while IFS= read -r -d '' path; do
  if [[ -L $path ]]; then
    echo "Refusing to validate a symlink: $path" >&2
    exit 1
  fi
  [[ -e $path ]] || continue
  path="./$path"
  case ${path,,} in
  *.sh) shell+=("$path") ;;
  *.yaml | *.yml | ./.yamllint) yaml+=("$path") ;;
  *.ps1 | *.psm1 | *.psd1) powershell+=("$path") ;;
  *.pkr.hcl | *.pkrvars.hcl) hcl+=("$path") ;;
  *.json)
    jq -es 'length == 1' "$path" >/dev/null || {
      echo "Expected a single JSON document in $path" >&2
      exit 1
    }
    ;;
  esac
  cp -P --parents -- "$path" "$files/source/"
done <"$files/paths"
gitleaks dir --redact --no-banner "$files/source"
gitleaks git --redact --no-banner .
shfmt -d "${shell[@]}"
shellcheck -x "${shell[@]}"
yamllint --strict "${yaml[@]}"
actionlint
pwsh -NoProfile -NonInteractive -File tests/validation/Analyze.ps1 "${powershell[@]}"
for template in "${hcl[@]}"; do packer fmt -check -diff "$template"; done
# Packer auto-loads *.auto.pkrvars.* from the template directory, including
# ignored operator files. Use the same filtered snapshot as the secret scan.
(cd "$files/source" && pwsh -NoProfile -NonInteractive -File tests/validation/Test-Profile.ps1)
.tools/installed/venv/bin/python -I - <<'PY'
from pathlib import Path
import yaml

text = Path("cloud-init/defaults.yaml").read_text()
config = yaml.safe_load(text)
if not text.startswith("#cloud-config\n") or not isinstance(config, dict):
    raise SystemExit("Expected cloud-config header and mapping")
for key, expected in {"ssh_pwauth": False, "disable_root": True, "ssh_deletekeys": True}.items():
    if config.get(key) is not expected:
        raise SystemExit(f"Expected {key} to be {expected}")
PY
