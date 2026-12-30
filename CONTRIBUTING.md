# Contributing

Use the [Linux setup](README.md#validate-on-linux) on a trusted revision.
Keep changes focused and add a regression check for each new invariant.
Document operator-visible behavior and include the validation result and
any outstanding Windows checks in the pull request.

## Formatting and checks

```bash
source bootstrap/env.sh
shfmt -w bootstrap scripts tests/validation
packer fmt -recursive images
bash scripts/validate.sh
git diff --check
```

Prefer PowerShell 7 for automation shared by Linux and Windows. Use
`Join-Path` with `$PSScriptRoot` and check `$LASTEXITCODE` after native
commands. Keep guest provisioning in shell and Hyper-V calls in Windows
scripts.

For PowerShell use the bundled module in a project shell. Preview formatted
text before replacing the original.

```powershell
Import-Module ./.tools/installed/analyzer/PSScriptAnalyzer.psd1
Invoke-Formatter -ScriptDefinition (Get-Content -Raw ./scripts/windows/Test-BuildHost.ps1)
```

CI uses the same setup and validation scripts on Ubuntu 24.04. Local history
scans cover available commits, so use a full clone for comparable coverage.
Do not test pull requests on the Hyper-V workstation.

## Dependency updates

Compare each GitHub release asset with its published SHA-256 digest and
Packer with the release SHA256SUMS before updating bootstrap/tools.lock.
Check the CPython 3.12 Linux AMD64 wheel hashes on PyPI and pin all transitive
requirements. Update the Packer constraint and operator instructions together.
Review the checkout action diff and signed release commit before changing
the full SHA. Test both a clean setup and a repeat run.

Useful upstream guidance includes [checkout permissions](https://github.com/actions/checkout#recommended-permissions),
[actionlint](https://github.com/rhysd/actionlint), [Gitleaks](https://github.com/gitleaks/gitleaks)
and [PSScriptAnalyzer](https://github.com/PowerShell/PSScriptAnalyzer).
