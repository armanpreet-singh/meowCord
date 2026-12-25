[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$scriptNames = @(
    "Export-DowncastRs121ArchiveEvidence.ps1",
    "Export-DowncastRs121SourceEvidence.ps1",
    "Invoke-DowncastRs121Evidence.ps1",
    "Test-DowncastRs121ArchiveEvidence.ps1",
    "Test-DowncastRs121SourceEvidence.ps1",
    "Test-DowncastRs121EvidenceScripts.ps1"
)
foreach ($scriptName in $scriptNames) {
    $path = Join-Path $PSScriptRoot $scriptName
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.102 script missing: $scriptName" }
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors) | Out-Null
    if ($errors.Count -gt 0) {
        $details = @($errors | ForEach-Object {
            $lineNumber = $_.Extent.StartLineNumber
            $columnNumber = $_.Extent.StartColumnNumber
            $token = $_.Extent.Text
            "{0}:{1}: {2} near '{3}'" -f $lineNumber,$columnNumber,$_.Message,$token
        }) -join "; "
        throw ("PowerShell syntax error in " + $scriptName + ": " + $details)
    }
}
& (Join-Path $PSScriptRoot "Test-DowncastRs121ArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "downcast-rs archive regression fixtures failed." }
& (Join-Path $PSScriptRoot "Test-DowncastRs121SourceEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "downcast-rs pinned-source regression fixtures failed." }
Write-Host "[PASS] P0.102 PowerShell parser, archive fixtures and pinned-source fixtures passed."
