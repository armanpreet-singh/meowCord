[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$ArchiveEvidenceDirectory,
    [Parameter(Mandatory = $true)][string]$SourceEvidenceDirectory
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$SourceEvidenceDirectory = [System.IO.Path]::GetFullPath($SourceEvidenceDirectory)

$expectedCommit = "30669978c3f39a73e8a7ac74eead8d414eb1891d"
$expectedSkiaCommit = "6a8fe80eadfac737c12e64229a1b9530bc78f3d1"
$expectedAsset = "skia-binaries-30669978c3f39a73e8a7-x86_64-pc-windows-msvc-d3d-ganesh-gl-jpegd-jpege-pdf.tar.gz"
$expectedDigest = "sha256:5428b8b4b9eadf5fa583d1d583d07e137e239500248531d5366857ee065576d5"

foreach ($name in @("skia-bindings", "skia-safe")) {
    $archiveCsv = Join-Path (Join-Path $ArchiveEvidenceDirectory $name) "crate-archive.csv"
    $packageCsv = Join-Path (Join-Path $ArchiveEvidenceDirectory $name) "package-files.csv"
    if (-not (Test-Path -LiteralPath $archiveCsv -PathType Leaf) -or -not (Test-Path -LiteralPath $packageCsv -PathType Leaf)) {
        throw "Skia archive evidence is missing for $name."
    }
    $archive = @(Import-Csv -LiteralPath $archiveCsv)
    $packageFiles = @(Import-Csv -LiteralPath $packageCsv)
    $expectedDirty = if ($name -eq "skia-bindings") { "True" } else { "UNRECORDED" }
    if ($archive.Count -ne 1 -or $archive[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
        $archive[0].VcsCommit -cne $expectedCommit -or $archive[0].LicenseExpression -cne "MIT" -or
        $archive[0].VcsDirty -cne $expectedDirty -or
        $archive[0].CandidateLicenseNoticeFileCount -ne "0" -or $packageFiles.Count -eq 0) {
        throw "Skia archive record assertions failed for $name."
    }
    if ($name -eq "skia-bindings") {
        $generated = @($packageFiles | Where-Object { $_.ArchiveRelativePath -ceq "bindings_docs.rs" -and $_.Role -ceq "GENERATED_PUBLISHED_BINDINGS_DOCS" })
        if ($generated.Count -ne 1 -or $generated[0].SizeBytes -ne "1890413" -or
            $generated[0].Sha256 -cne "13a3c68dfba1897b596cc592e52c1cf53393557a23aeb33ef7466cdd0799ee05") {
            throw "Generated Skia docs bindings archive member identity is missing or changed."
        }
    }
}
$archivePackageFiles = @()
foreach ($name in @("skia-bindings", "skia-safe")) {
    $archivePackageFiles += @(Import-Csv -LiteralPath (Join-Path (Join-Path $ArchiveEvidenceDirectory $name) "package-files.csv"))
}
$crosswalkExcludedRoles = @("CARGO_MANIFEST_NORMALIZED", "CARGO_VCS_METADATA", "PACKAGE_GENERATED_LOCKFILE_CONTEXT", "GENERATED_PUBLISHED_BINDINGS_DOCS")
$expectedCrosswalkCount = @($archivePackageFiles | Where-Object Role -notin $crosswalkExcludedRoles).Count
$crosswalkPath = Join-Path $SourceEvidenceDirectory "skia-0.157.0-source-crosswalk.csv"
$crosswalk = @(Import-Csv -LiteralPath $crosswalkPath)
if ($crosswalk.Count -ne $expectedCrosswalkCount -or
    @($crosswalk | Where-Object { $_.ArchiveMatchesPinnedSource -cne "True" -or $_.SourceCommit -cne $expectedCommit -or $_.ExpectedGitBlobSha1 -cne $_.ActualGitBlobSha1 }).Count -gt 0) {
    throw "Skia package source crosswalk is incomplete or mismatched."
}
foreach ($name in @("skia-bindings", "skia-safe")) {
    $packageCrosswalk = @($crosswalk | Where-Object Package -ceq $name)
    $packageExpected = @($archivePackageFiles | Where-Object { $_.Package -ceq $name -and $_.Role -notin $crosswalkExcludedRoles }).Count
    if ($packageCrosswalk.Count -ne $packageExpected) { throw "Incomplete package-specific source crosswalk for $name." }
}
$packageContextPath = Join-Path $SourceEvidenceDirectory "skia-0.157.0-package-context.csv"
$packageContext = @(Import-Csv -LiteralPath $packageContextPath)
$generatedContext = @($packageContext | Where-Object {
    $_.Package -ceq "skia-bindings" -and $_.ArchivePath -ceq "bindings_docs.rs" -and
    $_.Role -ceq "GENERATED_PUBLISHED_BINDINGS_DOCS" -and
    $_.Status -ceq "GENERATED_BY_PINNED_PUBLISH_RECIPE_NOT_UPSTREAM_GIT_BLOB"
})
if ($generatedContext.Count -ne 1 -or $generatedContext[0].GeneratedBy -cne "rust-bindgen" -or
    $generatedContext[0].GeneratorVersion -cne "0.73.2" -or $generatedContext[0].VcsDirty -cne "True" -or
    $generatedContext[0].ArchiveSizeBytes -ne "1890413" -or
    $generatedContext[0].ArchiveSha256 -cne "13a3c68dfba1897b596cc592e52c1cf53393557a23aeb33ef7466cdd0799ee05") {
    throw "Generated bindings_docs.rs provenance context does not match the exact published archive identity."
}

$evidencePath = Join-Path $SourceEvidenceDirectory "skia-0.157.0-upstream-evidence.csv"
$evidence = @(Import-Csv -LiteralPath $evidencePath)
foreach ($requiredType in @(
    "RUST_SKIA_MIT_LICENSE_CONTEXT",
    "SKIA_DOCS_BINDINGS_PUBLISH_WORKFLOW",
    "SKIA_SUBMODULE_DECLARATION",
    "SKIA_SUBMODULE_BSD_LICENSE_CONTEXT",
    "SKIA_EXTERNAL_DEPENDENCY_MANIFEST",
    "SKIA_THIRDPARTY_NOTICE_POLICY",
    "SKIA_THIRDPARTY_LICENSE_CANDIDATE",
    "SKIA_NATIVE_LINK_CONFIGURATION",
    "SKIA_CARGO_TARGET_AND_CRT_MODE",
    "SKIA_FEATURE_KEY_DEFINITIONS",
    "SKIA_BINARY_CACHE_KEY_AND_ARCHIVE_LAYOUT",
    "SKIA_BINARY_CACHE_DOWNLOAD_SOURCE",
    "SKIA_BINARY_CACHE_ENVIRONMENT_OVERRIDES",
    "SKIA_BINARY_CACHE_GIT_REVISION"
)) {
    if (@($evidence | Where-Object EvidenceType -ceq $requiredType).Count -eq 0) {
        throw "Required Skia upstream evidence type is missing: $requiredType"
    }
}
if (@($evidence | Where-Object { $_.Commit -eq $expectedCommit -and $_.Repository -eq "rust-skia/rust-skia" }).Count -lt 10 -or
    @($evidence | Where-Object { $_.Commit -eq $expectedSkiaCommit -and $_.Repository -eq "rust-skia/skia" }).Count -lt 10) {
    throw "Pinned rust-skia or Skia submodule context evidence is incomplete."
}
$justfilePath = Join-Path (Join-Path $SourceEvidenceDirectory "upstream-context") "rust-skia-justfile"
if (-not (Test-Path -LiteralPath $justfilePath -PathType Leaf)) { throw "Pinned Rust-Skia justfile publish recipe evidence is missing." }
$justfileText = Get-Content -LiteralPath $justfilePath -Raw
if ($justfileText -notmatch '(?ms)publish-bindings-docs:\s*bindings-docs.*?cp\s+/tmp/bindings\.rs\s+skia-bindings/bindings_docs\.rs.*?cargo\s+publish\s+-vv\s+--no-verify\s+--allow-dirty.*?rm\s+skia-bindings/bindings_docs\.rs' -or
    $justfileText -notmatch '(?ms)bindings-docs:\s*.*?cargo\s+build\s+-vv\s+--features\s+\{\{\s*doc_features_docs_rs\s*\}\}.*?cp\s+.*?/tmp/bindings\.rs') {
    throw "Pinned Rust-Skia justfile does not explain the published generated docs bindings recipe."
}
$gitlinkPath = Join-Path $SourceEvidenceDirectory "submodule-gitlink-verification.txt"
if (-not (Test-Path -LiteralPath $gitlinkPath -PathType Leaf)) { throw "Skia submodule gitlink verification record is missing." }
$gitlinkText = Get-Content -LiteralPath $gitlinkPath -Raw
if ($gitlinkText -notmatch [regex]::Escape($expectedSkiaCommit) -or $gitlinkText -notmatch 'refs/tags/m157\.2') {
    throw "Skia submodule revision/tag crosswalk is invalid."
}

$releaseJsonPath = Join-Path $SourceEvidenceDirectory "binary-release\rust-skia-binaries-release-0.157.0.json"
$assetCsvPath = Join-Path $SourceEvidenceDirectory "binary-release\windows-x64-msvc-assets.csv"
if (-not (Test-Path -LiteralPath $releaseJsonPath -PathType Leaf) -or -not (Test-Path -LiteralPath $assetCsvPath -PathType Leaf)) {
    throw "Pinned Skia binary release metadata is missing."
}
$release = Get-Content -LiteralPath $releaseJsonPath -Raw | ConvertFrom-Json
$assets = @(Import-Csv -LiteralPath $assetCsvPath)
$candidate = @($assets | Where-Object AssetName -ceq $expectedAsset)
$staticAssets = @($assets | Where-Object StaticCrtKey -ceq "True")
if ($release.tag_name -cne "0.157.0" -or
    $release.metadata_source -cne "COMMITTED_GITHUB_RELEASE_METADATA_SNAPSHOT" -or
    $release.total_release_assets -ne 152 -or $release.windows_x64_msvc_asset_count -ne 15 -or
    $assets.Count -ne 15 -or $candidate.Count -ne 1 -or
    $candidate[0].Digest -cne $expectedDigest -or $candidate[0].SizeBytes -ne "10163094" -or
    @($assets | Where-Object MetadataSource -cne "COMMITTED_GITHUB_RELEASE_METADATA_SNAPSHOT").Count -ne 0 -or
    $staticAssets.Count -ne 0 -or @($assets | Where-Object DownloadedInP082 -cne "False").Count -gt 0) {
    throw "Skia release snapshot source, complete Windows asset subset, selected asset metadata or explicit non-download scope validation failed."
}

$manifestPath = Join-Path $SourceEvidenceDirectory "skia-0.157.0-source-evidence-sha256.csv"
if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw "Skia source evidence SHA-256 manifest is missing." }
$manifest = @(Import-Csv -LiteralPath $manifestPath)
if ($manifest.Count -eq 0) { throw "Skia source evidence manifest is empty." }
$rootPrefix = $SourceEvidenceDirectory.TrimEnd([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)) + [IO.Path]::DirectorySeparatorChar
foreach ($record in $manifest) {
    $file = [System.IO.Path]::GetFullPath((Join-Path $SourceEvidenceDirectory $record.RelativePath.Replace("/", [IO.Path]::DirectorySeparatorChar)))
    if (-not $file.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $file -PathType Leaf)) {
        throw "Skia source evidence manifest path is missing or escapes output directory: $file"
    }
    if ((Get-Item -LiteralPath $file).Length -ne [int64]$record.SizeBytes -or
        (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant() -cne $record.Sha256.ToLowerInvariant()) {
        throw "Skia source evidence manifest hash/size mismatch: $file"
    }
}

Write-Host "[PASS] Both Skia crate identities and every published source member match the pinned Rust-Skia source."
Write-Host "[PASS] rust-skia MIT license and separate Skia BSD license contexts are present."
Write-Host "[PASS] Skia third-party DEPS and selected license/provenance context are present."
Write-Host "[PASS] Binary release metadata validates the documented non-static Windows asset and records no static CRT match."
Write-Host "[PASS] All $($manifest.Count) captured source/release metadata files match their SHA-256 manifest."
