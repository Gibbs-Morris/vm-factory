#Requires -Version 7.2
param(
    [Parameter(Mandatory)]
    [string]$VersionLine
)

$ErrorActionPreference = 'Stop'
$lock = Join-Path $PSScriptRoot '../../bootstrap/tools.lock'
$pin = @(Select-String -LiteralPath $lock -Pattern '/packer_([0-9]+\.[0-9]+\.[0-9]+)_linux_amd64\.zip$')
if ($pin.Count -ne 1) {
    throw 'Expected one Packer release in bootstrap/tools.lock.'
}
$expected = $pin[0].Matches[0].Groups[1].Value
if ($VersionLine -cne "Packer v$expected") {
    throw "Expected Packer v$expected, received $VersionLine"
}
