[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\")).Path
$exporters = @(
    "Export-JniWorkspaceSourceEvidence.ps1",
    "Export-PbjsonWorkspaceSourceEvidence.ps1",
    "Export-WinapiFamilySourceEvidence.ps1",
    "Export-SlintHelperWorkspaceSourceEvidence.ps1",
    "Export-Profiling118UpstreamSourceEvidence.ps1",
    "Export-Objc2Metal022UpstreamSourceEvidence.ps1",
    "Export-Objc2UIKit022UpstreamSourceEvidence.ps1",
    "Export-Objc2FrameworkUpstreamSourceEvidence.ps1",
    "Export-Objc2Symbols022UpstreamSourceEvidence.ps1",
    "Export-Objc2Contacts022UpstreamSourceEvidence.ps1",
    "Export-Objc2CoreData022UpstreamSourceEvidence.ps1",
    "Export-Objc2CloudKit022UpstreamSourceEvidence.ps1",
    "Export-Objc2CoreImage022UpstreamSourceEvidence.ps1",
    "Export-Objc2QuartzCore022UpstreamSourceEvidence.ps1",
    "Export-Objc2CoreLocation022UpstreamSourceEvidence.ps1",
    "Export-Objc2LinkPresentation022UpstreamSourceEvidence.ps1",
    "Export-Objc2UserNotifications022UpstreamSourceEvidence.ps1",
    "Export-Objc2UniformTypeIdentifiers022UpstreamSourceEvidence.ps1"
)

foreach ($scriptName in $exporters) {
    $path = Join-Path $PSScriptRoot $scriptName
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Pinned inventory source exporter is missing: $scriptName"
    }

    $tokens = $null
    $parseErrors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$parseErrors) | Out-Null
    if ($parseErrors.Count -gt 0) {
        throw ("PowerShell syntax error in " + $scriptName + ": " + $parseErrors[0].Message)
    }

    $source = Get-Content -LiteralPath $path -Raw
    if ($source -match '(?i)\bInvoke-WebRequest\b') {
        throw "Pinned inventory source exporter must not fetch raw GitHub content over HTTP: $scriptName"
    }
    if ($source -notmatch 'PinnedGitSourceEvidence\.psm1' -or $source -notmatch '\bGet-PinnedGitSourceFile\b') {
        throw "Pinned inventory source exporter must use the shared immutable Git object reader: $scriptName"
    }
    if ($source -notmatch '\bClear-PinnedGitSourceStores\b') {
        throw "Pinned inventory source exporter must clean up its shared Git object store: $scriptName"
    }
}

Write-Host "[PASS] Parsed all 18 pinned inventory source exporters."
Write-Host "[PASS] No active pinned inventory source exporter uses Invoke-WebRequest."
Write-Host "[PASS] All pinned inventory source exporters use and clean up the shared retrying Git object reader."
