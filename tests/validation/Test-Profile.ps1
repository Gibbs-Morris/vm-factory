#Requires -Version 7.2
$ErrorActionPreference = 'Stop'
# Negative tests inspect the native exit status and diagnostic explicitly.
$PSNativeCommandUseErrorActionPreference = $false
$root = Join-Path $PSScriptRoot '../..'
$packer = (Get-Command packer -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$checkVersion = Join-Path $root 'scripts/common/Assert-PackerVersion.ps1'
$release = & $packer version
if ($LASTEXITCODE -ne 0) {
    throw 'Packer failed to report its version.'
}
& $checkVersion -VersionLine $release
try {
    & $checkVersion -VersionLine 'Packer v0.0.0'
    throw 'Unexpected success for a mismatched Packer version.'
}
catch {
    if ($_.Exception.Message -notlike 'Expected Packer v*') {
        throw
    }
}

# Select the foundation template explicitly so a local run cannot load
# operator *.auto.pkrvars.* files from the surrounding directory.
$template = Join-Path $root 'images/ubuntu/24.04/profile.pkr.hcl'
$example = Join-Path $root 'config/examples/base.pkrvars.json'
$inputs = Get-Content -Raw -LiteralPath $example | ConvertFrom-Json -AsHashtable -NoEnumerate
if ($inputs -isnot [System.Collections.IDictionary] -or $inputs.Count -ne 1 -or $inputs['image_version'] -isnot [string]) {
    throw "Expected only a string image_version in $example"
}

& $packer validate -syntax-only $template
if ($LASTEXITCODE -ne 0) {
    throw 'Invalid Packer template syntax.'
}

# Remove the single missing-builder exception when the first builder lands.
$result = & $packer validate -machine-readable "-var-file=$example" $template 2>&1
if ($LASTEXITCODE -ne 0) {
    $expected = 'Error: Missing build block\n\nA build block with one or more sources is required for executing a build.\n\n'
    if (@($result).Count -ne 1 -or ($result -replace '^\d+,,ui,error,', '') -cne $expected) {
        throw "Example validation failed: $result"
    }
}
$name = 'local.image_name' | & $packer console "-var-file=$example" $template
if ($LASTEXITCODE -ne 0 -or $name -cne "ubuntu-server-24.04-amd64-base-$($inputs.image_version)") {
    throw "Unexpected image name: $name"
}
foreach ($invalid in 'latest', '01.2.3', '1.2', '1.2.3-rc1') {
    $result = & $packer validate -machine-readable -var "image_version=$invalid" $template 2>&1
    if ($LASTEXITCODE -eq 0 -or "$result" -notlike '*Use a numeric major.minor.patch*') {
        throw "Expected a version error for $invalid, got: $result"
    }
}
