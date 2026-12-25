[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$names = @(
    "Export-Cexpr060ArchiveEvidence.ps1",
    "Export-Cexpr060SourceEvidence.ps1",
    "Invoke-Cexpr060Evidence.ps1",
    "Test-Cexpr060ArchiveEvidence.ps1",
    "Test-Cexpr060EvidenceScripts.ps1"
)
foreach ($scriptName in $names) {
    $path = Join-Path $PSScriptRoot $scriptName
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.100 script missing: $scriptName" }
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors) | Out-Null
    if ($errors.Count -gt 0) { throw ("PowerShell syntax error in " + $scriptName + ": " + $errors[0].Message) }
}
& (Join-Path $PSScriptRoot "Test-Cexpr060ArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "cexpr archive regression fixtures failed." }
Write-Host "[PASS] P0.100 PowerShell parser and archive fixtures passed."
