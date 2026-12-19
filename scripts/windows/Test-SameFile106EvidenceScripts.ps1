[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$scriptNames = @(
    "Export-SameFile106ArchiveEvidence.ps1",
    "Test-SameFile106ArchiveEvidence.ps1",
    "Export-SameFile106SourceEvidence.ps1",
    "Invoke-SameFile106Evidence.ps1"
)
foreach ($name in $scriptNames) {
    $path = Join-Path $PSScriptRoot $name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Required P0.90 script missing: $name"
    }
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors) | Out-Null
    if ($errors.Count -gt 0) {
        throw ("PowerShell syntax error in " + $name + ": " + $errors[0].Message)
    }
}

& (Join-Path $PSScriptRoot "Test-SameFile106ArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "same-file 1.0.6 archive fixtures failed." }
Write-Host "[PASS] P0.90 PowerShell parser checks and archive fixtures passed."
