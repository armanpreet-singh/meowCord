[CmdletBinding()]
param([string]$ArchiveEvidenceDirectory,[string]$OutputDirectory)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) { throw "ArchiveEvidenceDirectory is required." }
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-fs2-0.4.3-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "fs2-crate-archive.csv"
$packageCsv = Join-Path $ArchiveEvidenceDirectory "fs2-package-files.csv"
foreach ($required in @($archiveCsv,$packageCsv)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required fs2 archive evidence is missing: $required" }
}
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$packageRows = @(Import-Csv -LiteralPath $packageCsv)
if ($archiveRows.Count -ne 1 -or $packageRows.Count -eq 0) { throw "fs2 archive evidence must contain one archive row and a non-empty package file inventory." }
$archive = $archiveRows[0]
if ($archive.Package -cne "fs2" -or $archive.Version -cne "0.4.3" -or
    $archive.CargoLockSha256 -cne "9564fc758e15025b46aa6643b1b77d047d1a56a1aea6e01002ac0c7026876213" -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archive.SourceRepository -cne "danburkert/fs2-rs" -or
    $archive.LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $archive.CargoVcsMetadataPresent -cne "False" -or
    -not [string]::IsNullOrWhiteSpace([string]$archive.VcsCommit) -or
    -not [string]::IsNullOrWhiteSpace([string]$archive.VcsPathInRepository)) {
    throw "fs2 archive identity, checksum, raw license, notice candidate or missing-VCS-metadata boundary failed."
}

$repo = [string]$archive.SourceRepository
# crates.io archive predates .cargo_vcs_info.json. This exact upstream v0.4.3 version-change commit
# is an identity candidate only; it is accepted below only when every published package file matches.
$sourceCommit = "e1d4843b7c19e3ce1ecbae92255223de31b36d3b"
$sourceCommitBasis = "UPSTREAM_0_4_3_TAG_COMMIT_AND_COMPLETE_PUBLISHED_FILE_GIT_BLOB_CROSSWALK"
$packagePath = ""
$tree = Join-Path $ArchiveEvidenceDirectory "package-tree\fs2-0.4.3"
if (-not (Test-Path -LiteralPath $tree -PathType Container)) { throw "Extracted fs2 package tree is missing." }
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$upstreamFilesRoot = Join-Path $OutputDirectory "upstream-files"
$upstreamContextRoot = Join-Path $OutputDirectory "upstream-context"
New-Item -ItemType Directory -Path $upstreamFilesRoot,$upstreamContextRoot -Force | Out-Null
$crosswalk = [System.Collections.Generic.List[object]]::new()
$source = [System.Collections.Generic.List[object]]::new()
$identity = @([pscustomobject]@{
    Repository=$repo
    Commit=$sourceCommit
    PackagePathInRepository=$packagePath
    CargoVcsMetadataPresentInArchive="False"
    IdentityBasis=$sourceCommitBasis
    AcceptanceRule="All non-generated files from the published crate must match this immutable Git tree by size, SHA-256 and Git blob SHA-1."
})

