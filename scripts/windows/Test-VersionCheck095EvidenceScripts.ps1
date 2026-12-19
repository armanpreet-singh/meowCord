[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$scriptNames = @(
    "Export-VersionCheck095ArchiveEvidence.ps1",
    "Test-VersionCheck095ArchiveEvidence.ps1",
    "Export-VersionCheck095SourceEvidence.ps1",
    "Invoke-VersionCheck095Evidence.ps1"
)
foreach ($name in $scriptNames) {
    $path = Join-Path $PSScriptRoot $name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Required P0.92 script missing: $name"
    }
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors) | Out-Null
    if ($errors.Count -gt 0) {
        throw ("PowerShell syntax error in " + $name + ": " + $errors[0].Message)
    }
}

& (Join-Path $PSScriptRoot "Test-VersionCheck095ArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "version_check 0.9.5 archive fixtures failed." }
Write-Host "[PASS] P0.92 PowerShell parser checks and archive fixtures passed."
