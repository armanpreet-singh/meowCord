[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory,
    [string]$GitRemoteUrl,
    [hashtable]$ExpectedChecksumsForFixture
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force

$repo = "sfackler/foreign-types"
$repositoryUrl = "https://github.com/sfackler/foreign-types"
$expectedLicense = "MIT/Apache-2.0"
$packages = @(
    [pscustomobject]@{
        Name = "foreign-types-macros"; Version = "0.2.4"
        WorkspacePath = "foreign-types-macros"; ReleaseTag = "foreign-types-macros-v0.2.4"
        Checksum = "ea5190182e6915eb873ddbc16e23b711b6eb1f9c00a0d0a3a91b5f6228475225"
    },
    [pscustomobject]@{
        Name = "foreign-types-shared"; Version = "0.3.1"
        WorkspacePath = "foreign-types-shared"; ReleaseTag = "foreign-types-shared-v0.3.1"
        Checksum = "aa9a19cbb55df58761df49b23516a86d432839add4af60fc256da840f66ed35b"
    }
)
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) { throw "ArchiveEvidenceDirectory is required." }
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-foreign-types-internals-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
if ([string]::IsNullOrWhiteSpace($GitRemoteUrl)) {
    $GitRemoteUrl = "https://github.com/sfackler/foreign-types.git"
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
if (-not (Test-Path -LiteralPath $ArchiveEvidenceDirectory -PathType Container)) { throw "P0.104 archive evidence directory not found." }

$crosswalk = [System.Collections.Generic.List[object]]::new()
$sourceEvidence = [System.Collections.Generic.List[object]]::new()
$identities = [System.Collections.Generic.List[object]]::new()
$licenseProbes = [System.Collections.Generic.List[object]]::new()
$upstreamFilesRoot = Join-Path $OutputDirectory "upstream-files"
$upstreamContextRoot = Join-Path $OutputDirectory "upstream-context"
New-Item -ItemType Directory -Path $OutputDirectory,$upstreamFilesRoot,$upstreamContextRoot -Force | Out-Null

function Resolve-ReleaseTagCommit([string]$TagName, [string]$RemoteUrl) {
    $git = Get-Command git.exe -ErrorAction SilentlyContinue
    if ($null -eq $git) { $git = Get-Command git -ErrorAction SilentlyContinue }
    if ($null -eq $git) { throw "Git is required to resolve upstream release tag '$TagName'." }
    $output = @(& $git.Source ls-remote --tags $RemoteUrl 2>&1 | ForEach-Object { $_.ToString() })
    $exit = $LASTEXITCODE
    if ($exit -ne 0) { throw "Could not list tags from $RemoteUrl. $($output -join ' ')" }
    $rows = [System.Collections.Generic.List[object]]::new()
    foreach ($line in $output) {
        if ($line -match '^([0-9a-fA-F]{40})\s+refs/tags/(?<ref>.+)$') {
            $ref = [string]$Matches["ref"]
            $peeled = $ref.EndsWith("^{}",[System.StringComparison]::Ordinal)
            $base = if ($peeled) { $ref.Substring(0,$ref.Length - 3) } else { $ref }
            if ($base -ceq $TagName) {
                $rows.Add([pscustomobject]@{ Commit=$Matches[1].ToLowerInvariant(); Peeled=$peeled })
            }
        }
    }
    $peeledRows = @($rows | Where-Object Peeled)
    $directRows = @($rows | Where-Object { -not $_.Peeled })
    if ($peeledRows.Count -gt 1 -or $directRows.Count -gt 1) {
        throw "Upstream release tag '$TagName' has ambiguous Git refs."
    }
    if ($peeledRows.Count -eq 1) { return $peeledRows[0].Commit }
    if ($directRows.Count -eq 1) { return $directRows[0].Commit }
    throw "Exact upstream release tag '$TagName' was not found."
}

try {
    foreach ($package in $packages) {
        $packageArchiveRoot = Join-Path $ArchiveEvidenceDirectory $package.Name
        $archiveCsv = Join-Path $packageArchiveRoot "crate-archive.csv"
        $packageCsv = Join-Path $packageArchiveRoot "package-files.csv"
        if (-not (Test-Path -LiteralPath $archiveCsv -PathType Leaf) -or -not (Test-Path -LiteralPath $packageCsv -PathType Leaf)) {
            throw "Required archive evidence is missing for $($package.Name)."
        }
        $archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
        $fileRows = @(Import-Csv -LiteralPath $packageCsv)
        if ($archiveRows.Count -ne 1 -or $fileRows.Count -eq 0) { throw "Invalid archive evidence row count for $($package.Name)." }
        $archive = $archiveRows[0]
        $candidatePaths = @(([string]$archive.LicenseNoticeCandidatePaths -split ";") | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Sort-Object)
        $expectedLockChecksum = [string]$package.Checksum
        if ($null -ne $ExpectedChecksumsForFixture -and $ExpectedChecksumsForFixture.ContainsKey($package.Name)) {
            $expectedLockChecksum = ([string]$ExpectedChecksumsForFixture[$package.Name]).ToLowerInvariant()
        }
        $archiveMismatches = [System.Collections.Generic.List[string]]::new()
        if ($archive.Package -cne $package.Name) { $archiveMismatches.Add("Package='$($archive.Package)' expected '$($package.Name)'") }
        if ($archive.Version -cne $package.Version) { $archiveMismatches.Add("Version='$($archive.Version)' expected '$($package.Version)'") }
        if ($archive.CargoLockSha256 -cne $expectedLockChecksum) { $archiveMismatches.Add("CargoLockSha256='$($archive.CargoLockSha256)' expected '$expectedLockChecksum'") }
        if ($archive.ArchiveChecksumMatchesCargoLock -cne "True") { $archiveMismatches.Add("ArchiveChecksumMatchesCargoLock='$($archive.ArchiveChecksumMatchesCargoLock)'") }
        if ($archive.LicenseExpressionOriginal -cne $expectedLicense) { $archiveMismatches.Add("LicenseExpressionOriginal='$($archive.LicenseExpressionOriginal)' expected '$expectedLicense'") }
        if ($archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH") { $archiveMismatches.Add("LicenseExpressionInterpretation='$($archive.LicenseExpressionInterpretation)'") }
        if ($archive.Repository -cne $repositoryUrl) { $archiveMismatches.Add("Repository='$($archive.Repository)' expected '$repositoryUrl'") }
        if ($archive.SourceRepository -cne $repo) { $archiveMismatches.Add("SourceRepository='$($archive.SourceRepository)' expected '$repo'") }
        if ($archive.LicenseNoticeCandidateCount -ne "2") { $archiveMismatches.Add("LicenseNoticeCandidateCount='$($archive.LicenseNoticeCandidateCount)'") }
        if (($candidatePaths -join ";") -cne "LICENSE-APACHE;LICENSE-MIT") { $archiveMismatches.Add("CandidatePaths='$($candidatePaths -join ';')'") }
        if ($archiveMismatches.Count -gt 0) {
            throw "Archive metadata mismatch for $($package.Name): $($archiveMismatches -join '; '). Full row: Package='$($archive.Package)', Version='$($archive.Version)', CargoLockSha256='$($archive.CargoLockSha256)', ArchiveSha256='$($archive.ArchiveSha256)', Repository='$($archive.Repository)', SourceRepository='$($archive.SourceRepository)', License='$($archive.LicenseExpressionOriginal)', Interpretation='$($archive.LicenseExpressionInterpretation)', CandidateCount='$($archive.LicenseNoticeCandidateCount)', CandidatePaths='$($archive.LicenseNoticeCandidatePaths)'."
        }

        $archiveVcsPresent = [string]$archive.CargoVcsMetadataPresent -ceq "True"
        $sourceCommit = ""
        $packagePath = $package.WorkspacePath
        $identityBasis = ""
        if ($archiveVcsPresent) {
            $sourceCommit = ([string]$archive.VcsCommit).ToLowerInvariant()
            if ($sourceCommit -notmatch '^[0-9a-f]{40}$') { throw "Published Cargo VCS commit is invalid for $($package.Name)." }
            $publishedPath = ([string]$archive.VcsPathInRepository).Replace("\","/").Trim("/")
            if (-not [string]::IsNullOrWhiteSpace($publishedPath) -and $publishedPath -cne $package.WorkspacePath) {
                throw "Published Cargo VCS package path '$publishedPath' does not match verified workspace member '$($package.WorkspacePath)'."
            }
            if ($publishedPath -match '(^|/)\.\.?(/|$)' -or $publishedPath.StartsWith("/") -or $publishedPath.Contains(":")) {
                throw "Published Cargo VCS package path is unsafe for $($package.Name)."
            }
            $identityBasis = if ([string]::IsNullOrWhiteSpace($publishedPath)) {
                "PUBLISHED_CARGO_VCS_METADATA_WITH_VERIFIED_WORKSPACE_PACKAGE_PATH"
            } else {
                "PUBLISHED_CARGO_VCS_METADATA"
            }
        }
        else {
            $sourceCommit = Resolve-ReleaseTagCommit -TagName $package.ReleaseTag -RemoteUrl $GitRemoteUrl
            $identityBasis = "VERSION_TAG_CANDIDATE_VALIDATED_BY_COMPLETE_PUBLISHED_FILE_CROSSWALK"
        }

        $packageTree = Join-Path (Join-Path $packageArchiveRoot "package-tree") "$($package.Name)-$($package.Version)"
        if (-not (Test-Path -LiteralPath $packageTree -PathType Container)) { throw "Extracted package tree is missing for $($package.Name)." }
        $packageUpstreamRoot = Join-Path $upstreamFilesRoot $package.Name
        $sourceCount = 0
        $generatedCount = 0
        foreach ($fileRow in $fileRows) {
            $relative = ([string]$fileRow.RelativePath).Replace("\","/").Trim("/")
            if ([string]::IsNullOrWhiteSpace($relative) -or $relative.StartsWith("/") -or
                $relative -match '(^|/)\.\.?(/|$)' -or $relative.Contains(":")) {
                throw "Unsafe archive-relative path for $($package.Name): '$relative'."
            }
            if ($relative -in @("Cargo.toml","Cargo.lock",".cargo_vcs_info.json")) {
                $generatedCount++
                $crosswalk.Add([pscustomobject]@{
                    Package=$package.Name;Version=$package.Version;ArchivePath=$relative
                    UpstreamPath="";ResolvedSourcePath="";UpstreamEntryMode="";SymlinkTarget="";SymlinkGitBlobSha1=""
                    Commit=$sourceCommit;Role=$fileRow.Role
                    ArchiveSizeBytes=[int64]$fileRow.SizeBytes;ArchiveSha256=$fileRow.Sha256
                    SourceSizeBytes="";SourceSha256="";ExpectedGitBlobSha1="";ActualGitBlobSha1=""
                    SourceIdentityBasis=$identityBasis;Result="GENERATED_PACKAGE_METADATA"
                })
                continue
            }

            $sourceRelative = if ($relative -ceq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
            $upstreamPath = "$packagePath/$sourceRelative"
            $archiveFile = Join-Path $packageTree ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
            if (-not (Test-Path -LiteralPath $archiveFile -PathType Leaf)) { throw "Archive member missing from extracted package: $($package.Name)/$relative" }
            $destination = Join-Path $packageUpstreamRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
            $treeEntry = Get-PinnedGitTreeEntry -Repository $repo -Commit $sourceCommit -Path $upstreamPath -GitRemoteUrl $GitRemoteUrl
            $resolvedPath = $upstreamPath
            $symlinkTarget = ""
            $symlinkBlob = ""
            $symlinkDestination = ""
            if ($treeEntry.Mode -ceq "120000") {
                $symlinkDestination = "$destination.symlink"
                $linkRecord = Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $upstreamPath -Destination $symlinkDestination -GitRemoteUrl $GitRemoteUrl
                $symlinkTarget = [System.IO.File]::ReadAllText($symlinkDestination)
                $symlinkBlob = $linkRecord.ActualGitBlobSha1
                $resolvedPath = Resolve-PinnedGitSymlinkTargetPath -LinkPath $upstreamPath -Target $symlinkTarget
                $resolvedEntry = Get-PinnedGitTreeEntry -Repository $repo -Commit $sourceCommit -Path $resolvedPath -GitRemoteUrl $GitRemoteUrl
                if ($resolvedEntry.Type -cne "blob" -or $resolvedEntry.Mode -notin @("100644","100755")) {
                    throw "Pinned symlink target '$resolvedPath' for '$upstreamPath' is not a regular source file."
                }
            }
            elseif ($treeEntry.Mode -notin @("100644","100755")) {
                throw "Unsupported Git tree mode $($treeEntry.Mode) for $($package.Name)/$upstreamPath."
            }

            $record = Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $resolvedPath -Destination $destination -GitRemoteUrl $GitRemoteUrl
            $archiveSha = (Get-FileHash -LiteralPath $archiveFile -Algorithm SHA256).Hash.ToLowerInvariant()
            $archiveSize = [int64](Get-Item -LiteralPath $archiveFile).Length
            if ($archiveSha -cne $record.Sha256 -or $archiveSize -ne [int64]$record.SizeBytes) {
                throw "Published file $($package.Name)/$relative does not match pinned source '$resolvedPath' in commit $sourceCommit."
            }
            if ($record.ExpectedGitBlobSha1 -cne $record.ActualGitBlobSha1) {
                throw "Git blob identity mismatch for $($package.Name)/$resolvedPath."
            }

            $crosswalk.Add([pscustomobject]@{
                Package=$package.Name;Version=$package.Version;ArchivePath=$relative
                UpstreamPath=$upstreamPath;ResolvedSourcePath=$resolvedPath
                UpstreamEntryMode=$treeEntry.Mode;SymlinkTarget=$symlinkTarget;SymlinkGitBlobSha1=$symlinkBlob
                Commit=$sourceCommit;Role=$fileRow.Role
                ArchiveSizeBytes=$archiveSize;ArchiveSha256=$archiveSha
                SourceSizeBytes=$record.SizeBytes;SourceSha256=$record.Sha256
                ExpectedGitBlobSha1=$record.ExpectedGitBlobSha1;ActualGitBlobSha1=$record.ActualGitBlobSha1
                SourceIdentityBasis=$identityBasis;Result="True"
            })
            $sourceEvidence.Add([pscustomobject]@{
                Package=$package.Name;Version=$package.Version;Repository=$repo;Commit=$sourceCommit
                SourcePath=$upstreamPath;ResolvedSourcePath=$resolvedPath
                UpstreamEntryMode=$treeEntry.Mode;SymlinkTarget=$symlinkTarget;SymlinkGitBlobSha1=$symlinkBlob
                SizeBytes=$record.SizeBytes;Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1
                EvidencePath=$destination;RawUrl=$record.RawUrl;SymlinkEvidencePath=$symlinkDestination
                SourceIdentityBasis=$identityBasis;EvidenceRole=if ($relative -in $candidatePaths) { "PACKAGE_LICENSE_TEXT_CANDIDATE" } else { "PUBLISHED_PACKAGE_SOURCE" }
            })
            $sourceCount++
        }
        if ($sourceCount -ne ($fileRows.Count - $generatedCount) -or $sourceCount -eq 0) {
            throw "Incomplete published-file source crosswalk for $($package.Name): $sourceCount matched of $($fileRows.Count) archive members."
        }
        foreach ($candidate in @("LICENSE-APACHE","LICENSE-MIT")) {
            if (@($crosswalk | Where-Object { $_.Package -ceq $package.Name -and $_.ArchivePath -ceq $candidate -and $_.Result -ceq "True" }).Count -ne 1) {
                throw "License candidate $candidate must crosswalk exactly once for $($package.Name)."
            }
        }

        $identities.Add([pscustomobject]@{
            Package=$package.Name;Version=$package.Version;Repository=$repo;Commit=$sourceCommit
            ReleaseTag=if ($identityBasis -like "VERSION_TAG*") { $package.ReleaseTag } else { "" }
            WorkspacePath=$packagePath;CargoVcsMetadataPresent=$archiveVcsPresent.ToString()
            IdentityBasis=$identityBasis;ArchiveChecksum=$archive.CargoLockSha256
            ArchiveSha256=$archive.ArchiveSha256;PublishedFilesCrosswalked=$sourceCount
            GeneratedMetadataRows=$generatedCount;LicenseExpressionOriginal=$expectedLicense
            LicenseExpressionInterpretation="UNRESOLVED_LEGACY_SLASH"
        })

        foreach ($probe in @("LICENSE-APACHE","LICENSE-MIT","README.md","Cargo.toml")) {
            $probePath = $probe
            $probeDestination = Join-Path (Join-Path $upstreamContextRoot $package.Name) $probe
            try {
                $contextRecord = Get-PinnedGitSourceFile -Repository $repo -Commit $sourceCommit -Path $probePath -Destination $probeDestination -GitRemoteUrl $GitRemoteUrl
                $licenseProbes.Add([pscustomobject]@{
                    Package=$package.Name;Commit=$sourceCommit;Path=$probePath;ExistsAtPinnedCommit="True"
                    SizeBytes=$contextRecord.SizeBytes;Sha256=$contextRecord.Sha256
                    GitBlobSha1=$contextRecord.ActualGitBlobSha1;EvidencePath=$probeDestination
                })
            }
            catch {
                if ($_.Exception.Message -match 'Pinned upstream Git tree has no regular blob for') {
                    $licenseProbes.Add([pscustomobject]@{
                        Package=$package.Name;Commit=$sourceCommit;Path=$probePath;ExistsAtPinnedCommit="False"
                        SizeBytes="";Sha256="";GitBlobSha1="";EvidencePath=""
                    })
                } else { throw }
            }
        }
    }
}
finally {
    Clear-PinnedGitSourceStores
}

$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "foreign-types-internal-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$sourceEvidence | Export-Csv -LiteralPath (Join-Path $OutputDirectory "foreign-types-internal-upstream-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$identities | Export-Csv -LiteralPath (Join-Path $OutputDirectory "foreign-types-internal-source-identities.csv") -NoTypeInformation -Encoding UTF8
$licenseProbes | Export-Csv -LiteralPath (Join-Path $OutputDirectory "foreign-types-internal-source-probes.csv") -NoTypeInformation -Encoding UTF8
if ($identities.Count -ne 2 -or @($crosswalk | Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -ne 0) {
    throw "P0.104 final source identity or crosswalk completeness assertions failed."
}
$manifestPath = Join-Path $OutputDirectory "foreign-types-internal-source-evidence-sha256.csv"
$manifest = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -cne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $manifest.Add([pscustomobject]@{
        RelativePath=$relative;SizeBytes=[int64]$file.Length
        Sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    })
}
$manifest | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Both foreign-types internal package releases are pinned to immutable upstream commits."
Write-Host "[PASS] Every original published file and both license candidates per package match pinned Git source."
Write-Host "[PASS] Package-local license symlink blobs and resolved target hashes are retained separately."
