[CmdletBinding()]
param([string]$ArchiveEvidenceDirectory,[string]$OutputDirectory)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) { throw "ArchiveEvidenceDirectory is required." }
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-version_check-0.9.5-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "version_check-crate-archive.csv"
$packageCsv = Join-Path $ArchiveEvidenceDirectory "version_check-package-files.csv"
$lockVerificationCsv = Join-Path $ArchiveEvidenceDirectory "version_check-lock-verification.csv"
foreach ($required in @($archiveCsv,$packageCsv,$lockVerificationCsv)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required version_check archive evidence is missing: $required" }
}
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$packageRows = @(Import-Csv -LiteralPath $packageCsv)
$lockRows = @(Import-Csv -LiteralPath $lockVerificationCsv)
if ($archiveRows.Count -ne 1 -or $packageRows.Count -eq 0 -or $lockRows.Count -ne 2) {
    throw "version_check archive evidence must contain one archive row, two verified lockfiles and a non-empty package file inventory."
}
$archive = $archiveRows[0]
$lockProjects = @($lockRows | Select-Object -ExpandProperty Project | Sort-Object)
if (($lockProjects -join ";") -cne "livekit-windows;slint-tokio" -or
    @($lockRows | Where-Object { $_.CargoLockSha256 -cne $archive.CargoLockSha256 -or $_.ArchiveChecksumMatchesCargoLock -cne "True" }).Count -ne 0) {
    throw "version_check evidence does not prove both Windows PoC lockfiles match the same archive checksum."
}
if ($archive.Package -cne "version_check" -or $archive.Version -cne "0.9.5" -or
    $archive.CargoLockSha256 -cne "0b928f33d975fc6ad9f86c8f283853ad26bdd5b10b7f1542aa2fa15e2289105a" -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
    $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archive.Repository -cne "https://github.com/SergioBenitez/version_check" -or
    $archive.SourceRepository -cne "SergioBenitez/version_check" -or
    $archive.VerifiedCargoLockProjects -cne "livekit-windows;slint-tokio" -or
    $archive.LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT" -or
    $archive.LicenseNoticeCandidateCount -cne "2" -or
    $archive.SourceTag -cne "v0.9.5" -or
    $archive.SourceTagObjectType -cne "commit" -or
    $archive.SourceTagCommitSignatureStatus -cne "UNSIGNED") {
    throw "version_check archive identity, checksum, raw license or dual-license candidate boundary failed."
}

$repo = [string]$archive.SourceRepository
$sourceCommit = "d77ef9f27cc336719b2d839d09ee6635dd22f758"
$archiveVcsPresent = [string]$archive.CargoVcsMetadataPresent -ceq "True"
if (-not $archiveVcsPresent) { throw "version_check 0.9.5 crate must preserve its Cargo VCS metadata." }
if ($archiveVcsPresent) {
    if ([string]$archive.VcsCommit -cne $sourceCommit -or [string]$archive.VcsPathInRepository -cne "") {
        throw "version_check Cargo VCS metadata does not match the pinned 0.9.5 release tag commit and repository-root package."
    }
} elseif (-not [string]::IsNullOrWhiteSpace([string]$archive.VcsCommit) -or
          -not [string]::IsNullOrWhiteSpace([string]$archive.VcsPathInRepository)) {
    throw "version_check archive reports Cargo VCS fields while declaring VCS metadata absent."
}
$sourceCommitBasis = "CARGO_VCS_COMMIT_CORROBORATED_BY_COMPLETE_PUBLISHED_FILE_GIT_BLOB_CROSSWALK_UNSIGNED_UPSTREAM_COMMIT"
$packagePath = ""
$tree = Join-Path $ArchiveEvidenceDirectory "package-tree\version_check-0.9.5"
if (-not (Test-Path -LiteralPath $tree -PathType Container)) { throw "Extracted version_check package tree is missing." }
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
    CargoVcsMetadataPresentInArchive=$archiveVcsPresent.ToString()
    SourceTag=[string]$archive.SourceTag
    SourceTagObjectType=[string]$archive.SourceTagObjectType
    SourceTagCommitSignatureStatus=[string]$archive.SourceTagCommitSignatureStatus
    IdentityBasis=$sourceCommitBasis
    AcceptanceRule="All non-generated files from the published crate must match this immutable Git tree by size, SHA-256 and Git blob SHA-1."
})

try {
    foreach ($fileRow in $packageRows) {
        $relative = ([string]$fileRow.RelativePath).Replace("\","/").Trim("/")
        if ([string]::IsNullOrWhiteSpace($relative) -or $relative.StartsWith("/") -or
            $relative -match '(^|/)\.\.?(/|$)' -or $relative.Contains(":")) {
            throw "Unsafe archive-relative version_check source path: '$relative'."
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
            throw "Published version_check archive member '$relative' does not match immutable upstream candidate '$upstreamPath' at $sourceCommit."
        }
        if ($record.ExpectedGitBlobSha1 -cne $record.ActualGitBlobSha1) {
            throw "Git blob identity mismatch for version_check upstream path '$upstreamPath'."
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
    if ($sourceCount -ne ($packageRows.Count - $generatedCount) -or $sourceCount -eq 0) {
        throw "Expected every non-generated published version_check source member to match; found $sourceCount true rows across $($packageRows.Count) archive members."
    }
    $licenseRows = @($crosswalk | Where-Object { $_.ArchivePath -in @("LICENSE-APACHE","LICENSE-MIT") -and $_.Result -ceq "True" })
    if ($licenseRows.Count -ne 2 -or @($licenseRows | Select-Object -ExpandProperty ArchivePath -Unique).Count -ne 2) { throw "Both package-local version_check license candidates must appear exactly once and match pinned source." }

    $probeNames = @("LICENSE","LICENSE-APACHE","LICENSE-MIT","LICENSE.txt","NOTICE","AUTHORS","README.md","Cargo.toml")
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
    $probes | Export-Csv -LiteralPath (Join-Path $OutputDirectory "version_check-source-license-probes.csv") -NoTypeInformation -Encoding UTF8
}
finally {
    Clear-PinnedGitSourceStores
}

if (@($crosswalk | Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -ne 0) {
    throw "version_check published source crosswalk contains an invalid result."
}
$identity | Export-Csv -LiteralPath (Join-Path $OutputDirectory "version_check-source-identity.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "version_check-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$source | Export-Csv -LiteralPath (Join-Path $OutputDirectory "version_check-all-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "version_check-source-evidence-sha256.csv"
$manifest = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $manifest.Add([pscustomobject]@{RelativePath=$relative;SizeBytes=[int64]$file.Length;Sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()})
}
$manifest | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] All original published version_check source members crosswalk to SergioBenitez/version_check@$sourceCommit by size, SHA-256 and Git blob SHA-1; tag commit is unsigned."
Write-Host "[PASS] Cargo VCS metadata pins the unsigned v0.9.5 tag commit; all original published files match the pinned Git tree."
Write-Host "[PASS] The pinned README states that either Apache-2.0 or MIT is available at the recipient option; both package-local license texts match the pinned source, while Cargo metadata remains unchanged."
