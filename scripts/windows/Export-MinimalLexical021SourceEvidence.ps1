[CmdletBinding()]
param([string]$ArchiveEvidenceDirectory,[string]$OutputDirectory)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) { throw "ArchiveEvidenceDirectory is required." }
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-minimal-lexical-0.2.1-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "minimal-lexical-crate-archive.csv"
$packageCsv = Join-Path $ArchiveEvidenceDirectory "minimal-lexical-package-files.csv"
$lockCsv = Join-Path $ArchiveEvidenceDirectory "minimal-lexical-lock-verification.csv"
foreach ($required in @($archiveCsv,$packageCsv,$lockCsv)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required minimal-lexical archive evidence missing: $required" }
}
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$packageRows = @(Import-Csv -LiteralPath $packageCsv)
$lockRows = @(Import-Csv -LiteralPath $lockCsv)
if ($archiveRows.Count -ne 1 -or $packageRows.Count -eq 0 -or $lockRows.Count -ne 1 -or $lockRows[0].Project -cne "slint-tokio") {
    throw "minimal-lexical archive evidence row counts or lock project are invalid."
}
$archive = $archiveRows[0]
$sourceCommit = "e997c46656ebe83e696b866bd954da1fa3f64eef"
$repo = "Alexhuszagh/minimal-lexical"
if ($archive.Package -cne "minimal-lexical" -or $archive.Version -cne "0.2.1" -or
    $archive.CargoLockSha256 -cne "68354c5c6bd36d73ff3feceb05efa59b6acb7626617f4962be322a825e61f79a" -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archive.SourceRepository -cne $repo -or
    $archive.ReleaseTag -cne "v0.2.1" -or $archive.ReleaseTagCommit -cne $sourceCommit -or
    $archive.LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT;LICENSE.md" -or
    $archive.LicenseNoticeCandidateCount -cne "3" -or
    $lockRows[0].CargoLockSha256 -cne $archive.CargoLockSha256) {
    throw "minimal-lexical archive identity, checksum, original license string, release tag or candidate boundary failed."
}
$archiveVcsPresent = [string]$archive.CargoVcsMetadataPresent -ceq "True"
if ($archiveVcsPresent) {
    if ([string]$archive.VcsCommit -cne $sourceCommit -or [string]$archive.VcsPathInRepository -cne "") {
        throw "minimal-lexical Cargo VCS metadata does not match immutable v0.2.1 release tag and repository-root package."
    }
}
elseif (-not [string]::IsNullOrWhiteSpace([string]$archive.VcsCommit) -or
        -not [string]::IsNullOrWhiteSpace([string]$archive.VcsPathInRepository)) {
    throw "minimal-lexical archive reports VCS values while declaring Cargo VCS metadata absent."
}
$sourceCommitBasis = if ($archiveVcsPresent) {
    "CARGO_VCS_COMMIT_CORROBORATED_BY_COMPLETE_PUBLISHED_FILE_GIT_BLOB_CROSSWALK"
}
else {
    "UPSTREAM_V0_2_1_RELEASE_TAG_AND_COMPLETE_PUBLISHED_FILE_GIT_BLOB_CROSSWALK"
}
$packagePath = ""
$tree = Join-Path $ArchiveEvidenceDirectory "package-tree\minimal-lexical-0.2.1"
if (-not (Test-Path -LiteralPath $tree -PathType Container)) { throw "Extracted minimal-lexical package tree is missing." }
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$upstreamFilesRoot = Join-Path $OutputDirectory "upstream-files"
$upstreamContextRoot = Join-Path $OutputDirectory "upstream-context"
New-Item -ItemType Directory -Path $upstreamFilesRoot,$upstreamContextRoot -Force | Out-Null
$crosswalk = [System.Collections.Generic.List[object]]::new()
$source = [System.Collections.Generic.List[object]]::new()
$identity = @([pscustomobject]@{
    Repository=$repo; Commit=$sourceCommit; ReleaseTag="v0.2.1"; PackagePathInRepository=$packagePath
    CargoVcsMetadataPresentInArchive=$archiveVcsPresent.ToString()
    IdentityBasis=$sourceCommitBasis
    AcceptanceRule="Every non-generated published package file must match this immutable Git tree by byte size, SHA-256 and Git blob SHA-1."
})
try {
    $hasOriginalManifest = @($packageRows | Where-Object RelativePath -ceq "Cargo.toml.orig").Count -eq 1
    foreach ($fileRow in $packageRows) {
        $relative = ([string]$fileRow.RelativePath).Replace("\","/").Trim("/")
        if ([string]::IsNullOrWhiteSpace($relative) -or $relative.StartsWith("/") -or
            $relative -match '(^|/)\.\.?(/|$)' -or $relative.Contains(":")) {
            throw "Unsafe archive-relative minimal-lexical source path: '$relative'."
        }
        if ($relative -in @("Cargo.lock",".cargo_vcs_info.json") -or ($relative -ceq "Cargo.toml" -and $hasOriginalManifest)) {
            $crosswalk.Add([pscustomobject]@{
                ArchivePath=$relative;UpstreamPath="";Commit=$sourceCommit;Role=$fileRow.Role
                ArchiveSizeBytes=[int64]$fileRow.SizeBytes;ArchiveSha256=$fileRow.Sha256
                SourceSizeBytes="";SourceSha256="";ExpectedGitBlobSha1="";ActualGitBlobSha1=""
                SourceCommitEvidenceBasis=$sourceCommitBasis;Result="GENERATED_PACKAGE_METADATA"
            })
            continue
        }
        $sourceRelative = if ($relative -ceq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
        $upstreamPath = if ([string]::IsNullOrWhiteSpace($packagePath)) { $sourceRelative } else { "$packagePath/$sourceRelative" }
        $archiveFile = Join-Path $tree ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        if (-not (Test-Path -LiteralPath $archiveFile -PathType Leaf)) { throw "Archive package member is missing: $relative" }
        $destination = Join-Path $upstreamFilesRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        $record = Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $upstreamPath -Destination $destination
        $archiveSha = (Get-FileHash -LiteralPath $archiveFile -Algorithm SHA256).Hash.ToLowerInvariant()
        $archiveSize = [int64](Get-Item -LiteralPath $archiveFile).Length
        if ($archiveSha -cne $record.Sha256 -or $archiveSize -ne [int64]$record.SizeBytes) {
            throw "Published minimal-lexical archive member '$relative' does not match pinned upstream '$upstreamPath' at $sourceCommit."
        }
        if ($record.ExpectedGitBlobSha1 -cne $record.ActualGitBlobSha1) {
            throw "Git blob identity mismatch for minimal-lexical upstream path '$upstreamPath'."
        }
        $crosswalk.Add([pscustomobject]@{
            ArchivePath=$relative;UpstreamPath=$upstreamPath;Commit=$sourceCommit;Role=$fileRow.Role
            ArchiveSizeBytes=$archiveSize;ArchiveSha256=$archiveSha
            SourceSizeBytes=$record.SizeBytes;SourceSha256=$record.Sha256
            ExpectedGitBlobSha1=$record.ExpectedGitBlobSha1;ActualGitBlobSha1=$record.ActualGitBlobSha1
            SourceCommitEvidenceBasis=$sourceCommitBasis;Result="True"
        })
        $evidenceRole = "PUBLISHED_PACKAGE_SOURCE"
        if ($relative -in @("LICENSE-APACHE","LICENSE-MIT")) { $evidenceRole = "PACKAGE_LICENSE_TEXT_CANDIDATE" }
        elseif ($relative -ceq "LICENSE.md") { $evidenceRole = "PACKAGE_LICENSE_AND_THIRD_PARTY_NOTICE_CONTEXT" }
        elseif ($relative -ceq "Cargo.toml.orig") { $evidenceRole = "PUBLISHED_SOURCE_PACKAGE_MANIFEST" }
        $source.Add([pscustomobject]@{
            Repository=$repo;Commit=$sourceCommit;SourcePath=$upstreamPath;SizeBytes=$record.SizeBytes
            Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl=$record.RawUrl
            SourceCommitEvidenceBasis=$sourceCommitBasis;EvidenceRole=$evidenceRole
        })
    }
    $generatedCount = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA").Count
    $sourceCount = @($crosswalk | Where-Object Result -ceq "True").Count
    if ($sourceCount -ne ($packageRows.Count - $generatedCount) -or $sourceCount -eq 0) {
        throw "Every original published minimal-lexical file must match the pinned Git tree; found $sourceCount matches across $($packageRows.Count) archive members."
    }
    foreach ($candidate in @("LICENSE-APACHE","LICENSE-MIT","LICENSE.md")) {
        $matches = @($crosswalk | Where-Object { $_.ArchivePath -ceq $candidate -and $_.Result -ceq "True" })
        if ($matches.Count -ne 1) { throw "Package candidate $candidate must match pinned source exactly once." }
    }
    $noticeFile = Join-Path $upstreamFilesRoot "LICENSE.md"
    $noticeText = Get-Content -LiteralPath $noticeFile -Raw
    if ($noticeText -notmatch 'src/bellerophon\.rs' -or $noticeText -notmatch '3-clause BSD license' -or
        $noticeText -notmatch 'The Go Authors' -or $noticeText -notmatch 'extfloat\.go') {
        throw "Pinned LICENSE.md did not preserve the scoped Go-derived BSD 3-Clause notice."
    }
    $noticeScope = [pscustomobject]@{
        Package="minimal-lexical";Version="0.2.1";NoticeFile="LICENSE.md"
        AffectedSourcePath="src/bellerophon.rs";OriginRepository="golang/go"
        OriginCommit="b10849fbb97a2244c086991b4623ae9f32c212d0"
        OriginPath="src/strconv/extfloat.go";LicenseNotice="BSD 3-Clause"
        FeatureContext="The upstream notice says this code is used if the compact feature is enabled."
        EvidenceBoundary="Notice text is scoped source provenance; it is not a package-wide license disposition or legal clearance."
        Result="RECORDED_FOR_HUMAN_REVIEW"
    }
    $noticeScope | Export-Csv -LiteralPath (Join-Path $OutputDirectory "minimal-lexical-license-notice-scope.csv") -NoTypeInformation -Encoding UTF8

    $probeNames = @("LICENSE-APACHE","LICENSE-MIT","LICENSE.md","LICENSE","LICENSE.txt","LICENCE-APACHE","LICENCE-MIT","COPYING","NOTICE","AUTHORS","README.md","Cargo.toml")
    $probes = [System.Collections.Generic.List[object]]::new()
    foreach ($path in $probeNames) {
        $destination = Join-Path $upstreamContextRoot $path
        try {
            $record = Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $path -Destination $destination
            $probes.Add([pscustomobject]@{
                Scope="UPSTREAM_REPOSITORY_ROOT";Path=$path;Exists="True";SizeBytes=$record.SizeBytes
                Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination
                SourceCommitEvidenceBasis=$sourceCommitBasis
            })
            if (-not @($source | Where-Object { $_.SourcePath -ceq $path }).Count) {
                $source.Add([pscustomobject]@{
                    Repository=$repo;Commit=$sourceCommit;SourcePath=$path;SizeBytes=$record.SizeBytes
                    Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl=$record.RawUrl
                    SourceCommitEvidenceBasis=$sourceCommitBasis;EvidenceRole="UPSTREAM_LICENSE_OR_PACKAGE_CONTEXT"
                })
            }
        }
        catch {
            if ($_.Exception.Message -match 'Pinned upstream Git tree has no regular blob for') {
                $probes.Add([pscustomobject]@{
                    Scope="UPSTREAM_REPOSITORY_ROOT";Path=$path;Exists="False";SizeBytes="";Sha256=""
                    GitBlobSha1="";EvidencePath="";SourceCommitEvidenceBasis=$sourceCommitBasis
                })
            }
            else { throw }
        }
    }
    $probes | Export-Csv -LiteralPath (Join-Path $OutputDirectory "minimal-lexical-source-license-probes.csv") -NoTypeInformation -Encoding UTF8
}
finally {
    Clear-PinnedGitSourceStores
}
if (@($crosswalk | Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -ne 0) {
    throw "minimal-lexical published source crosswalk contains an invalid result."
}
$identity | Export-Csv -LiteralPath (Join-Path $OutputDirectory "minimal-lexical-source-identity.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "minimal-lexical-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$source | Export-Csv -LiteralPath (Join-Path $OutputDirectory "minimal-lexical-all-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "minimal-lexical-source-evidence-sha256.csv"
$manifest = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $manifest.Add([pscustomobject]@{RelativePath=$relative;SizeBytes=[int64]$file.Length;Sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()})
}
$manifest | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Every original published minimal-lexical 0.2.1 package file matches Alexhuszagh/minimal-lexical@$sourceCommit by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] LICENSE-APACHE, LICENSE-MIT and LICENSE.md are retained and match the immutable upstream release source."
Write-Host "[PASS] LICENSE.md scoped Go-derived BSD 3-Clause notice is recorded for src/bellerophon.rs without inferring package-wide license disposition."
