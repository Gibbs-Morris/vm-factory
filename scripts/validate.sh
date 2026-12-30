#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash scripts/check-paths.sh
sha256sum --check --status .tools/installed/manifest.sha256 || {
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
  cp -P --parents -- "$path" "$files/"
done <"$files/paths"
gitleaks dir --redact --no-banner "$files"
gitleaks git --redact --no-banner .
shfmt -d "${shell[@]}"
shellcheck -x "${shell[@]}"
yamllint --strict "${yaml[@]}"
actionlint
pwsh -NoProfile -NonInteractive -File tests/validation/Analyze.ps1 "${powershell[@]}"
for template in "${hcl[@]}"; do packer fmt -check -diff "$template"; done
bash tests/validation/profile.sh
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
