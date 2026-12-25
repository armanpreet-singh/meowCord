[CmdletBinding()]
param([string]$ArchiveEvidenceDirectory,[string]$OutputDirectory)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) { throw "ArchiveEvidenceDirectory is required." }
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-plain-0.2.3-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "plain-crate-archive.csv"
$packageCsv = Join-Path $ArchiveEvidenceDirectory "plain-package-files.csv"
$lockCsv = Join-Path $ArchiveEvidenceDirectory "plain-lock-verification.csv"
foreach ($required in @($archiveCsv,$packageCsv,$lockCsv)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required plain archive evidence missing: $required" }
}
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$packageRows = @(Import-Csv -LiteralPath $packageCsv)
$lockRows = @(Import-Csv -LiteralPath $lockCsv)
if ($archiveRows.Count -ne 1 -or $packageRows.Count -eq 0 -or $lockRows.Count -ne 1 -or $lockRows[0].Project -cne "slint-tokio") {
    throw "plain archive evidence row counts or lock project are invalid."
}
$archive = $archiveRows[0]
$sourceCommit = "af19e083bf302343f3801afff35da660593ba504"
$repo = [string]$archive.SourceRepository
$packagePath = ([string]$archive.VcsPathInRepository).Replace("\", "/").Trim("/")
if ($archive.Package -cne "plain" -or $archive.Version -cne "0.2.3" -or
    $archive.CargoLockSha256 -cne "b4596b6d070b27117e987119b4dac604f3c58cfb0b191112e24771b2faeac1a6" -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $repo -cne "randomites/plain" -or
    $archive.ReleaseTag -cne "v0.2.3" -or
    $archive.ReleaseTagCommit -cne $sourceCommit -or
    $archive.CargoVcsMetadataPresent -cne "False" -or
    -not [string]::IsNullOrWhiteSpace([string]$archive.VcsCommit) -or
    $archive.LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $archive.LicenseNoticeCandidateCount -ne "2" -or
    $lockRows[0].CargoLockSha256 -cne $archive.CargoLockSha256) {
    throw "plain archive identity, checksum, raw license string, VCS metadata or candidate boundary failed."
}
if ($packagePath -match '(^|/)\.\.?(/|$)' -or $packagePath.StartsWith("/") -or $packagePath.Contains(":")) {
    throw "plain upstream package path is unsafe."
}
$sourceCommitBasis = "UPSTREAM_V0_2_3_RELEASE_TAG_AND_COMPLETE_PUBLISHED_FILE_GIT_BLOB_CROSSWALK"
$tree = Join-Path $ArchiveEvidenceDirectory "package-tree\plain-0.2.3"
if (-not (Test-Path -LiteralPath $tree -PathType Container)) { throw "Extracted plain package tree is missing." }
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$upstreamFilesRoot = Join-Path $OutputDirectory "upstream-files"
$upstreamContextRoot = Join-Path $OutputDirectory "upstream-context"
New-Item -ItemType Directory -Path $upstreamFilesRoot,$upstreamContextRoot -Force | Out-Null
$crosswalk = [System.Collections.Generic.List[object]]::new()
$source = [System.Collections.Generic.List[object]]::new()
$identity = @([pscustomobject]@{
    Repository=$repo; Commit=$sourceCommit; ReleaseTag="v0.2.3"
    PackagePathInRepository=$packagePath
    CargoVcsMetadataPresentInArchive="False"
    IdentityBasis=$sourceCommitBasis
    SourceIdentityMethod="GitHub v0.2.3 release tag resolves to this immutable commit; every original published file is checked against that commit."
    AcceptanceRule="Every non-generated published package file must match this immutable Git tree by byte size, SHA-256 and Git blob SHA-1."
})
try {
    $hasOriginalManifest = @($packageRows | Where-Object RelativePath -ceq "Cargo.toml.orig").Count -eq 1
    foreach ($fileRow in $packageRows) {
        $relative = ([string]$fileRow.RelativePath).Replace("\","/").Trim("/")
        if ([string]::IsNullOrWhiteSpace($relative) -or $relative.StartsWith("/") -or
            $relative -match '(^|/)\.\.?(/|$)' -or $relative.Contains(":")) {
            throw "Unsafe archive-relative plain source path: '$relative'."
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
            throw "Published plain archive member '$relative' does not match pinned upstream '$upstreamPath' at $sourceCommit."
        }
        if ($record.ExpectedGitBlobSha1 -cne $record.ActualGitBlobSha1) {
            throw "Git blob identity mismatch for plain upstream path '$upstreamPath'."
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
        throw "Every original published plain file must match the pinned Git tree; found $sourceCount matches across $($packageRows.Count) archive members."
    }
    foreach ($candidate in @("LICENSE-APACHE","LICENSE-MIT")) {
        $matches = @($crosswalk | Where-Object { $_.ArchivePath -ceq $candidate -and $_.Result -ceq "True" })
        if ($matches.Count -ne 1) { throw "Package candidate $candidate must match pinned source exactly once." }
    }

    $probeNames = @("LICENSE-APACHE","LICENSE-MIT","LICENSE","LICENSE.txt","COPYING","NOTICE","README.md","Cargo.toml")
    $probes = [System.Collections.Generic.List[object]]::new()
    foreach ($path in $probeNames) {
        $upstreamPath = if ([string]::IsNullOrWhiteSpace($packagePath)) { $path } else { "$packagePath/$path" }
        $destination = Join-Path $upstreamContextRoot $path
        try {
            $record = Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $upstreamPath -Destination $destination
            $probes.Add([pscustomobject]@{
                Scope="UPSTREAM_PACKAGE_ROOT";Path=$upstreamPath;Exists="True";SizeBytes=$record.SizeBytes
                Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination
                SourceCommitEvidenceBasis=$sourceCommitBasis
            })
            if (-not @($source | Where-Object { $_.SourcePath -ceq $upstreamPath }).Count) {
                $source.Add([pscustomobject]@{
                    Repository=$repo;Commit=$sourceCommit;SourcePath=$upstreamPath;SizeBytes=$record.SizeBytes
                    Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl=$record.RawUrl
                    SourceCommitEvidenceBasis=$sourceCommitBasis;EvidenceRole="UPSTREAM_LICENSE_OR_PACKAGE_CONTEXT"
                })
            }
        }
        catch {
            if ($_.Exception.Message -match 'Pinned upstream Git tree has no regular blob for') {
                $probes.Add([pscustomobject]@{
                    Scope="UPSTREAM_PACKAGE_ROOT";Path=$upstreamPath;Exists="False";SizeBytes="";Sha256=""
                    GitBlobSha1="";EvidencePath="";SourceCommitEvidenceBasis=$sourceCommitBasis
                })
            }
            else { throw }
        }
    }
    $probes | Export-Csv -LiteralPath (Join-Path $OutputDirectory "plain-source-license-probes.csv") -NoTypeInformation -Encoding UTF8
}
finally {
    Clear-PinnedGitSourceStores
}
if (@($crosswalk | Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -ne 0) {
    throw "plain published source crosswalk contains an invalid result."
}
$identity | Export-Csv -LiteralPath (Join-Path $OutputDirectory "plain-source-identity.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "plain-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$source | Export-Csv -LiteralPath (Join-Path $OutputDirectory "plain-all-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "plain-source-evidence-sha256.csv"
$manifest = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $manifest.Add([pscustomobject]@{RelativePath=$relative;SizeBytes=[int64]$file.Length;Sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()})
}
$manifest | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Every original published plain 0.2.3 package file matches randomites/plain v0.2.3@$sourceCommit by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] LICENSE-APACHE and LICENSE-MIT are separately retained and match the immutable upstream source."
Write-Host "[PASS] Missing Cargo VCS metadata is recorded; generated metadata and original published files are separately classified."
