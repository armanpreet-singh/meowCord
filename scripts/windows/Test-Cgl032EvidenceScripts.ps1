[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$scriptNames = @(
    "Export-Cgl032ArchiveEvidence.ps1",
    "Export-Cgl032SourceEvidence.ps1",
    "Invoke-Cgl032Evidence.ps1",
    "Test-Cgl032ArchiveEvidence.ps1",
    "Test-Cgl032SourceEvidence.ps1",
    "Test-Cgl032EvidenceScripts.ps1"
)
foreach ($scriptName in $scriptNames) {
    $path = Join-Path $PSScriptRoot $scriptName
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.101 script missing: $scriptName" }
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors) | Out-Null
    if ($errors.Count -gt 0) { throw ("PowerShell syntax error in " + $scriptName + ": " + $errors[0].Message) }
}
& (Join-Path $PSScriptRoot "Test-Cgl032ArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "cgl archive regression fixtures failed." }
& (Join-Path $PSScriptRoot "Test-Cgl032SourceEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "cgl pinned-source regression fixtures failed." }
Write-Host "[PASS] P0.101 PowerShell parser, archive fixtures and pinned-source fixtures passed."
