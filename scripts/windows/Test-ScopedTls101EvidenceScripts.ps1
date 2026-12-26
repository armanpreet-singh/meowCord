[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$names = @(
    "Export-ScopedTls101ArchiveEvidence.ps1",
    "Export-ScopedTls101SourceEvidence.ps1",
    "Invoke-ScopedTls101Evidence.ps1",
    "Test-ScopedTls101ArchiveEvidence.ps1",
    "Test-ScopedTls101EvidenceScripts.ps1"
)
foreach ($scriptName in $names) {
    $path = Join-Path $PSScriptRoot $scriptName
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.106 script missing: $scriptName" }
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors) | Out-Null
    if ($errors.Count -gt 0) { throw ("PowerShell syntax error in " + $scriptName + ": " + $errors[0].Message) }
}
& (Join-Path $PSScriptRoot "Test-ScopedTls101ArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "scoped-tls archive regression fixtures failed." }
Write-Host "[PASS] P0.106 PowerShell parser and scoped-tls archive fixtures passed."
