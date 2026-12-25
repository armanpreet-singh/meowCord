[CmdletBinding()]
param(
    [string]$CargoLockPath,
    [string]$RegistryCacheRoot,
    [string]$OutputRoot
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-foreign-types-internals-0.2.4-0.3.1-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveOutput = Join-Path $OutputRoot "crate-archive-evidence"
$sourceOutput = Join-Path $OutputRoot "upstream-source-evidence"
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null

& (Join-Path $PSScriptRoot "Export-ForeignTypesInternalsArchiveEvidence.ps1") -CargoLockPath $CargoLockPath -RegistryCacheRoot $RegistryCacheRoot -OutputDirectory $archiveOutput
if ($LASTEXITCODE -ne 0) { throw "P0.104 archive evidence exporter failed." }
& (Join-Path $PSScriptRoot "Export-ForeignTypesInternalsSourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveOutput -OutputDirectory $sourceOutput
if ($LASTEXITCODE -ne 0) { throw "P0.104 pinned source evidence exporter failed." }

$archiveRows = @(Import-Csv -LiteralPath (Join-Path $archiveOutput "foreign-types-internal-crate-archives.csv"))
$crosswalk = @(Import-Csv -LiteralPath (Join-Path $sourceOutput "foreign-types-internal-source-crosswalk.csv"))
$identities = @(Import-Csv -LiteralPath (Join-Path $sourceOutput "foreign-types-internal-source-identities.csv"))
$matched = @($crosswalk | Where-Object Result -ceq "True")
$generated = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA")
if ($archiveRows.Count -ne 2 -or $identities.Count -ne 2 -or
    @($archiveRows | Where-Object ArchiveChecksumMatchesCargoLock -cne "True").Count -ne 0 -or
    @($archiveRows | Where-Object LicenseExpressionOriginal -cne "MIT/Apache-2.0").Count -ne 0 -or
    @($archiveRows | Where-Object LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH").Count -ne 0 -or
    @($archiveRows | Where-Object LicenseNoticeCandidateCount -ne "2").Count -ne 0 -or
    $matched.Count -eq 0 -or $matched.Count -ne ($crosswalk.Count - $generated.Count) -or
    @($identities | Where-Object PublishedFilesCrosswalked -le 0).Count -ne 0) {
    throw "Final P0.104 paired archive/source/license assertions failed."
}
foreach ($packageName in @("foreign-types-macros","foreign-types-shared")) {
    foreach ($candidate in @("LICENSE-APACHE","LICENSE-MIT")) {
        if (@($crosswalk | Where-Object {
            $_.Package -ceq $packageName -and $_.ArchivePath -ceq $candidate -and
            $_.Result -ceq "True" -and $_.UpstreamEntryMode -ceq "120000" -and
            -not [string]::IsNullOrWhiteSpace($_.SymlinkGitBlobSha1) -and
            -not [string]::IsNullOrWhiteSpace($_.ActualGitBlobSha1)
        }).Count -ne 1) {
            throw "Expected exactly one verified symlink/source row for $packageName/$candidate."
        }
    }
}
$summary = @(
    "# P0.104 foreign-types internal crates 0.2.4 and 0.3.1 Evidence Summary", "",
    "- Exact crates.io archives captured: foreign-types-macros 0.2.4 and foreign-types-shared 0.3.1.",
    "- Both archive SHA-256 values match their independent Slint/Tokio Cargo.lock checksums.",
    "- Both published Cargo manifests retain the raw MIT/Apache-2.0 license expression; interpretation remains UNRESOLVED_LEGACY_SLASH.",
    "- Both packages retain LICENSE-APACHE and LICENSE-MIT as separate candidates.",
    "- Each package source identity is derived from its own published Cargo VCS commit; when path_in_vcs is omitted the configured workspace member path is preserved and fully crosswalked.",
    "- Every original published package file is matched by size, SHA-256 and Git blob SHA-1; generated Cargo metadata rows are classified separately.",
    "- Both package-local license symlinks preserve their link blobs and resolved root-license file hashes.",
    "- Upstream repository: sfackler/foreign-types.",
    "- The two P1 license review rows remain OPEN; no SPDX operator, license choice or redistribution approval is inferred."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "foreign-types-internal-crates-evidence-summary.md") -Value $summary -Encoding UTF8
$manifestPath = Join-Path $OutputRoot "p0-104-evidence-manifest.csv"
$manifest = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputRoot -File -Recurse -Force | Where-Object { $_.FullName -cne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputRoot.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $manifest.Add([pscustomobject]@{
        RelativePath = $relative
        SizeBytes = [int64]$file.Length
        Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    })
}
$manifest | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] P0.104 paired archive, source crosswalk, candidate and symlink evidence is internally consistent."
