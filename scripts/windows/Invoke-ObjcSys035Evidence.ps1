[CmdletBinding()]
param(
    [string]$LiveKitCargoLockPath,
    [string]$SlintCargoLockPath,
    [string]$OutputRoot
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if ([string]::IsNullOrWhiteSpace($LiveKitCargoLockPath)) { $LiveKitCargoLockPath = Join-Path $RepoRoot "poc\livekit-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($SlintCargoLockPath)) { $SlintCargoLockPath = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($OutputRoot)) { $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) "meowCord-objc-sys-0.3.5-evidence" }
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveRoot = Join-Path $OutputRoot "objc-sys-0.3.5-crate-archive-evidence"
$sourceRoot = Join-Path $OutputRoot "objc-sys-0.3.5-source-evidence"

function Assert-FileManifest([string]$Root, [string]$ManifestPath, [string]$Label) {
    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) { throw "$Label SHA-256 manifest is missing." }
    $records = @(Import-Csv -LiteralPath $ManifestPath)
    if ($records.Count -eq 0) { throw "$Label SHA-256 manifest is empty." }
    $prefix = [System.IO.Path]::GetFullPath($Root).TrimEnd([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)) + [IO.Path]::DirectorySeparatorChar
    foreach ($record in $records) {
        $file = [System.IO.Path]::GetFullPath((Join-Path $Root $record.RelativePath.Replace("/", [IO.Path]::DirectorySeparatorChar)))
        if (-not $file.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $file -PathType Leaf)) {
            throw "$Label manifest entry is missing or escapes its evidence root: $file"
        }
        if ((Get-Item -LiteralPath $file).Length -ne [int64]$record.SizeBytes -or
            (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant() -cne ([string]$record.Sha256).ToLowerInvariant()) {
            throw "$Label manifest size/SHA-256 mismatch: $file"
        }
    }
    return $records.Count
}
& (Join-Path $PSScriptRoot "Export-ObjcSysCrateArchiveEvidence.ps1") -LiveKitCargoLockPath $LiveKitCargoLockPath -SlintCargoLockPath $SlintCargoLockPath -OutputDirectory $archiveRoot
if ($LASTEXITCODE -ne 0) { throw "objc-sys archive exporter returned a non-zero exit code." }
& (Join-Path $PSScriptRoot "Test-ObjcSysCrateArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "objc-sys archive regression fixture failed." }

$archiveCsv = Join-Path $archiveRoot "objc-sys-0.3.5-crate-archives.csv"
$packageCsv = Join-Path $archiveRoot "objc-sys-0.3.5-package-files.csv"
$archiveManifest = Join-Path $archiveRoot "objc-sys-0.3.5-crate-evidence-sha256.csv"
foreach ($path in @($archiveCsv, $packageCsv, $archiveManifest)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required objc-sys archive output is missing: $path" }
}
$archives = @(Import-Csv -LiteralPath $archiveCsv)
$files = @(Import-Csv -LiteralPath $packageCsv)
if ($archives.Count -ne 1 -or $archives[0].Package -cne "objc-sys" -or $archives[0].Version -cne "0.3.5" -or
    $archives[0].CargoLockChecksumSha256 -cne "cdb91bdd390c7ce1a8607f35f3ca7151b65afc0ff5ff3b34fa350f7d7c7e4310" -or
    $archives[0].ArchiveSha256 -cne "cdb91bdd390c7ce1a8607f35f3ca7151b65afc0ff5ff3b34fa350f7d7c7e4310" -or
    $archives[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archives[0].CandidateLicenseNoticeFileCount -ne "0" -or
    $archives[0].LicenseExpression -cne "MIT" -or
    $archives[0].Links -cne "objc_0_3" -or
    $archives[0].Build -cne "build.rs" -or
    $archives[0].BuildScriptPresent -cne "True" -or
    $archives[0].NativeBuildSignalPresent -cne "True" -or
    $archives[0].VcsCommit -cne "4fc083f1c6d6784577e38b0ee8dbd344481e2fd2" -or
    $archives[0].VcsPathInRepository -cne "crates/objc-sys") {
    throw "Exact objc-sys 0.3.5 archive verification failed."
}
if (@($files | Where-Object ArchiveRelativePath -ceq "build.rs").Count -ne 1 -or
    @($files | Where-Object ArchiveRelativePath -ceq "extern/exception.m").Count -ne 1 -or
    @($files | Where-Object Role -eq "PACKAGE_LICENSE_NOTICE_TEXT").Count -ne 0) {
    throw "Published package member inventory does not preserve the expected build/source/zero-license-file facts."
}
[void](Assert-FileManifest -Root $archiveRoot -ManifestPath $archiveManifest -Label "objc-sys archive")

& (Join-Path $PSScriptRoot "Export-ObjcSysUpstreamSourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveRoot -OutputDirectory $sourceRoot
if ($LASTEXITCODE -ne 0) { throw "objc-sys pinned source exporter returned a non-zero exit code." }
& (Join-Path $PSScriptRoot "Test-ObjcSysUpstreamSourceEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "objc-sys pinned source regression guard failed." }

$crosswalkPath = Join-Path $sourceRoot "objc-sys-0.3.5-source-crosswalk.csv"
$sourceManifest = Join-Path $sourceRoot "objc-sys-0.3.5-source-evidence-sha256.csv"
$contextPath = Join-Path $sourceRoot "objc-sys-0.3.5-package-context.csv"
foreach ($path in @($crosswalkPath, $sourceManifest, $contextPath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required objc-sys source output is missing: $path" }
}
$crosswalk = @(Import-Csv -LiteralPath $crosswalkPath)
$crosswalkableFiles = @($files | Where-Object {
    $_.Role -notin @("CARGO_MANIFEST_NORMALIZED", "CARGO_VCS_METADATA", "PACKAGE_GENERATED_LOCKFILE_CONTEXT")
})
if ($crosswalk.Count -ne $crosswalkableFiles.Count -or
    @($crosswalk | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -ne 0) {
    throw "Not every published objc-sys source member was crosswalked to pinned Git."
}
if (@($crosswalk | Where-Object ArchivePath -ceq "build.rs").Count -ne 1 -or
    @($crosswalk | Where-Object ArchivePath -ceq "extern/exception.m").Count -ne 1) {
    throw "Pinned source crosswalk is missing build.rs or extern/exception.m."
}
$context = @(Import-Csv -LiteralPath $contextPath)
$licenseContextRows = @($context | Where-Object {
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
if ($licenseContextRows.Count -ne 1) {
    throw "Repository-root LICENSE.txt was not retained as out-of-package context."
}
[void](Assert-FileManifest -Root $sourceRoot -ManifestPath $sourceManifest -Label "objc-sys source")

$summary = @(
    "# P0.80 objc-sys 0.3.5 Evidence Summary",
    "",
    "- Published crate checksum matches the unique slint-tokio Cargo.lock row.",
    "- Archive-derived Cargo VCS identity matches madsmtm/objc2@4fc083f1c6d6784577e38b0ee8dbd344481e2fd2, path crates/objc-sys.",
    "- Published package members crosswalked to exact upstream files: $($crosswalk.Count); all archive SHA-256, byte sizes and Git blob SHA-1 identities match.",
    "- Archive contains no package-local license/notice candidate. Repository-root LICENSE.txt is captured separately and is not treated as package content.",
    "- MIT is declared directly in the package manifest. Cargo links=objc_0_3, build.rs link directives, optional cc feature and extern/exception.m are recorded as native/build provenance.",
    "- P0.17 remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN; 839 package-review rows remain OPEN."
)
Set-Content -LiteralPath (Join-Path $OutputRoot "objc-sys-0.3.5-evidence-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] Exact archive, lockfile and immutable source provenance verified."
Write-Host "[PASS] Every published member matches pinned Git by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] Root MIT license context is separate from zero package-local license/notice files."
Write-Host "[PASS] Native Objective-C link/build signals are captured without making a legal conclusion."
