$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot/../../.tools/installed/analyzer/PSScriptAnalyzer.psd1"
foreach ($file in $args) {
    $issues = Invoke-ScriptAnalyzer -Path $file -Severity Error, Warning
    if ($issues) {
        $issues | Format-Table -Wrap | Out-Host
        throw "PowerShell diagnostics in $file"
    }
    $source = Get-Content -Raw -LiteralPath $file
    if ((Invoke-Formatter -ScriptDefinition $source) -cne $source) {
        throw "Run Invoke-Formatter on $file"
    }
}
