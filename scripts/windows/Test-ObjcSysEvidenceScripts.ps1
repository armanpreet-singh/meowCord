[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$paths = @(
    "Export-ObjcSysCrateArchiveEvidence.ps1",
    "Test-ObjcSysCrateArchiveEvidence.ps1",
    "Export-ObjcSysUpstreamSourceEvidence.ps1",
    "Test-ObjcSysUpstreamSourceEvidence.ps1",
    "Invoke-ObjcSys035Evidence.ps1"
)
foreach ($name in $paths) {
    $path = Join-Path $PSScriptRoot $name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "P0.80 script is missing: $path" }
    $text = Get-Content -LiteralPath $path -Raw
    [void][scriptblock]::Create($text)
}
$helper = Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1"
if (-not (Test-Path -LiteralPath $helper -PathType Leaf)) { throw "Pinned Git source helper is missing." }
Import-Module $helper -Force
if (-not (Get-Command Get-PinnedGitSourceFile -ErrorAction SilentlyContinue)) { throw "Pinned Git source helper did not import." }

# Regression: package context contains generated metadata rows without source fields,
# followed by repository context rows that do carry SourcePath.
$heterogeneousContext = @(
    [pscustomobject]@{
        ArchivePath = "Cargo.toml"
        Role = "CARGO_MANIFEST_NORMALIZED"
        Status = "GENERATED_PACKAGE_METADATA"
    },
    [pscustomobject]@{
        SourcePath = "LICENSE.txt"
        Role = "UPSTREAM_REPOSITORY_MIT_LICENSE_CONTEXT"
        Status = "OUTSIDE_PUBLISHED_PACKAGE_ROOT"
    }
)
$licenseContextMatches = @($heterogeneousContext | Where-Object {
    $sourcePathProperty = $_.PSObject.Properties["SourcePath"]
    $roleProperty = $_.PSObject.Properties["Role"]
    $statusProperty = $_.PSObject.Properties["Status"]
    $null -ne $sourcePathProperty -and
    $null -ne $roleProperty -and
    $null -ne $statusProperty -and
    $sourcePathProperty.Value -ceq "LICENSE.txt" -and
    $roleProperty.Value -eq "UPSTREAM_REPOSITORY_MIT_LICENSE_CONTEXT" -and
    $statusProperty.Value -eq "OUTSIDE_PUBLISHED_PACKAGE_ROOT"
})
if ($licenseContextMatches.Count -ne 1) {
    throw "StrictMode context-row fixture failed to isolate exactly one repository-root LICENSE row."
}

# Regression: Export-Csv must retain SourcePath when the first generated metadata row
# precedes the later LICENSE context row.
$tempContextCsv = Join-Path ([System.IO.Path]::GetTempPath()) ("objc-sys-context-schema-" + [guid]::NewGuid().ToString("N") + ".csv")
try {
    $csvContextRows = @(
        [pscustomobject]@{
            ArchivePath = "Cargo.toml"
            Role = "CARGO_MANIFEST_NORMALIZED"
            Status = "GENERATED_PACKAGE_METADATA"
            SourcePath = ""
            GitBlobSha1 = ""
            SizeBytes = ""
            Sha256 = ""
        },
        [pscustomobject]@{
            ArchivePath = ""
            Role = "UPSTREAM_REPOSITORY_MIT_LICENSE_CONTEXT"
            Status = "OUTSIDE_PUBLISHED_PACKAGE_ROOT"
            SourcePath = "LICENSE.txt"
            GitBlobSha1 = "0123456789abcdef0123456789abcdef01234567"
            SizeBytes = "64"
            Sha256 = ("a" * 64)
        }
    )
    $csvContextRows | Export-Csv -LiteralPath $tempContextCsv -NoTypeInformation -Encoding UTF8
    $roundTripContext = @(Import-Csv -LiteralPath $tempContextCsv)
    if ($roundTripContext.Count -ne 2 -or
        $null -eq $roundTripContext[0].PSObject.Properties["SourcePath"] -or
        $roundTripContext[0].SourcePath -cne "" -or
        $roundTripContext[1].SourcePath -cne "LICENSE.txt") {
        throw "Package-context CSV schema failed to preserve the optional SourcePath column."
    }
}
finally {
    if (Test-Path -LiteralPath $tempContextCsv -PathType Leaf) {
        Remove-Item -LiteralPath $tempContextCsv -Force
    }
}
Write-Host "[PASS] All P0.80 objc-sys PowerShell scripts parse successfully."
Write-Host "[PASS] Pinned Git source helper imports and exposes Get-PinnedGitSourceFile."
