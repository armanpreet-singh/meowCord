[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$scriptNames = @(
    "Export-ForeignTypesInternalsArchiveEvidence.ps1",
    "Export-ForeignTypesInternalsSourceEvidence.ps1",
    "Invoke-ForeignTypesInternalsEvidence.ps1",
    "Test-ForeignTypesInternalsEvidence.ps1",
    "Test-ForeignTypesInternalsEvidenceScripts.ps1"
)
foreach ($scriptName in $scriptNames) {
    $path = Join-Path $PSScriptRoot $scriptName
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.104 script missing: $scriptName" }
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors) | Out-Null
    if ($errors.Count -gt 0) {
        $details = @($errors | ForEach-Object {
            "{0}:{1}: {2} near '{3}'" -f $_.Extent.StartLineNumber,$_.Extent.StartColumnNumber,$_.Message,$_.Extent.Text
        }) -join "; "
        throw ("PowerShell syntax error in " + $scriptName + ": " + $details)
    }
}
& (Join-Path $PSScriptRoot "Test-ForeignTypesInternalsEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "P0.104 archive/source regression fixtures failed." }
Write-Host "[PASS] P0.104 PowerShell parser and paired archive/source/symlink fixtures passed."
