[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$names = @(
    "Export-RustcHash110ArchiveEvidence.ps1",
    "Export-RustcHash110SourceEvidence.ps1",
    "Invoke-RustcHash110Evidence.ps1",
    "Test-RustcHash110ArchiveEvidence.ps1",
    "Test-RustcHash110EvidenceScripts.ps1"
)
foreach ($scriptName in $names) {
    $path = Join-Path $PSScriptRoot $scriptName
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.107 script missing: $scriptName" }
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors) | Out-Null
    if ($errors.Count -gt 0) { throw ("PowerShell syntax error in " + $scriptName + ": " + $errors[0].Message) }
}
& (Join-Path $PSScriptRoot "Test-RustcHash110ArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "rustc-hash archive regression fixtures failed." }
Write-Host "[PASS] P0.107 PowerShell parser and rustc-hash archive fixtures passed."
