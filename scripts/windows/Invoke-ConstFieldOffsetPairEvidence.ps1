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
if ([string]::IsNullOrWhiteSpace($OutputRoot)) { $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) "meowCord-const-field-offset-pair-0.2.1-evidence" }
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveRoot = Join-Path $OutputRoot "const-field-offset-pair-crate-archive-evidence"
$sourceRoot = Join-Path $OutputRoot "const-field-offset-pair-source-evidence"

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
        $size = [int64](Get-Item -LiteralPath $file).Length
        $hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($size -ne [int64]$record.SizeBytes -or $hash -cne ([string]$record.Sha256).ToLowerInvariant()) {
            throw "$Label manifest SHA-256/size mismatch: $file"
        }
    }
    return $records.Count
}
function Assert-EvidenceFileRows([string]$Root, [object[]]$Rows, [string]$Label) {
    $prefix = [System.IO.Path]::GetFullPath($Root).TrimEnd([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)) + [IO.Path]::DirectorySeparatorChar
    if ($Rows.Count -eq 0) { throw "$Label evidence-file table is empty." }
    foreach ($record in $Rows) {
        $file = [System.IO.Path]::GetFullPath([string]$record.ArtifactPath)
        if (-not $file.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $file -PathType Leaf)) {
            throw "$Label evidence file is missing or escapes its evidence root: $file"
        }
        if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant() -cne ([string]$record.Sha256).ToLowerInvariant() -or
            (Get-Item -LiteralPath $file).Length -ne [int64]$record.SizeBytes) {
            throw "$Label evidence file size/SHA-256 mismatch: $file"
        }
    }
}

