#Requires -Version 7.2
# Read-only preflight. Run locally on the intended Windows host.
$ErrorActionPreference = 'Stop'
if (-not $IsWindows) {
    throw 'This check requires a Windows Hyper-V host.'
}
if (-not (Get-Command Get-VMHost -ErrorAction SilentlyContinue)) {
    throw 'Install Hyper-V and its PowerShell management tools.'
}
if ((Get-Service vmms).Status -ne 'Running') {
    throw 'The Hyper-V Virtual Machine Management service must be running.'
}
$null = Get-VMHost -ErrorAction Stop
$packer = Get-Command packer.exe -CommandType Application -ErrorAction Stop
& $packer.Source version
if ($LASTEXITCODE -ne 0) {
    throw 'Packer failed to report its version.'
}
Get-VMSwitch | Select-Object Name, SwitchType
