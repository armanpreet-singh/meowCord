[CmdletBinding()]
param([string]$ArchiveEvidenceDirectory,[string]$OutputDirectory)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) { throw "ArchiveEvidenceDirectory is required." }
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-cesu8-1.1.0-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "cesu8-crate-archive.csv"
$packageCsv = Join-Path $ArchiveEvidenceDirectory "cesu8-package-files.csv"
foreach ($required in @($archiveCsv,$packageCsv)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required cesu8 archive evidence is missing: $required" }
}
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$packageRows = @(Import-Csv -LiteralPath $packageCsv)
if ($archiveRows.Count -ne 1 -or $packageRows.Count -eq 0) { throw "cesu8 archive evidence must contain one archive row and a non-empty package file inventory." }
$archive = $archiveRows[0]
if ($archive.Package -cne "cesu8" -or $archive.Version -cne "1.1.0" -or
    $archive.CargoLockSha256 -cne "6d43a04d8753f35258c91f8ec639f792891f748a1edbd759cf1dcea3382ad83c" -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.LicenseExpressionOriginal -cne "Apache-2.0/MIT" -or
    $archive.LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH" -or
    $archive.SourceRepository -cne "emk/cesu8-rs" -or
    $archive.LicenseNoticeCandidatePaths -cne "COPYRIGHT-RUST.txt") {
    throw "cesu8 archive identity, lock checksum, raw license or notice-candidate preconditions failed."
}
$repo = [string]$archive.SourceRepository
$commit = [string]$archive.VcsCommit
$packagePath = ([string]$archive.VcsPathInRepository).Replace("\","/").Trim("/")
if ($commit -notmatch '^[0-9a-f]{40}$' -or $packagePath -match '(^|/)\.\.?(/|$)' -or
    $packagePath.StartsWith("/") -or $packagePath.Contains(":")) {
    throw "Invalid cesu8 immutable source identity."
}
$tree = Join-Path $ArchiveEvidenceDirectory "package-tree\cesu8-1.1.0"
if (-not (Test-Path -LiteralPath $tree -PathType Container)) { throw "Extracted cesu8 package tree is missing." }
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$upstreamFilesRoot = Join-Path $OutputDirectory "upstream-files"
$upstreamContextRoot = Join-Path $OutputDirectory "upstream-context"
New-Item -ItemType Directory -Path $upstreamFilesRoot,$upstreamContextRoot -Force | Out-Null
$crosswalk = [System.Collections.Generic.List[object]]::new()
$source = [System.Collections.Generic.List[object]]::new()

try {
    foreach ($fileRow in $packageRows) {
        $relative = ([string]$fileRow.RelativePath).Replace("\","/").Trim("/")
        if ([string]::IsNullOrWhiteSpace($relative) -or $relative.StartsWith("/") -or
            $relative -match '(^|/)\.\.?(/|$)' -or $relative.Contains(":")) {
            throw "Unsafe archive-relative cesu8 source path: '$relative'."
        }
        if ($relative -in @("Cargo.toml","Cargo.lock",".cargo_vcs_info.json")) {
            $crosswalk.Add([pscustomobject]@{
                ArchivePath=$relative;UpstreamPath="";Commit=$commit;Role=$fileRow.Role
                ArchiveSizeBytes=[int64]$fileRow.SizeBytes;ArchiveSha256=$fileRow.Sha256
                SourceSizeBytes="";SourceSha256="";ExpectedGitBlobSha1="";ActualGitBlobSha1=""
                Result="GENERATED_PACKAGE_METADATA"
            })
            continue
        }
        $sourceRelative = if ($relative -ceq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
        $upstreamPath = if ([string]::IsNullOrWhiteSpace($packagePath)) { $sourceRelative } else { "$packagePath/$sourceRelative" }
        $archiveFile = Join-Path $tree ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        if (-not (Test-Path -LiteralPath $archiveFile -PathType Leaf)) { throw "Archive package member is missing: $relative" }
        $destination = Join-Path $upstreamFilesRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        $record = Get-PinnedGitSourceFile -Repository $repo -Commit $commit -Path $upstreamPath -Destination $destination
        $archiveSha = (Get-FileHash -LiteralPath $archiveFile -Algorithm SHA256).Hash.ToLowerInvariant()
        $archiveSize = [int64](Get-Item -LiteralPath $archiveFile).Length
        if ($archiveSha -cne $record.Sha256 -or $archiveSize -ne [int64]$record.SizeBytes) {
            throw "Published cesu8 archive member '$relative' does not match immutable upstream source '$upstreamPath'."
        }
        if ($record.ExpectedGitBlobSha1 -cne $record.ActualGitBlobSha1) {
            throw "Git blob identity mismatch for cesu8 upstream path '$upstreamPath'."
        }
        $crosswalk.Add([pscustomobject]@{
            ArchivePath=$relative;UpstreamPath=$upstreamPath;Commit=$commit;Role=$fileRow.Role
            ArchiveSizeBytes=$archiveSize;ArchiveSha256=$archiveSha
            SourceSizeBytes=$record.SizeBytes;SourceSha256=$record.Sha256
            ExpectedGitBlobSha1=$record.ExpectedGitBlobSha1;ActualGitBlobSha1=$record.ActualGitBlobSha1
            Result="True"
        })
        $source.Add([pscustomobject]@{
            Repository=$repo;Commit=$commit;SourcePath=$upstreamPath;SizeBytes=$record.SizeBytes
            Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl=$record.RawUrl
            EvidenceRole=if ($relative -ceq "COPYRIGHT-RUST.txt") { "PACKAGE_COPYRIGHT_NOTICE_SOURCE" } else { "PUBLISHED_PACKAGE_SOURCE" }
        })
    }
    $noticeRows = @($crosswalk | Where-Object { $_.ArchivePath -ceq "COPYRIGHT-RUST.txt" -and $_.Result -ceq "True" })
    if ($noticeRows.Count -ne 1) { throw "COPYRIGHT-RUST.txt must appear exactly once and match pinned source." }

    $probeNames = @("COPYRIGHT-RUST.txt","LICENSE","LICENSE.txt","LICENSE-APACHE","LICENSE-MIT","COPYING","NOTICE","AUTHORS","README.md","Cargo.toml")
    $probes = [System.Collections.Generic.List[object]]::new()
    $probeScopes = [System.Collections.Generic.List[object]]::new()
    foreach ($scope in @(
        [pscustomobject]@{ Name="PACKAGE_PATH"; Prefix=$packagePath },
        [pscustomobject]@{ Name="REPOSITORY_ROOT"; Prefix="" }
    )) {
        if ($scope.Name -eq "REPOSITORY_ROOT" -and [string]::IsNullOrWhiteSpace($packagePath)) { continue }
        foreach ($path in $probeNames) {
            $upstreamPath = if ([string]::IsNullOrWhiteSpace($scope.Prefix)) { $path } else { "$($scope.Prefix)/$path" }
            $destination = Join-Path $upstreamContextRoot ($scope.Name.ToLowerInvariant() + "\" + $path)
            try {
                $record = Get-PinnedGitSourceFile -Repository $repo -Commit $commit -Path $upstreamPath -Destination $destination
                $probes.Add([pscustomobject]@{
                    Scope=$scope.Name;Path=$upstreamPath;Exists="True";SizeBytes=$record.SizeBytes
                    Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination
                })
                $source.Add([pscustomobject]@{
                    Repository=$repo;Commit=$commit;SourcePath=$upstreamPath;SizeBytes=$record.SizeBytes
                    Sha256=$record.Sha256;GitBlobSha1=$record.ActualGitBlobSha1;EvidencePath=$destination;RawUrl=$record.RawUrl
                    EvidenceRole="UPSTREAM_LICENSE_OR_PACKAGE_CONTEXT"
                })
            }
            catch {
                if ($_.Exception.Message -match 'Pinned upstream Git tree has no regular blob for') {
                    $probes.Add([pscustomobject]@{
                        Scope=$scope.Name;Path=$upstreamPath;Exists="False";SizeBytes="";Sha256=""
                        GitBlobSha1="";EvidencePath=""
                    })
                }
                else { throw }
            }
        }
    }
    $probes | Export-Csv -LiteralPath (Join-Path $OutputDirectory "cesu8-source-license-probes.csv") -NoTypeInformation -Encoding UTF8
}
finally {
    Clear-PinnedGitSourceStores
}

if (@($crosswalk | Where-Object Result -notin @("True","GENERATED_PACKAGE_METADATA")).Count -ne 0) {
    throw "cesu8 published source crosswalk contains an invalid result."
}
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "cesu8-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$source | Export-Csv -LiteralPath (Join-Path $OutputDirectory "cesu8-all-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "cesu8-source-evidence-sha256.csv"
$manifest = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $manifest.Add([pscustomobject]@{RelativePath=$relative;SizeBytes=[int64]$file.Length;Sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()})
}
$manifest | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] cesu8 1.1.0 published source members crosswalk to archive-derived immutable Git source."
Write-Host "[PASS] COPYRIGHT-RUST.txt is retained as a scoped package notice candidate, not a blanket package license conclusion."
