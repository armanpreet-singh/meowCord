[CmdletBinding()]
param([string]$ArchiveEvidenceDirectory,[string]$OutputDirectory)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) { throw "ArchiveEvidenceDirectory is required." }
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-rustc-hash-1.1.0-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "rustc-hash-crate-archive.csv"
$packageCsv = Join-Path $ArchiveEvidenceDirectory "rustc-hash-package-files.csv"
$lockCsv = Join-Path $ArchiveEvidenceDirectory "rustc-hash-lock-verification.csv"
foreach ($required in @($archiveCsv,$packageCsv,$lockCsv)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required rustc-hash archive evidence missing: $required" }
}
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$packageRows = @(Import-Csv -LiteralPath $packageCsv)
$lockRows = @(Import-Csv -LiteralPath $lockCsv)
if ($archiveRows.Count -ne 1 -or $packageRows.Count -eq 0 -or $lockRows.Count -ne 1 -or $lockRows[0].Project -cne "slint-tokio") {
    throw "rustc-hash archive evidence row counts or lock project are invalid."
}
$archive = $archiveRows[0]
$sourceCommit = ([string]$archive.VcsCommit).ToLowerInvariant()
$repo = [string]$archive.ResolvedSourceRepository
$gitRemoteUrl = [string]$archive.SourceMirrorRemoteUrl
$declaredRepo = [string]$archive.DeclaredSourceRepository
$packagePath = ([string]$archive.VcsPathInRepository).Replace("\", "/").Trim("/")
if ($archive.Package -cne "rustc-hash" -or $archive.Version -cne "1.1.0" -or
    $archive.CargoLockSha256 -cne "08d43f7aa6b08d49f382cde6a7982047c3426db949b1424bc4b7ec9ae12c6ce2" -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.LicenseExpressionOriginal -cne "Apache-2.0/MIT" -or
    $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $repo -cne "rust-lang-nursery/rustc-hash" -or
    $declaredRepo -cne "rust-lang-nursery/rustc-hash" -or
    $sourceCommit -cne "6fc9a706a9312ee801c7e77ca06c0782fa9eadef" -or
    $archive.CargoVcsMetadataPresent -cne "True" -or
    $packagePath -cne "" -or
    $archive.LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $archive.LicenseNoticeCandidateCount -ne "2" -or
    $lockRows[0].CargoLockSha256 -cne $archive.CargoLockSha256) {
    throw "rustc-hash archive identity, checksum, raw license string, source identity or candidate boundary failed."
}
$tree = Join-Path $ArchiveEvidenceDirectory "package-tree\rustc-hash-1.1.0"
if (-not (Test-Path -LiteralPath $tree -PathType Container)) { throw "Extracted rustc-hash package tree is missing." }
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$upstreamFilesRoot = Join-Path $OutputDirectory "upstream-files"
$upstreamContextRoot = Join-Path $OutputDirectory "upstream-context"
New-Item -ItemType Directory -Path $upstreamFilesRoot,$upstreamContextRoot -Force | Out-Null
$crosswalk = [System.Collections.Generic.List[object]]::new()
$source = [System.Collections.Generic.List[object]]::new()
$identity = @([pscustomobject]@{
    Repository=$repo
    GitRemoteUrl=$gitRemoteUrl
    SourceMirrorRef=[string]$archive.SourceMirrorRef
    DeclaredRepositoryUrl=[string]$archive.RepositoryUrl
    DeclaredRepository=$declaredRepo
    ResolvedRepository=$repo
    Commit=$sourceCommit
    ReleaseTag=""
    PackagePathInRepository=$packagePath
    CargoVcsMetadataPresentInArchive="True"
    IdentityBasis="PUBLISHED_CARGO_VCS_METADATA_AND_GITILES_MIRROR_SNAPSHOT_CROSSWALK"
    SourceIdentityMethod="Published .cargo_vcs_info.json pins this immutable upstream commit. The Android Gitiles mirror tag contains the same VCS metadata and the original package files are individually verified against Git objects at the pinned commit fetched from that mirror."
})
try {
    $hasOriginalManifest = @($packageRows | Where-Object RelativePath -ceq "Cargo.toml.orig").Count -eq 1
    foreach ($fileRow in $packageRows) {
        $relative = ([string]$fileRow.RelativePath).Replace("\","/").Trim("/")
        if ([string]::IsNullOrWhiteSpace($relative) -or $relative.StartsWith("/") -or
            $relative -match '(^|/)\.\.?(/|$)' -or $relative.Contains(":")) {
            throw "Unsafe archive-relative rustc-hash source path: '$relative'."
        }
        if ($relative -in @("Cargo.lock",".cargo_vcs_info.json") -or ($relative -ceq "Cargo.toml" -and $hasOriginalManifest)) {
            $crosswalk.Add([pscustomobject]@{
                ArchivePath=$relative;UpstreamPath="";Commit=$sourceCommit;Role=$fileRow.Role
                ArchiveSizeBytes=[int64]$fileRow.SizeBytes;ArchiveSha256=$fileRow.Sha256
                SourceSizeBytes="";SourceSha256="";ExpectedGitBlobSha1="";ActualGitBlobSha1=""
                SourceCommitEvidenceBasis=$identity[0].IdentityBasis;Result="GENERATED_PACKAGE_METADATA"
            })
            continue
        }
        $sourceRelative = if ($relative -ceq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
        $upstreamPath = if ([string]::IsNullOrWhiteSpace($packagePath)) { $sourceRelative } else { "$packagePath/$sourceRelative" }
        $archiveFile = Join-Path $tree ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        if (-not (Test-Path -LiteralPath $archiveFile -PathType Leaf)) { throw "Archive package member is missing: $relative" }
        $destination = Join-Path $upstreamFilesRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        $record = Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $upstreamPath -Destination $destination -GitRemoteUrl $gitRemoteUrl
        $archiveSha = (Get-FileHash -LiteralPath $archiveFile -Algorithm SHA256).Hash.ToLowerInvariant()
        $archiveSize = [int64](Get-Item -LiteralPath $archiveFile).Length
        if ($archiveSha -cne $record.Sha256 -or $archiveSize -ne [int64]$record.SizeBytes) {
            throw "Published rustc-hash archive member '$relative' does not match pinned upstream '$upstreamPath' at $sourceCommit."
        }
        if ($record.ExpectedGitBlobSha1 -cne $record.ActualGitBlobSha1) {
            throw "Git blob identity mismatch for rustc-hash upstream path '$upstreamPath'."
        }
        $crosswalk.Add([pscustomobject]@{
            ArchivePath=$relative;UpstreamPath=$upstreamPath;Commit=$sourceCommit;Role=$fileRow.Role
            ArchiveSizeBytes=$archiveSize;ArchiveSha256=$archiveSha
            SourceSizeBytes=$record.SizeBytes;SourceSha256=$record.Sha256
            ExpectedGitBlobSha1=$record.ExpectedGitBlobSha1;ActualGitBlobSha1=$record.ActualGitBlobSha1
            SourceCommitEvidenceBasis=$identity[0].IdentityBasis;Result="True"
        })
        $evidenceRole = "PUBLISHED_PACKAGE_SOURCE"
        if ($relative -in @("LICENSE-APACHE","LICENSE-MIT")) { $evidenceRole = "PACKAGE_LICENSE_TEXT_CANDIDATE" }
        elseif ($relative -ceq "Cargo.toml.orig") { $evidenceRole = "PUBLISHED_SOURCE_PACKAGE_MANIFEST" }
        $source.Add([pscustomobject]@{
            Repository=$repo;Commit=$sourceCommit;SourcePath=$upstreamPath;SizeBytes=$record.SizeBytes
            Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl="https://android.googlesource.com/platform/external/rust/crates/rustc-hash/+/$sourceCommit/$upstreamPath"
            SourceCommitEvidenceBasis=$identity[0].IdentityBasis;EvidenceRole=$evidenceRole
        })
    }
    $generatedCount = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA").Count
    $sourceCount = @($crosswalk | Where-Object Result -ceq "True").Count
    if ($sourceCount -ne ($packageRows.Count - $generatedCount) -or $sourceCount -eq 0) {
        throw "Every original published rustc-hash package file must match the pinned Git tree; found $sourceCount matches across $($packageRows.Count) archive members."
    }
    foreach ($candidate in @("LICENSE-APACHE","LICENSE-MIT")) {
        $matches = @($crosswalk | Where-Object { $_.ArchivePath -ceq $candidate -and $_.Result -ceq "True" })
        if ($matches.Count -ne 1) { throw "Package candidate $candidate must match pinned rustc-hash source exactly once." }
    }

    $probeNames = @("LICENSE-APACHE","LICENSE-MIT","LICENSE","README.md","Cargo.toml")
    $probes = [System.Collections.Generic.List[object]]::new()
    foreach ($path in $probeNames) {
        try {
            $record = Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $path -Destination (Join-Path $upstreamContextRoot $path) -GitRemoteUrl $gitRemoteUrl
            $probes.Add([pscustomobject]@{
                Scope="UPSTREAM_REPOSITORY_ROOT";Path=$path;Exists="True";SizeBytes=$record.SizeBytes
                Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=(Join-Path $upstreamContextRoot $path)
                SourceCommitEvidenceBasis=$identity[0].IdentityBasis
            })
        }
        catch {
            if ($_.Exception.Message -match 'Pinned upstream Git tree has no regular blob for') {
                $probes.Add([pscustomobject]@{
                    Scope="UPSTREAM_REPOSITORY_ROOT";Path=$path;Exists="False";SizeBytes=""
                    Sha256="";GitBlobSha1="";EvidencePath="";SourceCommitEvidenceBasis=$identity[0].IdentityBasis
                })
            }
            else { throw }
        }
    }
    $probes | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rustc-hash-source-license-probes.csv") -NoTypeInformation -Encoding UTF8
}
finally {
    Clear-PinnedGitSourceStores
}
if (@($crosswalk | Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -ne 0) {
    throw "rustc-hash published source crosswalk contains an invalid result."
}
$identity | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rustc-hash-source-identity.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rustc-hash-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$source | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rustc-hash-all-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "rustc-hash-source-evidence-sha256.csv"
$manifest = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $manifest.Add([pscustomobject]@{RelativePath=$relative;SizeBytes=[int64]$file.Length;Sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()})
}
$manifest | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Every original rustc-hash 1.1.0 package file matches the archive-pinned commit at the Android Gitiles mirror by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] LICENSE-APACHE and LICENSE-MIT are separately retained and match immutable upstream source."
Write-Host "[PASS] The historical manifest repository URL and resolved immutable source repository are recorded separately."