& (Join-Path $PSScriptRoot "Export-ConstFieldOffsetPairCrateArchiveEvidence.ps1") -LiveKitCargoLockPath $LiveKitCargoLockPath -SlintCargoLockPath $SlintCargoLockPath -OutputDirectory $archiveRoot
if ($LASTEXITCODE -ne 0) { throw "const-field-offset-pair archive exporter failed with exit code $LASTEXITCODE." }
& (Join-Path $PSScriptRoot "Test-ConstFieldOffsetPairCrateArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "const-field-offset-pair archive regression guard failed with exit code $LASTEXITCODE." }

$archiveCsv = Join-Path $archiveRoot "const-field-offset-pair-crate-archives.csv"
$crosswalkCsv = Join-Path $archiveRoot "const-field-offset-pair-project-lock-crosswalk.csv"
$evidenceCsv = Join-Path $archiveRoot "const-field-offset-pair-crate-evidence-files.csv"
$packageCsv = Join-Path $archiveRoot "const-field-offset-pair-package-files.csv"
$archiveManifest = Join-Path $archiveRoot "const-field-offset-pair-crate-evidence-sha256.csv"
foreach ($path in @($archiveCsv, $crosswalkCsv, $evidenceCsv, $packageCsv, $archiveManifest)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required const-field-offset-pair archive evidence output is missing: $path" }
}
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$archiveNames = @($archiveRows | Select-Object -ExpandProperty Package -Unique)
if ($archiveRows.Count -ne 2 -or $archiveNames.Count -ne 2 -or
    @($archiveRows | Where-Object Package -ceq "const-field-offset").Count -ne 1 -or
    @($archiveRows | Where-Object Package -ceq "const-field-offset-macro").Count -ne 1) {
    throw "Expected exactly one const-field-offset and one const-field-offset-macro archive identity row."
}
$expected = @{
    "const-field-offset" = @{
        Checksum = "d535c69e75b4e3c69e17205b5b37a91936c54086cecd339b70071500786acb9c"
        Path = "helper_crates/const-field-offset"
    }
    "const-field-offset-macro" = @{
        Checksum = "93d5848843a221ac268cfdd6bfd14e68d5d3dfa79d52c880aafab93f9517fb74"
        Path = "helper_crates/const-field-offset/macro"
    }
}
foreach ($archive in $archiveRows) {
    $name = [string]$archive.Package
    if (-not $expected.ContainsKey($name)) { throw "Unexpected package in archive evidence: $name" }
    $identity = $expected[$name]
    if ($archive.Project -ne "slint-tokio" -or $archive.Version -ne "0.2.1" -or
        $archive.CargoLockChecksumSha256 -ne $identity.Checksum -or $archive.ArchiveSha256 -ne $identity.Checksum -or
        $archive.ArchiveChecksumMatchesCargoLock -ne "True" -or $archive.ProjectLockfileCount -ne "1" -or
        $archive.LicenseExpression -ne "MIT OR Apache-2.0" -or $archive.RepositoryUrl -ne "https://github.com/slint-ui/slint" -or
        $archive.SourceRepository -ne "slint-ui/slint" -or $archive.VcsCommit -ne "b0fc6a7287a062fefb30133e6aecf0303f76357d" -or
        $archive.VcsPathInRepository -ne $identity.Path -or $archive.VcsPathMetadataStatus -ne "RECORDED" -or
        $archive.BuildScriptPresent -ne "False" -or $archive.NativeLinkSignalPresent -ne "False") {
        throw "const-field-offset pair archive identity, lock checksum, Cargo VCS source or build classification mismatch for $name."
    }
    if ([int]$archive.CandidateLicenseNoticeFileCount -ne 2 -or
        -not ([string]$archive.CandidatePaths).Contains("LICENSES/MIT.txt") -or
        -not ([string]$archive.CandidatePaths).Contains("LICENSES/Apache-2.0.txt")) {
        throw "Published $name archive did not contain both package-local MIT and Apache-2.0 license texts."
    }
}
$packageFiles = @(Import-Csv -LiteralPath $packageCsv)
foreach ($name in @("const-field-offset", "const-field-offset-macro")) {
    foreach ($path in @("LICENSES/MIT.txt", "LICENSES/Apache-2.0.txt")) {
        if (@($packageFiles | Where-Object { $_.Package -ceq $name -and $_.ArchiveRelativePath -ceq $path -and $_.Role -eq "PACKAGE_LICENSE_NOTICE_TEXT" }).Count -ne 1) {
            throw "Published package inventory is missing $name/$path."
        }
    }
}
$crosswalkRows = @(Import-Csv -LiteralPath $crosswalkCsv)
if ($crosswalkRows.Count -ne 2 -or @($crosswalkRows | Where-Object { $_.VcsCommit -ne "b0fc6a7287a062fefb30133e6aecf0303f76357d" }).Count -ne 0) {
    throw "const-field-offset pair project/lockfile crosswalk did not reconcile."
}
$evidenceRows = @(Import-Csv -LiteralPath $evidenceCsv)
[void](Assert-EvidenceFileRows -Root $archiveRoot -Rows $evidenceRows -Label "const-field-offset pair archive")
[void](Assert-FileManifest -Root $archiveRoot -ManifestPath $archiveManifest -Label "const-field-offset pair archive")

& (Join-Path $PSScriptRoot "Export-ConstFieldOffsetPairUpstreamSourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveRoot -OutputDirectory $sourceRoot
if ($LASTEXITCODE -ne 0) { throw "const-field-offset-pair pinned source exporter failed with exit code $LASTEXITCODE." }
& (Join-Path $PSScriptRoot "Test-ConstFieldOffsetPairUpstreamSourceEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "const-field-offset-pair source regression guard failed with exit code $LASTEXITCODE." }

$sourceRowsPath = Join-Path $sourceRoot "const-field-offset-pair-source-evidence.csv"
$sourceCrosswalkPath = Join-Path $sourceRoot "const-field-offset-pair-source-crosswalk.csv"
$probePath = Join-Path $sourceRoot "const-field-offset-pair-source-path-probes.csv"
$contextPath = Join-Path $sourceRoot "const-field-offset-pair-package-context.csv"
$sourceManifest = Join-Path $sourceRoot "const-field-offset-pair-source-evidence-sha256.csv"
foreach ($path in @($sourceRowsPath, $sourceCrosswalkPath, $probePath, $contextPath, $sourceManifest)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required const-field-offset-pair source evidence is missing: $path" }
}
$sourceRows = @(Import-Csv -LiteralPath $sourceRowsPath)
$sourceCrosswalk = @(Import-Csv -LiteralPath $sourceCrosswalkPath)
$probes = @(Import-Csv -LiteralPath $probePath)
$contextRows = @(Import-Csv -LiteralPath $contextPath)
if ($sourceCrosswalk.Count -eq 0 -or @($sourceCrosswalk | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -ne 0) {
    throw "Every published const-field-offset pair source file must match pinned Git by size, SHA-256 and Git blob SHA-1."
}
$generatedLocks = @($contextRows | Where-Object {
    $_.Role -eq "PACKAGE_GENERATED_LOCKFILE_CONTEXT" -and
    $_.Status -eq "GENERATED_PACKAGE_LOCKFILE_NOT_UPSTREAM_SOURCE" -and
    $_.ArchivePath -eq "Cargo.lock"
})
if ($generatedLocks.Count -ne 2) {
    throw "Both package-generated Cargo.lock files must be retained as archive-only context, not source crosswalk rows."
}
foreach ($name in @("const-field-offset", "const-field-offset-macro")) {
    $matches = @($sourceCrosswalk | Where-Object Package -ceq $name)
    if ($matches.Count -eq 0) { throw "No pinned source files were crosswalked for $name." }
    $expectedSourceCount = if ($name -eq "const-field-offset") { 7 } else { 4 }
    if ($matches.Count -ne $expectedSourceCount) {
        throw "$name source crosswalk count mismatch. Expected $expectedSourceCount, found $($matches.Count)."
    }
    $licenseLinkHashes = @{
        "const-field-offset|LICENSES/MIT.txt" = "311c4dbf056ba54aed69fe3c0cd72b83c5509ef3"
        "const-field-offset|LICENSES/Apache-2.0.txt" = "85e6c3285921194baed55143030c30b46f66ba61"
        "const-field-offset-macro|LICENSES/MIT.txt" = "93480b448d2eb89cc71022532c371cefd21514fb"
        "const-field-offset-macro|LICENSES/Apache-2.0.txt" = "9f0f8ffdbe41352a0e120edb0b7431c09e5a75b9"
    }
    foreach ($licensePath in @("LICENSES/MIT.txt", "LICENSES/Apache-2.0.txt")) {
        $linkHash = $licenseLinkHashes["$name|$licensePath"]
        $licenseCrosswalk = @($matches | Where-Object {
            $_.ArchivePath -ceq $licensePath -and
            $_.SourcePath -ceq $licensePath -and
            $_.SourcePathKind -ceq "GIT_SYMLINK_TARGET" -and
            $_.SourceLinkPath -ceq "$($expected[$name].Path)/$licensePath" -and
            $_.SourceLinkGitBlobSha1 -ceq $linkHash
        })
        if ($licenseCrosswalk.Count -ne 1) {
            throw "$name/$licensePath must crosswalk the published bytes to the root license target and verify the exact package symlink blob."
        }
    }
    if (@($probes | Where-Object { $_.Package -ceq $name -and $_.SourcePath -ceq "$($expected[$name].Path)/build.rs" -and $_.Status -eq "ABSENT" }).Count -ne 1) {
        throw "$name pinned source build.rs absence probe is missing."
    }
}
foreach ($rootPath in @("Cargo.toml", "LICENSE.md", "LICENSES/MIT.txt", "LICENSES/Apache-2.0.txt")) {
    if (@($sourceRows | Where-Object { $_.SourcePath -ceq $rootPath -and $_.ArchiveSourceMatch -eq "REPOSITORY_CONTEXT_NOT_PACKAGE_MEMBER" }).Count -ne 1) {
        throw "Upstream repository context file was not separately captured: $rootPath"
    }
}
$mitContext = Join-Path (Join-Path $sourceRoot "upstream-context") "LICENSES_MIT.txt"
$apacheContext = Join-Path (Join-Path $sourceRoot "upstream-context") "LICENSES_Apache-2.0.txt"
if (-not (Test-Path -LiteralPath $mitContext -PathType Leaf) -or (Get-Content -LiteralPath $mitContext -Raw) -notmatch '(?is)^\s*MIT License') {
    throw "Pinned upstream MIT license context is missing or invalid."
}
if (-not (Test-Path -LiteralPath $apacheContext -PathType Leaf) -or (Get-Content -LiteralPath $apacheContext -Raw) -notmatch '(?is)^\s*Apache License') {
    throw "Pinned upstream Apache-2.0 license context is missing or invalid."
}
[void](Assert-FileManifest -Root $sourceRoot -ManifestPath $sourceManifest -Label "const-field-offset pair source")
Write-Host "[PASS] Both published const-field-offset pair archive checksums and package paths match the exact Slint lock/source identities."
Write-Host "[PASS] Both published crate archives contain package-local MIT and Apache-2.0 license texts."
Write-Host "[PASS] Every published source file matches immutable Git by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] Upstream workspace manifest, LICENSE.md and canonical MIT/Apache texts are separate source context."
Write-Host "[PASS] P0.17 const-field-offset and const-field-offset-macro rows remain OPEN; no legal clearance is inferred."
$global:LASTEXITCODE = 0
