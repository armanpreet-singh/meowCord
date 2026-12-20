[CmdletBinding()]
param([string]$ArchiveEvidenceDirectory,[string]$OutputDirectory)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) { throw "ArchiveEvidenceDirectory is required." }
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) { $OutputDirectory=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-unicode_vo-0.1.0-source-"+(Get-Date -Format "yyyyMMdd-HHmmss")) }
$ArchiveEvidenceDirectory=[System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory=[System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv=Join-Path $ArchiveEvidenceDirectory "unicode_vo-crate-archive.csv"
$packageCsv=Join-Path $ArchiveEvidenceDirectory "unicode_vo-package-files.csv"
$lockCsv=Join-Path $ArchiveEvidenceDirectory "unicode_vo-lock-verification.csv"
foreach ($required in @($archiveCsv,$packageCsv,$lockCsv)) { if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required unicode_vo archive evidence is missing: $required" } }
$archiveRows=@(Import-Csv -LiteralPath $archiveCsv)
$packageRows=@(Import-Csv -LiteralPath $packageCsv)
$lockRows=@(Import-Csv -LiteralPath $lockCsv)
if ($archiveRows.Count -ne 1 -or $packageRows.Count -eq 0 -or $lockRows.Count -ne 1) { throw "unicode_vo archive evidence must contain one archive row, one lockfile verification and a non-empty package inventory." }
$archive=$archiveRows[0]
if ($archive.Package -cne "unicode-vo" -or $archive.Version -cne "0.1.0" -or
    $archive.CargoLockSha256 -cne "b1d386ff53b415b7fe27b50bb44679e2cc4660272694b7b6f3326d8480823a94" -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or $archive.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or $archive.SourceRepository -cne "RazrFalcon/unicode-vo" -or
    $archive.CargoVcsMetadataPresent -cne "True" -or $archive.LicenseNoticeCandidateCount -cne "2" -or
    $archive.LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $lockRows[0].Project -cne "slint-tokio" -or $lockRows[0].CargoLockSha256 -cne $archive.CargoLockSha256 -or
    $lockRows[0].ArchiveChecksumMatchesCargoLock -cne "True") {
    throw "unicode_vo archive identity, checksum, raw license or lockfile assertions failed."
}
$repo=[string]$archive.SourceRepository
$sourceCommit=[string]$archive.VcsCommit
if ($sourceCommit -notmatch '^[0-9a-f]{40}$') { throw "unicode_vo archive does not contain a valid immutable Cargo VCS commit." }
$packagePath=[string]$archive.VcsPathInRepository
if (-not [string]::IsNullOrWhiteSpace($packagePath)) {
    $packagePath=$packagePath.Replace("\","/").Trim("/")
    if ($packagePath -match '(^|/)\.\.?(/|$)' -or $packagePath.StartsWith("/") -or $packagePath.Contains(":")) { throw "Unsafe unicode_vo package path in pinned upstream repository." }
}
$sourceCommitBasis="CARGO_VCS_METADATA_COMMIT_CORROBORATED_BY_COMPLETE_PUBLISHED_FILE_GIT_BLOB_CROSSWALK"
$tree=Join-Path $ArchiveEvidenceDirectory "package-tree\unicode-vo-0.1.0"
if (-not (Test-Path -LiteralPath $tree -PathType Container)) { throw "Extracted unicode_vo package tree is missing." }
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$upstreamFilesRoot=Join-Path $OutputDirectory "upstream-files"
$upstreamContextRoot=Join-Path $OutputDirectory "upstream-context"
New-Item -ItemType Directory -Path $upstreamFilesRoot,$upstreamContextRoot -Force | Out-Null
$crosswalk=[System.Collections.Generic.List[object]]::new()
$source=[System.Collections.Generic.List[object]]::new()
$identity=@([pscustomobject]@{
    Repository=$repo;Commit=$sourceCommit;PackagePathInRepository=$packagePath;CargoVcsMetadataPresentInArchive="True"
    SourceTag="NOT_ASSERTED";SourceTagSignatureStatus="NOT_ASSESSED";IdentityBasis=$sourceCommitBasis
    AcceptanceRule="Every non-generated published member must match the immutable Git tree by byte size, SHA-256 and Git blob SHA-1."
})
try {
    foreach ($fileRow in $packageRows) {
        $relative=([string]$fileRow.RelativePath).Replace("\","/").Trim("/")
        if ([string]::IsNullOrWhiteSpace($relative) -or $relative.StartsWith("/") -or $relative -match '(^|/)\.\.?(/|$)' -or $relative.Contains(":")) {
            throw "Unsafe archive-relative unicode_vo source path: '$relative'."
        }
        if ($relative -in @("Cargo.toml","Cargo.lock",".cargo_vcs_info.json")) {
            $crosswalk.Add([pscustomobject]@{
                ArchivePath=$relative;UpstreamPath="";Commit=$sourceCommit;Role=$fileRow.Role
                ArchiveSizeBytes=[int64]$fileRow.SizeBytes;ArchiveSha256=$fileRow.Sha256
                SourceSizeBytes="";SourceSha256="";ExpectedGitBlobSha1="";ActualGitBlobSha1=""
                SourceCommitEvidenceBasis=$sourceCommitBasis;Result="GENERATED_PACKAGE_METADATA"
            })
            continue
        }
        $sourceRelative=if ($relative -ceq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
        $upstreamPath=if ([string]::IsNullOrWhiteSpace($packagePath)) { $sourceRelative } else { "$packagePath/$sourceRelative" }
        $archiveFile=Join-Path $tree ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        if (-not (Test-Path -LiteralPath $archiveFile -PathType Leaf)) { throw "Archive package member is missing: $relative" }
        $destination=Join-Path $upstreamFilesRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        $record=Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $upstreamPath -Destination $destination
        $archiveSha=(Get-FileHash -LiteralPath $archiveFile -Algorithm SHA256).Hash.ToLowerInvariant()
        $archiveSize=[int64](Get-Item -LiteralPath $archiveFile).Length
        if ($archiveSha -cne $record.Sha256 -or $archiveSize -ne [int64]$record.SizeBytes) { throw "Published unicode-vo archive member '$relative' does not match pinned upstream candidate '$upstreamPath' at $sourceCommit." }
        if ($record.ExpectedGitBlobSha1 -cne $record.ActualGitBlobSha1) { throw "Git blob identity mismatch for unicode_vo upstream path '$upstreamPath'." }
        $crosswalk.Add([pscustomobject]@{
            ArchivePath=$relative;UpstreamPath=$upstreamPath;Commit=$sourceCommit;Role=$fileRow.Role
            ArchiveSizeBytes=$archiveSize;ArchiveSha256=$archiveSha;SourceSizeBytes=$record.SizeBytes;SourceSha256=$record.Sha256
            ExpectedGitBlobSha1=$record.ExpectedGitBlobSha1;ActualGitBlobSha1=$record.ActualGitBlobSha1
            SourceCommitEvidenceBasis=$sourceCommitBasis;Result="True"
        })
        $source.Add([pscustomobject]@{
            Repository=$repo;Commit=$sourceCommit;SourcePath=$upstreamPath;SizeBytes=$record.SizeBytes
            Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl=$record.RawUrl
            SourceCommitEvidenceBasis=$sourceCommitBasis
            EvidenceRole=if ($relative -in @("LICENSE-APACHE","LICENSE-MIT")) { "PACKAGE_LICENSE_TEXT" } elseif ($relative -ceq "Cargo.toml.orig") { "PUBLISHED_SOURCE_PACKAGE_MANIFEST" } else { "PUBLISHED_PACKAGE_SOURCE" }
        })
    }
    $generatedCount=@($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA").Count
    $sourceCount=@($crosswalk | Where-Object Result -ceq "True").Count
    if ($sourceCount -ne ($crosswalk.Count-$generatedCount) -or $sourceCount -eq 0) { throw "Not every non-generated unicode_vo published member matched the pinned Git tree." }
    $licenseRows=@($crosswalk | Where-Object { $_.ArchivePath -in @("LICENSE-APACHE","LICENSE-MIT") -and $_.Result -ceq "True" })
    if ($licenseRows.Count -ne 2 -or @($licenseRows | Select-Object -ExpandProperty ArchivePath -Unique).Count -ne 2) { throw "Both unicode_vo package-local license candidates must match pinned source." }

    $probeNames=@("LICENSE","LICENSE-APACHE","LICENSE-MIT","LICENSE.txt","COPYING","NOTICE","AUTHORS","README.md","Cargo.toml")
    $probes=[System.Collections.Generic.List[object]]::new()
    foreach ($path in $probeNames) {
        $upstreamPath=if ([string]::IsNullOrWhiteSpace($packagePath)) { $path } else { "$packagePath/$path" }
        $destination=Join-Path $upstreamContextRoot $path
        try {
            $record=Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $upstreamPath -Destination $destination
            $probes.Add([pscustomobject]@{Scope="PINNED_PACKAGE_PATH";Path=$upstreamPath;Exists="True";SizeBytes=$record.SizeBytes;Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;SourceCommitEvidenceBasis=$sourceCommitBasis})
            $source.Add([pscustomobject]@{
                Repository=$repo;Commit=$sourceCommit;SourcePath=$upstreamPath;SizeBytes=$record.SizeBytes
                Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl=$record.RawUrl
                SourceCommitEvidenceBasis=$sourceCommitBasis;EvidenceRole="UPSTREAM_LICENSE_OR_PACKAGE_CONTEXT"
            })
        }
        catch {
            if ($_.Exception.Message -match 'Pinned upstream Git tree has no regular blob for') {
                $probes.Add([pscustomobject]@{Scope="PINNED_PACKAGE_PATH";Path=$upstreamPath;Exists="False";SizeBytes="";Sha256="";GitBlobSha1="";EvidencePath="";SourceCommitEvidenceBasis=$sourceCommitBasis})
            } else { throw }
        }
    }
    $probes | Export-Csv -LiteralPath (Join-Path $OutputDirectory "unicode_vo-source-license-probes.csv") -NoTypeInformation -Encoding UTF8
}
finally { Clear-PinnedGitSourceStores }
if (@($crosswalk | Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -ne 0) { throw "unicode_vo source crosswalk contains an invalid result." }
$identity | Export-Csv -LiteralPath (Join-Path $OutputDirectory "unicode_vo-source-identity.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "unicode_vo-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$source | Export-Csv -LiteralPath (Join-Path $OutputDirectory "unicode_vo-all-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$manifestPath=Join-Path $OutputDirectory "unicode_vo-source-evidence-sha256.csv"
$manifest=[System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative=$file.FullName.Substring($OutputDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $manifest.Add([pscustomobject]@{RelativePath=$relative;SizeBytes=[int64]$file.Length;Sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()})
}
$manifest | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] All original published unicode_vo source members crosswalk to the Cargo-pinned immutable source commit by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] Both package-local Apache-2.0 and MIT license texts match the pinned source; raw Cargo metadata remains unchanged."
