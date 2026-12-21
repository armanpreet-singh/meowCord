[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$names=@("Export-WinapiFamilyArchiveEvidence.ps1","Export-WinapiFamilySourceEvidence.ps1","Invoke-WinapiFamilyEvidence.ps1","Test-WinapiFamilyArchiveEvidence.ps1")
foreach ($name in $names) {
 $path=Join-Path $PSScriptRoot $name
 if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {throw "Required P0.95 script missing: $name"}
 $tokens=$null;$errors=$null
 [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors) | Out-Null
 if ($errors.Count -gt 0) {throw ("PowerShell syntax error in "+$name+": "+$errors[0].Message)}
}
if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -PathType Leaf)) {throw "PinnedGitSourceEvidence.psm1 is required."}
& (Join-Path $PSScriptRoot "Test-WinapiFamilyArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) {throw "winapi family archive fixtures failed."}
Write-Host "[PASS] P0.95 PowerShell parser checks and archive fixtures passed."
