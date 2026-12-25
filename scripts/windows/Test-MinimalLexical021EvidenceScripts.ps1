[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$names = @(
    "Export-MinimalLexical021ArchiveEvidence.ps1",
    "Export-MinimalLexical021SourceEvidence.ps1",
    "Invoke-MinimalLexical021Evidence.ps1",
    "Test-MinimalLexical021ArchiveEvidence.ps1",
    "Test-MinimalLexical021EvidenceScripts.ps1"
)
foreach ($scriptName in $names) {
    $path = Join-Path $PSScriptRoot $scriptName
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.99 script missing: $scriptName" }
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors) | Out-Null
    if ($errors.Count -gt 0) { throw ("PowerShell syntax error in " + $scriptName + ": " + $errors[0].Message) }
}
& (Join-Path $PSScriptRoot "Test-MinimalLexical021ArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "minimal-lexical archive regression fixtures failed." }
Write-Host "[PASS] P0.99 PowerShell parser and archive fixtures passed."
