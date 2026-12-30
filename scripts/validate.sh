#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source bootstrap/env.sh
[[ -x .tools/venv/bin/yamllint ]] || {
  echo "Run bash bootstrap/setup.sh first" >&2
  exit 1
}

# Include new source files locally, excluding ignored caches and private inputs.
files=$(mktemp -d .tools/scan.XXXXXXXX)
trap 'rm -rf -- "$files"' EXIT
git ls-files -co --exclude-standard -z >"$files/paths"
shell=() yaml=() powershell=() hcl=()
while IFS= read -r -d '' path; do
  [[ -e $path ]] || continue
  case ${path,,} in
  *.vhd* | *.avhd* | *.iso | *.img | *.qcow* | *.vmdk | *.vdi | *.raw | *.ova | *.box | *.pem | *.key | *.pfx | *.ppk | *.vmcx | *.vmrs | *.vmgs | .env | *.env | .env.* | */user-data | */meta-data | .tools/*)
    echo "Forbidden artifact or key: $path" >&2
    exit 1
    ;;
  *.sh) shell+=("$path") ;;
  *.yaml | *.yml | .yamllint) yaml+=("$path") ;;
  *.ps1 | *.psm1 | *.psd1) powershell+=("$path") ;;
  *.pkr.hcl | *.pkrvars.hcl) hcl+=("$path") ;;
  *.json) jq empty "$path" ;;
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
.tools/venv/bin/python - <<'PY'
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
