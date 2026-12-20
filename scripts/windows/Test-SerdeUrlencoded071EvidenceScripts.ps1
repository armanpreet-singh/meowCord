[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$scriptNames=@(
    "Export-SerdeUrlencoded071ArchiveEvidence.ps1",
    "Export-SerdeUrlencoded071SourceEvidence.ps1",
    "Invoke-SerdeUrlencoded071Evidence.ps1",
    "Test-SerdeUrlencoded071ArchiveEvidence.ps1"
)
foreach ($name in $scriptNames) {
    $path=Join-Path $PSScriptRoot $name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.93 script missing: $name" }
    $tokens=$null
    $errors=$null
    [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors) | Out-Null
    if ($errors.Count -gt 0) { throw ("PowerShell syntax error in "+$name+": "+$errors[0].Message) }
}
if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -PathType Leaf)) {
    throw "PinnedGitSourceEvidence.psm1 is required."
}
& (Join-Path $PSScriptRoot "Test-SerdeUrlencoded071ArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "serde_urlencoded 0.7.1 archive fixtures failed." }
Write-Host "[PASS] P0.93 PowerShell parser checks and archive fixtures passed."
