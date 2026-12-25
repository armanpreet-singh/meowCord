[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory,
    [string]$GitRemoteUrl
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force

$packageName = "cgl"
$version = "0.3.2"
$repo = "servo/cgl-rs"
$expectedChecksum = "0ced0551234e87afee12411d535648dd89d2e7f34c78b753395567aff3d447ff"
$expectedLicense = "MIT / Apache-2.0"
$expectedCandidates = @("COPYING","LICENSE-APACHE","LICENSE-MIT")
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) { throw "ArchiveEvidenceDirectory is required." }
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-cgl-0.3.2-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
if ([string]::IsNullOrWhiteSpace($GitRemoteUrl)) {
    $GitRemoteUrl = "https://github.com/servo/cgl-rs.git"
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "cgl-crate-archive.csv"
$packageCsv = Join-Path $ArchiveEvidenceDirectory "cgl-package-files.csv"
$lockCsv = Join-Path $ArchiveEvidenceDirectory "cgl-lock-verification.csv"
foreach ($required in @($archiveCsv,$packageCsv,$lockCsv)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required cgl archive evidence missing: $required" }
}
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$packageRows = @(Import-Csv -LiteralPath $packageCsv)
$lockRows = @(Import-Csv -LiteralPath $lockCsv)
if ($archiveRows.Count -ne 1 -or $packageRows.Count -eq 0 -or $lockRows.Count -ne 1 -or $lockRows[0].Project -cne "slint-tokio") {
    throw "cgl archive evidence row counts or lock project are invalid."
}
$archive = $archiveRows[0]
$candidatePaths = @(([string]$archive.LicenseNoticeCandidatePaths -split ";") | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Sort-Object)
if ($archive.Package -cne $packageName -or
    $archive.Version -cne $version -or
    $archive.CargoLockSha256 -cne $expectedChecksum -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.LicenseExpressionOriginal -cne $expectedLicense -or
    $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archive.SourceRepository -cne $repo -or
    $archive.LicenseNoticeCandidateCount -ne "3" -or
    ($candidatePaths -join ";") -cne ($expectedCandidates -join ";") -or
    $lockRows[0].CargoLockSha256 -cne $archive.CargoLockSha256) {
    throw "cgl archive identity, checksum, raw license string or candidate-file boundary failed."
}
$archiveVcsPresent = [string]$archive.CargoVcsMetadataPresent -ceq "True"
$sourceCommit = ""
$packagePath = ""
$releaseTag = ""
$sourceIdentityMethod = ""
if ($archiveVcsPresent) {
    $sourceCommit = ([string]$archive.VcsCommit).ToLowerInvariant()
    $packagePath = ([string]$archive.VcsPathInRepository).Replace("\","/").Trim("/")
    if ($sourceCommit -notmatch '^[0-9a-f]{40}$') {
        throw "cgl archive claims Cargo VCS metadata but has no valid pinned commit."
    }
    if ($packagePath -match '(^|/)\.\.?(/|$)' -or $packagePath.StartsWith("/") -or $packagePath.Contains(":")) {
        throw "cgl archive Cargo VCS package path is unsafe: '$packagePath'."
    }
    $sourceIdentityMethod = "PUBLISHED_CARGO_VCS_METADATA"
}
else {
    # Cargo releases without embedded VCS metadata may still be tied to an exact
    # upstream version tag. Resolve only tags whose names identify this version;
    # accept the tag candidate only after every published source file crosswalks.
    $git = Get-Command git.exe -ErrorAction SilentlyContinue
    if ($null -eq $git) { $git = Get-Command git -ErrorAction SilentlyContinue }
    if ($null -eq $git) { throw "Git is required to resolve the cgl 0.3.2 release tag." }
    # Include annotated-tag peeled refs. For annotated tags the unpeeled ref
    # points to a tag object, not the commit accepted by the pinned-Git helper.
    $tagOutput = @(& $git.Source ls-remote --tags $GitRemoteUrl 2>&1 | ForEach-Object { $_.ToString() })
    $tagExit = $LASTEXITCODE
    if ($tagExit -ne 0) { throw "Could not list cgl upstream tags from $GitRemoteUrl. $($tagOutput -join ' ')" }
    $tagRows = [System.Collections.Generic.List[object]]::new()
    foreach ($line in $tagOutput) {
        if ($line -match '^([0-9a-fA-F]{40})\s+refs/tags/(?<ref>.+)$') {
            $refCommit = $Matches[1].ToLowerInvariant()
            $ref = [string]$Matches["ref"]
            $peeled = $ref.EndsWith("^{}", [System.StringComparison]::Ordinal)
            $tag = $ref
            if ($peeled) {
                $tag = $ref.Substring(0, $ref.Length - 3)
            }
            if ($tag -in @("0.3.2","v0.3.2")) {
                $tagRows.Add([pscustomobject]@{ Commit=$refCommit; Tag=$tag; Peeled=$peeled })
            }
        }
    }
    $tagCandidates = [System.Collections.Generic.List[object]]::new()
    $tagNames = @($tagRows | Select-Object -ExpandProperty Tag -Unique)
    foreach ($tagName in $tagNames) {
        $tagForName = @($tagRows | Where-Object { $_.Tag -ceq $tagName })
        $peeledRows = @($tagForName | Where-Object { $_.Peeled })
        $baseRows = @($tagForName | Where-Object { -not $_.Peeled })
        if ($peeledRows.Count -gt 1 -or $baseRows.Count -gt 1) {
            throw "Upstream cgl version tag '$tagName' has ambiguous Git refs."
        }
        $selected = $null
        if ($peeledRows.Count -eq 1) {
            $selected = $peeledRows[0]
        }
        elseif ($baseRows.Count -eq 1) {
            $selected = $baseRows[0]
        }
        if ($null -ne $selected) {
            $tagCandidates.Add([pscustomobject]@{ Commit=$selected.Commit; Tag=$tagName })
        }
    }
    $uniqueCommits = @($tagCandidates | Select-Object -ExpandProperty Commit -Unique)
    if ($uniqueCommits.Count -ne 1) {
        throw "Expected one unique upstream tag commit identifying cgl 0.3.2; found $($uniqueCommits.Count). Refusing to guess a source revision."
    }
    $sourceCommit = [string]$uniqueCommits[0]
    $releaseTag = (@($tagCandidates | Where-Object { $_.Commit -ceq $sourceCommit } | Select-Object -ExpandProperty Tag -Unique) -join ";")
    $sourceIdentityMethod = "VERSION_TAG_CANDIDATE_VALIDATED_BY_COMPLETE_PUBLISHED_FILE_CROSSWALK"
}

$tree = Join-Path $ArchiveEvidenceDirectory "package-tree\cgl-0.3.2"
if (-not (Test-Path -LiteralPath $tree -PathType Container)) { throw "Extracted cgl package tree is missing." }
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$upstreamFilesRoot = Join-Path $OutputDirectory "upstream-files"
$upstreamContextRoot = Join-Path $OutputDirectory "upstream-context"
New-Item -ItemType Directory -Path $upstreamFilesRoot,$upstreamContextRoot -Force | Out-Null
$crosswalk = [System.Collections.Generic.List[object]]::new()
$source = [System.Collections.Generic.List[object]]::new()
$identity = [pscustomobject]@{
    Repository=$repo
    Commit=$sourceCommit
    ReleaseTag=$releaseTag
    PackagePathInRepository=$packagePath
    CargoVcsMetadataPresentInArchive=$archiveVcsPresent.ToString()
    IdentityBasis=$sourceIdentityMethod
    SourceIdentityMethod="Published Cargo VCS metadata when present; otherwise exact 0.3.2 version tag candidate, accepted only after full source crosswalk."
    AcceptanceRule="Every non-generated published package member must match the immutable Git tree by byte size, SHA-256 and Git blob SHA-1."
}
try {
    $hasOriginalManifest = @($packageRows | Where-Object RelativePath -ceq "Cargo.toml.orig").Count -eq 1
    foreach ($fileRow in $packageRows) {
        $relative = ([string]$fileRow.RelativePath).Replace("\","/").Trim("/")
        if ([string]::IsNullOrWhiteSpace($relative) -or $relative.StartsWith("/") -or
            $relative -match '(^|/)\.\.?(/|$)' -or $relative.Contains(":")) {
            throw "Unsafe archive-relative cgl source path: '$relative'."
        }
        if ($relative -in @("Cargo.lock",".cargo_vcs_info.json") -or ($relative -ceq "Cargo.toml" -and $hasOriginalManifest)) {
            $crosswalk.Add([pscustomobject]@{
                ArchivePath=$relative;UpstreamPath="";Commit=$sourceCommit;Role=$fileRow.Role
                ArchiveSizeBytes=[int64]$fileRow.SizeBytes;ArchiveSha256=$fileRow.Sha256
                SourceSizeBytes="";SourceSha256="";ExpectedGitBlobSha1="";ActualGitBlobSha1=""
                SourceCommitEvidenceBasis=$sourceIdentityMethod;Result="GENERATED_PACKAGE_METADATA"
            })
            continue
        }
        $sourceRelative = if ($relative -ceq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
        $upstreamPath = if ([string]::IsNullOrWhiteSpace($packagePath)) { $sourceRelative } else { "$packagePath/$sourceRelative" }
        $archiveFile = Join-Path $tree ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        if (-not (Test-Path -LiteralPath $archiveFile -PathType Leaf)) { throw "Archive package member is missing: $relative" }
        $destination = Join-Path $upstreamFilesRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        $record = Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $upstreamPath -Destination $destination -GitRemoteUrl $GitRemoteUrl
        $archiveSha = (Get-FileHash -LiteralPath $archiveFile -Algorithm SHA256).Hash.ToLowerInvariant()
        $archiveSize = [int64](Get-Item -LiteralPath $archiveFile).Length
        if ($archiveSha -cne $record.Sha256 -or $archiveSize -ne [int64]$record.SizeBytes) {
            throw "Published cgl archive member '$relative' does not match pinned upstream '$upstreamPath' at $sourceCommit."
        }
        if ($record.ExpectedGitBlobSha1 -cne $record.ActualGitBlobSha1) {
            throw "Git blob identity mismatch for cgl upstream path '$upstreamPath'."
        }
        $crosswalk.Add([pscustomobject]@{
            ArchivePath=$relative;UpstreamPath=$upstreamPath;Commit=$sourceCommit;Role=$fileRow.Role
            ArchiveSizeBytes=$archiveSize;ArchiveSha256=$archiveSha
            SourceSizeBytes=$record.SizeBytes;SourceSha256=$record.Sha256
            ExpectedGitBlobSha1=$record.ExpectedGitBlobSha1;ActualGitBlobSha1=$record.ActualGitBlobSha1
            SourceCommitEvidenceBasis=$sourceIdentityMethod;Result="True"
        })
        $evidenceRole = "PUBLISHED_PACKAGE_SOURCE"
        if ($relative -in $expectedCandidates) {
            if ($relative -ceq "COPYING") { $evidenceRole = "PACKAGE_LICENSE_AND_NOTICE_CONTEXT" }
            else { $evidenceRole = "PACKAGE_LICENSE_TEXT_CANDIDATE" }
        }
        elseif ($relative -ceq "Cargo.toml.orig") { $evidenceRole = "PUBLISHED_SOURCE_PACKAGE_MANIFEST" }
        $source.Add([pscustomobject]@{
            Repository=$repo;Commit=$sourceCommit;SourcePath=$upstreamPath;SizeBytes=$record.SizeBytes
            Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl=$record.RawUrl
            SourceCommitEvidenceBasis=$sourceIdentityMethod;EvidenceRole=$evidenceRole
        })
    }
    $generatedCount = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA").Count
    $sourceCount = @($crosswalk | Where-Object Result -ceq "True").Count
    if ($sourceCount -ne ($packageRows.Count - $generatedCount) -or $sourceCount -eq 0) {
        throw "Every original published cgl package file must match the pinned Git tree; found $sourceCount matches across $($packageRows.Count) archive members."
    }
    foreach ($candidate in $expectedCandidates) {
        $matches = @($crosswalk | Where-Object { $_.ArchivePath -ceq $candidate -and $_.Result -ceq "True" })
        if ($matches.Count -ne 1) { throw "Package candidate $candidate must match pinned source exactly once." }
    }

    $probeNames = @("COPYING","LICENSE-APACHE","LICENSE-MIT","LICENSE.md","LICENSE","LICENSE.txt","LICENCE-APACHE","LICENCE-MIT","NOTICE","AUTHORS","README.md","Cargo.toml")
    $probes = [System.Collections.Generic.List[object]]::new()
    foreach ($path in $probeNames) {
        $destination = Join-Path $upstreamContextRoot $path
        try {
            $record = Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $path -Destination $destination -GitRemoteUrl $GitRemoteUrl
            $probes.Add([pscustomobject]@{
                Scope="UPSTREAM_REPOSITORY_ROOT";Path=$path;Exists="True";SizeBytes=$record.SizeBytes
                Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination
                SourceCommitEvidenceBasis=$sourceIdentityMethod
            })
            if (-not @($source | Where-Object { $_.SourcePath -ceq $path }).Count) {
                $source.Add([pscustomobject]@{
                    Repository=$repo;Commit=$sourceCommit;SourcePath=$path;SizeBytes=$record.SizeBytes
                    Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl=$record.RawUrl
                    SourceCommitEvidenceBasis=$sourceIdentityMethod;EvidenceRole="UPSTREAM_LICENSE_OR_PACKAGE_CONTEXT"
                })
            }
        }
        catch {
            if ($_.Exception.Message -match 'Pinned upstream Git tree has no regular blob for') {
                $probes.Add([pscustomobject]@{
                    Scope="UPSTREAM_REPOSITORY_ROOT";Path=$path;Exists="False";SizeBytes="";Sha256=""
                    GitBlobSha1="";EvidencePath="";SourceCommitEvidenceBasis=$sourceIdentityMethod
                })
            }
            else { throw }
        }
    }
    $probes | Export-Csv -LiteralPath (Join-Path $OutputDirectory "cgl-source-license-probes.csv") -NoTypeInformation -Encoding UTF8
}
finally {
    Clear-PinnedGitSourceStores
}
if (@($crosswalk | Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -ne 0) {
    throw "cgl published source crosswalk contains an invalid result."
}
$identity | Export-Csv -LiteralPath (Join-Path $OutputDirectory "cgl-source-identity.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "cgl-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$source | Export-Csv -LiteralPath (Join-Path $OutputDirectory "cgl-all-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "cgl-source-evidence-sha256.csv"
$manifest = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $manifest.Add([pscustomobject]@{RelativePath=$relative;SizeBytes=[int64]$file.Length;Sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()})
}
$manifest | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Every original published cgl 0.3.2 package file matches servo/cgl-rs@$sourceCommit by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] COPYING, LICENSE-APACHE and LICENSE-MIT are preserved as separate package-local evidence candidates."
Write-Host "[PASS] The original MIT / Apache-2.0 expression remains unresolved; source evidence is not a license conclusion."
) {
            $refCommit = $Matches[1].ToLowerInvariant()
            $ref = [string]$Matches["ref"]
            $peeled = $ref.EndsWith("^{}", [System.StringComparison]::Ordinal)
            $tag = if ($peeled) { $ref.Substring(0, $ref.Length - 3) } else { $ref }
            if ($tag -match '(^|[-_/])v?0\.3\.2
    $sourceIdentityMethod = "VERSION_TAG_CANDIDATE_VALIDATED_BY_COMPLETE_PUBLISHED_FILE_CROSSWALK"
}

$tree = Join-Path $ArchiveEvidenceDirectory "package-tree\cgl-0.3.2"
if (-not (Test-Path -LiteralPath $tree -PathType Container)) { throw "Extracted cgl package tree is missing." }
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$upstreamFilesRoot = Join-Path $OutputDirectory "upstream-files"
$upstreamContextRoot = Join-Path $OutputDirectory "upstream-context"
New-Item -ItemType Directory -Path $upstreamFilesRoot,$upstreamContextRoot -Force | Out-Null
$crosswalk = [System.Collections.Generic.List[object]]::new()
$source = [System.Collections.Generic.List[object]]::new()
$identity = [pscustomobject]@{
    Repository=$repo
    Commit=$sourceCommit
    ReleaseTag=$releaseTag
    PackagePathInRepository=$packagePath
    CargoVcsMetadataPresentInArchive=$archiveVcsPresent.ToString()
    IdentityBasis=$sourceIdentityMethod
    SourceIdentityMethod="Published Cargo VCS metadata when present; otherwise exact 0.3.2 version tag candidate, accepted only after full source crosswalk."
    AcceptanceRule="Every non-generated published package member must match the immutable Git tree by byte size, SHA-256 and Git blob SHA-1."
}
try {
    $hasOriginalManifest = @($packageRows | Where-Object RelativePath -ceq "Cargo.toml.orig").Count -eq 1
    foreach ($fileRow in $packageRows) {
        $relative = ([string]$fileRow.RelativePath).Replace("\","/").Trim("/")
        if ([string]::IsNullOrWhiteSpace($relative) -or $relative.StartsWith("/") -or
            $relative -match '(^|/)\.\.?(/|$)' -or $relative.Contains(":")) {
            throw "Unsafe archive-relative cgl source path: '$relative'."
        }
        if ($relative -in @("Cargo.lock",".cargo_vcs_info.json") -or ($relative -ceq "Cargo.toml" -and $hasOriginalManifest)) {
            $crosswalk.Add([pscustomobject]@{
                ArchivePath=$relative;UpstreamPath="";Commit=$sourceCommit;Role=$fileRow.Role
                ArchiveSizeBytes=[int64]$fileRow.SizeBytes;ArchiveSha256=$fileRow.Sha256
                SourceSizeBytes="";SourceSha256="";ExpectedGitBlobSha1="";ActualGitBlobSha1=""
                SourceCommitEvidenceBasis=$sourceIdentityMethod;Result="GENERATED_PACKAGE_METADATA"
            })
            continue
        }
        $sourceRelative = if ($relative -ceq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
        $upstreamPath = if ([string]::IsNullOrWhiteSpace($packagePath)) { $sourceRelative } else { "$packagePath/$sourceRelative" }
        $archiveFile = Join-Path $tree ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        if (-not (Test-Path -LiteralPath $archiveFile -PathType Leaf)) { throw "Archive package member is missing: $relative" }
        $destination = Join-Path $upstreamFilesRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        $record = Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $upstreamPath -Destination $destination -GitRemoteUrl $GitRemoteUrl
        $archiveSha = (Get-FileHash -LiteralPath $archiveFile -Algorithm SHA256).Hash.ToLowerInvariant()
        $archiveSize = [int64](Get-Item -LiteralPath $archiveFile).Length
        if ($archiveSha -cne $record.Sha256 -or $archiveSize -ne [int64]$record.SizeBytes) {
            throw "Published cgl archive member '$relative' does not match pinned upstream '$upstreamPath' at $sourceCommit."
        }
        if ($record.ExpectedGitBlobSha1 -cne $record.ActualGitBlobSha1) {
            throw "Git blob identity mismatch for cgl upstream path '$upstreamPath'."
        }
        $crosswalk.Add([pscustomobject]@{
            ArchivePath=$relative;UpstreamPath=$upstreamPath;Commit=$sourceCommit;Role=$fileRow.Role
            ArchiveSizeBytes=$archiveSize;ArchiveSha256=$archiveSha
            SourceSizeBytes=$record.SizeBytes;SourceSha256=$record.Sha256
            ExpectedGitBlobSha1=$record.ExpectedGitBlobSha1;ActualGitBlobSha1=$record.ActualGitBlobSha1
            SourceCommitEvidenceBasis=$sourceIdentityMethod;Result="True"
        })
        $evidenceRole = "PUBLISHED_PACKAGE_SOURCE"
        if ($relative -in $expectedCandidates) {
            if ($relative -ceq "COPYING") { $evidenceRole = "PACKAGE_LICENSE_AND_NOTICE_CONTEXT" }
            else { $evidenceRole = "PACKAGE_LICENSE_TEXT_CANDIDATE" }
        }
        elseif ($relative -ceq "Cargo.toml.orig") { $evidenceRole = "PUBLISHED_SOURCE_PACKAGE_MANIFEST" }
        $source.Add([pscustomobject]@{
            Repository=$repo;Commit=$sourceCommit;SourcePath=$upstreamPath;SizeBytes=$record.SizeBytes
            Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl=$record.RawUrl
            SourceCommitEvidenceBasis=$sourceIdentityMethod;EvidenceRole=$evidenceRole
        })
    }
    $generatedCount = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA").Count
    $sourceCount = @($crosswalk | Where-Object Result -ceq "True").Count
    if ($sourceCount -ne ($packageRows.Count - $generatedCount) -or $sourceCount -eq 0) {
        throw "Every original published cgl package file must match the pinned Git tree; found $sourceCount matches across $($packageRows.Count) archive members."
    }
    foreach ($candidate in $expectedCandidates) {
        $matches = @($crosswalk | Where-Object { $_.ArchivePath -ceq $candidate -and $_.Result -ceq "True" })
        if ($matches.Count -ne 1) { throw "Package candidate $candidate must match pinned source exactly once." }
    }

    $probeNames = @("COPYING","LICENSE-APACHE","LICENSE-MIT","LICENSE.md","LICENSE","LICENSE.txt","LICENCE-APACHE","LICENCE-MIT","NOTICE","AUTHORS","README.md","Cargo.toml")
    $probes = [System.Collections.Generic.List[object]]::new()
    foreach ($path in $probeNames) {
        $destination = Join-Path $upstreamContextRoot $path
        try {
            $record = Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $path -Destination $destination -GitRemoteUrl $GitRemoteUrl
            $probes.Add([pscustomobject]@{
                Scope="UPSTREAM_REPOSITORY_ROOT";Path=$path;Exists="True";SizeBytes=$record.SizeBytes
                Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination
                SourceCommitEvidenceBasis=$sourceIdentityMethod
            })
            if (-not @($source | Where-Object { $_.SourcePath -ceq $path }).Count) {
                $source.Add([pscustomobject]@{
                    Repository=$repo;Commit=$sourceCommit;SourcePath=$path;SizeBytes=$record.SizeBytes
                    Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl=$record.RawUrl
                    SourceCommitEvidenceBasis=$sourceIdentityMethod;EvidenceRole="UPSTREAM_LICENSE_OR_PACKAGE_CONTEXT"
                })
            }
        }
        catch {
            if ($_.Exception.Message -match 'Pinned upstream Git tree has no regular blob for') {
                $probes.Add([pscustomobject]@{
                    Scope="UPSTREAM_REPOSITORY_ROOT";Path=$path;Exists="False";SizeBytes="";Sha256=""
                    GitBlobSha1="";EvidencePath="";SourceCommitEvidenceBasis=$sourceIdentityMethod
                })
            }
            else { throw }
        }
    }
    $probes | Export-Csv -LiteralPath (Join-Path $OutputDirectory "cgl-source-license-probes.csv") -NoTypeInformation -Encoding UTF8
}
finally {
    Clear-PinnedGitSourceStores
}
if (@($crosswalk | Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -ne 0) {
    throw "cgl published source crosswalk contains an invalid result."
}
$identity | Export-Csv -LiteralPath (Join-Path $OutputDirectory "cgl-source-identity.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "cgl-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$source | Export-Csv -LiteralPath (Join-Path $OutputDirectory "cgl-all-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "cgl-source-evidence-sha256.csv"
$manifest = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $manifest.Add([pscustomobject]@{RelativePath=$relative;SizeBytes=[int64]$file.Length;Sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()})
}
$manifest | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Every original published cgl 0.3.2 package file matches servo/cgl-rs@$sourceCommit by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] COPYING, LICENSE-APACHE and LICENSE-MIT are preserved as separate package-local evidence candidates."
Write-Host "[PASS] The original MIT / Apache-2.0 expression remains unresolved; source evidence is not a license conclusion."
 -or $tag -in @("0.3.2","v0.3.2")) {
                $tagRows.Add([pscustomobject]@{ Commit=$refCommit; Tag=$tag; Peeled=$peeled })
            }
        }
    }
    $tagCandidates = [System.Collections.Generic.List[object]]::new()
    foreach ($tag in @($tagRows | Select-Object -ExpandProperty Tag -Unique)) {
        $tagForName = @($tagRows | Where-Object Tag -ceq $tag)
        $peeledRows = @($tagForName | Where-Object Peeled)
        $baseRows = @($tagForName | Where-Object { -not $_.Peeled })
        if ($peeledRows.Count -gt 1 -or $baseRows.Count -gt 1) {
            throw "Upstream cgl version tag '$tag' has ambiguous Git refs."
        }
        $selected = if ($peeledRows.Count -eq 1) { $peeledRows[0] } elseif ($baseRows.Count -eq 1) { $baseRows[0] } else { $null }
        if ($null -ne $selected) {
            $tagCandidates.Add([pscustomobject]@{ Commit=$selected.Commit; Tag=$tag })
        }
    }
    $uniqueCommits = @($tagCandidates | Select-Object -ExpandProperty Commit -Unique)
    if ($uniqueCommits.Count -ne 1) {
        throw "Expected one unique upstream tag commit identifying cgl 0.3.2; found $($uniqueCommits.Count). Refusing to guess a source revision."
    }
    $sourceCommit = [string]$uniqueCommits[0]
    $releaseTag = (@($tagCandidates | Where-Object Commit -ceq $sourceCommit | Select-Object -ExpandProperty Tag -Unique) -join ";")
    $sourceIdentityMethod = "VERSION_TAG_CANDIDATE_VALIDATED_BY_COMPLETE_PUBLISHED_FILE_CROSSWALK"
}

$tree = Join-Path $ArchiveEvidenceDirectory "package-tree\cgl-0.3.2"
if (-not (Test-Path -LiteralPath $tree -PathType Container)) { throw "Extracted cgl package tree is missing." }
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$upstreamFilesRoot = Join-Path $OutputDirectory "upstream-files"
$upstreamContextRoot = Join-Path $OutputDirectory "upstream-context"
New-Item -ItemType Directory -Path $upstreamFilesRoot,$upstreamContextRoot -Force | Out-Null
$crosswalk = [System.Collections.Generic.List[object]]::new()
$source = [System.Collections.Generic.List[object]]::new()
$identity = [pscustomobject]@{
    Repository=$repo
    Commit=$sourceCommit
    ReleaseTag=$releaseTag
    PackagePathInRepository=$packagePath
    CargoVcsMetadataPresentInArchive=$archiveVcsPresent.ToString()
    IdentityBasis=$sourceIdentityMethod
    SourceIdentityMethod="Published Cargo VCS metadata when present; otherwise exact 0.3.2 version tag candidate, accepted only after full source crosswalk."
    AcceptanceRule="Every non-generated published package member must match the immutable Git tree by byte size, SHA-256 and Git blob SHA-1."
}
try {
    $hasOriginalManifest = @($packageRows | Where-Object RelativePath -ceq "Cargo.toml.orig").Count -eq 1
    foreach ($fileRow in $packageRows) {
        $relative = ([string]$fileRow.RelativePath).Replace("\","/").Trim("/")
        if ([string]::IsNullOrWhiteSpace($relative) -or $relative.StartsWith("/") -or
            $relative -match '(^|/)\.\.?(/|$)' -or $relative.Contains(":")) {
            throw "Unsafe archive-relative cgl source path: '$relative'."
        }
        if ($relative -in @("Cargo.lock",".cargo_vcs_info.json") -or ($relative -ceq "Cargo.toml" -and $hasOriginalManifest)) {
            $crosswalk.Add([pscustomobject]@{
                ArchivePath=$relative;UpstreamPath="";Commit=$sourceCommit;Role=$fileRow.Role
                ArchiveSizeBytes=[int64]$fileRow.SizeBytes;ArchiveSha256=$fileRow.Sha256
                SourceSizeBytes="";SourceSha256="";ExpectedGitBlobSha1="";ActualGitBlobSha1=""
                SourceCommitEvidenceBasis=$sourceIdentityMethod;Result="GENERATED_PACKAGE_METADATA"
            })
            continue
        }
        $sourceRelative = if ($relative -ceq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
        $upstreamPath = if ([string]::IsNullOrWhiteSpace($packagePath)) { $sourceRelative } else { "$packagePath/$sourceRelative" }
        $archiveFile = Join-Path $tree ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        if (-not (Test-Path -LiteralPath $archiveFile -PathType Leaf)) { throw "Archive package member is missing: $relative" }
        $destination = Join-Path $upstreamFilesRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        $record = Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $upstreamPath -Destination $destination -GitRemoteUrl $GitRemoteUrl
        $archiveSha = (Get-FileHash -LiteralPath $archiveFile -Algorithm SHA256).Hash.ToLowerInvariant()
        $archiveSize = [int64](Get-Item -LiteralPath $archiveFile).Length
        if ($archiveSha -cne $record.Sha256 -or $archiveSize -ne [int64]$record.SizeBytes) {
            throw "Published cgl archive member '$relative' does not match pinned upstream '$upstreamPath' at $sourceCommit."
        }
        if ($record.ExpectedGitBlobSha1 -cne $record.ActualGitBlobSha1) {
            throw "Git blob identity mismatch for cgl upstream path '$upstreamPath'."
        }
        $crosswalk.Add([pscustomobject]@{
            ArchivePath=$relative;UpstreamPath=$upstreamPath;Commit=$sourceCommit;Role=$fileRow.Role
            ArchiveSizeBytes=$archiveSize;ArchiveSha256=$archiveSha
            SourceSizeBytes=$record.SizeBytes;SourceSha256=$record.Sha256
            ExpectedGitBlobSha1=$record.ExpectedGitBlobSha1;ActualGitBlobSha1=$record.ActualGitBlobSha1
            SourceCommitEvidenceBasis=$sourceIdentityMethod;Result="True"
        })
        $evidenceRole = "PUBLISHED_PACKAGE_SOURCE"
        if ($relative -in $expectedCandidates) {
            if ($relative -ceq "COPYING") { $evidenceRole = "PACKAGE_LICENSE_AND_NOTICE_CONTEXT" }
            else { $evidenceRole = "PACKAGE_LICENSE_TEXT_CANDIDATE" }
        }
        elseif ($relative -ceq "Cargo.toml.orig") { $evidenceRole = "PUBLISHED_SOURCE_PACKAGE_MANIFEST" }
        $source.Add([pscustomobject]@{
            Repository=$repo;Commit=$sourceCommit;SourcePath=$upstreamPath;SizeBytes=$record.SizeBytes
            Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl=$record.RawUrl
            SourceCommitEvidenceBasis=$sourceIdentityMethod;EvidenceRole=$evidenceRole
        })
    }
    $generatedCount = @($crosswalk | Where-Object Result -ceq "GENERATED_PACKAGE_METADATA").Count
    $sourceCount = @($crosswalk | Where-Object Result -ceq "True").Count
    if ($sourceCount -ne ($packageRows.Count - $generatedCount) -or $sourceCount -eq 0) {
        throw "Every original published cgl package file must match the pinned Git tree; found $sourceCount matches across $($packageRows.Count) archive members."
    }
    foreach ($candidate in $expectedCandidates) {
        $matches = @($crosswalk | Where-Object { $_.ArchivePath -ceq $candidate -and $_.Result -ceq "True" })
        if ($matches.Count -ne 1) { throw "Package candidate $candidate must match pinned source exactly once." }
    }

    $probeNames = @("COPYING","LICENSE-APACHE","LICENSE-MIT","LICENSE.md","LICENSE","LICENSE.txt","LICENCE-APACHE","LICENCE-MIT","NOTICE","AUTHORS","README.md","Cargo.toml")
    $probes = [System.Collections.Generic.List[object]]::new()
    foreach ($path in $probeNames) {
        $destination = Join-Path $upstreamContextRoot $path
        try {
            $record = Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $path -Destination $destination -GitRemoteUrl $GitRemoteUrl
            $probes.Add([pscustomobject]@{
                Scope="UPSTREAM_REPOSITORY_ROOT";Path=$path;Exists="True";SizeBytes=$record.SizeBytes
                Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination
                SourceCommitEvidenceBasis=$sourceIdentityMethod
            })
            if (-not @($source | Where-Object { $_.SourcePath -ceq $path }).Count) {
                $source.Add([pscustomobject]@{
                    Repository=$repo;Commit=$sourceCommit;SourcePath=$path;SizeBytes=$record.SizeBytes
                    Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl=$record.RawUrl
                    SourceCommitEvidenceBasis=$sourceIdentityMethod;EvidenceRole="UPSTREAM_LICENSE_OR_PACKAGE_CONTEXT"
                })
            }
        }
        catch {
            if ($_.Exception.Message -match 'Pinned upstream Git tree has no regular blob for') {
                $probes.Add([pscustomobject]@{
                    Scope="UPSTREAM_REPOSITORY_ROOT";Path=$path;Exists="False";SizeBytes="";Sha256=""
                    GitBlobSha1="";EvidencePath="";SourceCommitEvidenceBasis=$sourceIdentityMethod
                })
            }
            else { throw }
        }
    }
    $probes | Export-Csv -LiteralPath (Join-Path $OutputDirectory "cgl-source-license-probes.csv") -NoTypeInformation -Encoding UTF8
}
finally {
    Clear-PinnedGitSourceStores
}
if (@($crosswalk | Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -ne 0) {
    throw "cgl published source crosswalk contains an invalid result."
}
$identity | Export-Csv -LiteralPath (Join-Path $OutputDirectory "cgl-source-identity.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "cgl-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$source | Export-Csv -LiteralPath (Join-Path $OutputDirectory "cgl-all-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "cgl-source-evidence-sha256.csv"
$manifest = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $manifest.Add([pscustomobject]@{RelativePath=$relative;SizeBytes=[int64]$file.Length;Sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()})
}
$manifest | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Every original published cgl 0.3.2 package file matches servo/cgl-rs@$sourceCommit by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] COPYING, LICENSE-APACHE and LICENSE-MIT are preserved as separate package-local evidence candidates."
Write-Host "[PASS] The original MIT / Apache-2.0 expression remains unresolved; source evidence is not a license conclusion."
