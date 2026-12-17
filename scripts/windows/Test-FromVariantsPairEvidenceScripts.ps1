[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$scriptNames = @(
    "Export-FromVariantsPairArchiveEvidence.ps1",
    "Test-FromVariantsPairArchiveEvidence.ps1",
    "Export-FromVariantsPairSourceEvidence.ps1",
    "Invoke-FromVariantsPairEvidence.ps1"
)
foreach ($scriptName in $scriptNames) {
    $path = Join-Path $PSScriptRoot $scriptName
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.84 script is missing: $scriptName" }
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors) | Out-Null
    if ($errors.Count -gt 0) { throw ("PowerShell syntax validation failed for " + $scriptName + ": " + $errors[0].Message) }
}
& (Join-Path $PSScriptRoot "Test-FromVariantsPairArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "from_variants archive fixture tests failed." }
Write-Host "[PASS] P0.84 PowerShell scripts passed parser syntax validation."