try {
    foreach ($fileRow in $packageRows) {
        $relative = ([string]$fileRow.RelativePath).Replace("\","/").Trim("/")
        if ([string]::IsNullOrWhiteSpace($relative) -or $relative.StartsWith("/") -or
            $relative -match '(^|/)\.\.?(/|$)' -or $relative.Contains(":")) {
            throw "Unsafe archive-relative fs2 source path: '$relative'."
        }
        if ($relative -in @("Cargo.toml","Cargo.lock",".cargo_vcs_info.json")) {
            $crosswalk.Add([pscustomobject]@{
                ArchivePath=$relative;UpstreamPath="";Commit=$sourceCommit;Role=$fileRow.Role
                ArchiveSizeBytes=[int64]$fileRow.SizeBytes;ArchiveSha256=$fileRow.Sha256
                SourceSizeBytes="";SourceSha256="";ExpectedGitBlobSha1="";ActualGitBlobSha1=""
                SourceCommitEvidenceBasis=$sourceCommitBasis
                Result="GENERATED_PACKAGE_METADATA"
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
            throw "Published fs2 archive member '$relative' does not match immutable upstream candidate '$upstreamPath' at $sourceCommit."
        }
        if ($record.ExpectedGitBlobSha1 -cne $record.ActualGitBlobSha1) {
            throw "Git blob identity mismatch for fs2 upstream path '$upstreamPath'."
        }
        $crosswalk.Add([pscustomobject]@{
            ArchivePath=$relative;UpstreamPath=$upstreamPath;Commit=$sourceCommit;Role=$fileRow.Role
            ArchiveSizeBytes=$archiveSize;ArchiveSha256=$archiveSha
            SourceSizeBytes=$record.SizeBytes;SourceSha256=$record.Sha256
            ExpectedGitBlobSha1=$record.ExpectedGitBlobSha1;ActualGitBlobSha1=$record.ActualGitBlobSha1
            SourceCommitEvidenceBasis=$sourceCommitBasis
            Result="True"
        })
        $source.Add([pscustomobject]@{
            Repository=$repo;Commit=$sourceCommit;SourcePath=$upstreamPath;SizeBytes=$record.SizeBytes
            Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl=$record.RawUrl
            SourceCommitEvidenceBasis=$sourceCommitBasis
            EvidenceRole=if ($relative -in @("LICENSE-APACHE","LICENSE-MIT")) { "PACKAGE_LICENSE_TEXT" } elseif ($relative -ceq "Cargo.toml.orig") { "PUBLISHED_SOURCE_PACKAGE_MANIFEST" } else { "PUBLISHED_PACKAGE_SOURCE" }
        })
    }
    $generatedCount = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA").Count
    $sourceCount = @($crosswalk | Where-Object Result -ceq "True").Count
    if ($sourceCount -ne ($packageRows.Count - $generatedCount) -or $sourceCount -ne 10) {
        throw "Expected ten exact published fs2 source-file matches; found $sourceCount true source rows across $($packageRows.Count) archive members."
    }
    $licenseRows = @($crosswalk | Where-Object { $_.ArchivePath -in @("LICENSE-APACHE","LICENSE-MIT") -and $_.Result -ceq "True" })
    $apacheRows = @($licenseRows | Where-Object ArchivePath -ceq "LICENSE-APACHE")
    $mitRows = @($licenseRows | Where-Object ArchivePath -ceq "LICENSE-MIT")
    if ($apacheRows.Count -ne 1 -or $mitRows.Count -ne 1) { throw "Both package-local fs2 license files must appear exactly once and match pinned source." }

    $probeNames = @("LICENSE-APACHE","LICENSE-MIT","LICENSE","LICENSE.txt","COPYING","NOTICE","AUTHORS","README.md","Cargo.toml")
    $probes = [System.Collections.Generic.List[object]]::new()
    foreach ($path in $probeNames) {
        $upstreamPath = $path
        $destination = Join-Path $upstreamContextRoot $path
        try {
            $record = Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $upstreamPath -Destination $destination
            $probes.Add([pscustomobject]@{
                Scope="REPOSITORY_AND_PACKAGE_ROOT";Path=$upstreamPath;Exists="True";SizeBytes=$record.SizeBytes
                Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination
                SourceCommitEvidenceBasis=$sourceCommitBasis
            })
            $source.Add([pscustomobject]@{
                Repository=$repo;Commit=$sourceCommit;SourcePath=$upstreamPath;SizeBytes=$record.SizeBytes
                Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl=$record.RawUrl
                SourceCommitEvidenceBasis=$sourceCommitBasis
                EvidenceRole="UPSTREAM_LICENSE_OR_PACKAGE_CONTEXT"
            })
        }
        catch {
            if ($_.Exception.Message -match 'Pinned upstream Git tree has no regular blob for') {
                $probes.Add([pscustomobject]@{
                    Scope="REPOSITORY_AND_PACKAGE_ROOT";Path=$upstreamPath;Exists="False";SizeBytes="";Sha256=""
                    GitBlobSha1="";EvidencePath="";SourceCommitEvidenceBasis=$sourceCommitBasis
                })
            }
            else { throw }
        }
    }
    $probes | Export-Csv -LiteralPath (Join-Path $OutputDirectory "fs2-source-license-probes.csv") -NoTypeInformation -Encoding UTF8
}
finally {
    Clear-PinnedGitSourceStores
}

if (@($crosswalk | Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -ne 0) {
    throw "fs2 published source crosswalk contains an invalid result."
}
$identity | Export-Csv -LiteralPath (Join-Path $OutputDirectory "fs2-source-identity.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "fs2-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$source | Export-Csv -LiteralPath (Join-Path $OutputDirectory "fs2-all-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "fs2-source-evidence-sha256.csv"
$manifest = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $manifest.Add([pscustomobject]@{RelativePath=$relative;SizeBytes=[int64]$file.Length;Sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()})
}
$manifest | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] All ten published fs2 source members crosswalk to danburkert/fs2-rs@$sourceCommit by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] Source commit is established by the upstream v0.4.3 version commit plus a complete published-file Git blob crosswalk; the archive contains no Cargo VCS metadata."
Write-Host "[PASS] Both package-local LICENSE-APACHE and LICENSE-MIT texts are preserved as evidence; the raw slash expression remains unresolved."
