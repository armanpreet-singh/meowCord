[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$names = @(
    "Export-Cesu8ArchiveEvidence.ps1",
    "Test-Cesu8ArchiveEvidence.ps1",
    "Export-Cesu8SourceEvidence.ps1",
    "Invoke-Cesu8Evidence.ps1",
    "Test-Cesu8EvidenceScripts.ps1"
)
foreach ($scriptName in $names) {
    $path = Join-Path $PSScriptRoot $scriptName
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.86 script missing: $scriptName" }
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors) | Out-Null
    if ($errors.Count -gt 0) { throw ("PowerShell syntax error in "+$scriptName+": "+$errors[0].Message) }
}
& (Join-Path $PSScriptRoot "Test-Cesu8ArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "cesu8 archive regression fixtures failed." }
Write-Host "[PASS] P0.86 PowerShell parser and archive fixtures passed."
