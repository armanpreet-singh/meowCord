[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force

if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {
    $ArchiveEvidenceDirectory = Join-Path ([System.IO.Path]::GetTempPath()) "meowCord-from-variants-1.0.2-archive-evidence"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-from-variants-1.0.2-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
if (-not (Test-Path -LiteralPath $ArchiveEvidenceDirectory -PathType Container)) { throw "P0.84 archive evidence directory not found: $ArchiveEvidenceDirectory" }

$expectedPackages = @("from_variants", "from_variants_impl")
$upstreamFilesRoot = Join-Path $OutputDirectory "upstream-files"
$contextFilesRoot = Join-Path $OutputDirectory "upstream-context"
New-Item -ItemType Directory -Path $upstreamFilesRoot -Force | Out-Null
New-Item -ItemType Directory -Path $contextFilesRoot -Force | Out-Null

$crosswalkRows = [System.Collections.Generic.List[object]]::new()
$sourceEvidenceRows = [System.Collections.Generic.List[object]]::new()
$licenseProbeRows = [System.Collections.Generic.List[object]]::new()
$manifestRows = [System.Collections.Generic.List[object]]::new()

function Join-GitPath([string]$Prefix, [string]$Relative) {
    $left = ([string]$Prefix).Replace("\", "/").Trim("/")
    $right = ([string]$Relative).Replace("\", "/").Trim("/")
    if ([string]::IsNullOrWhiteSpace($left)) { return $right }
    if ([string]::IsNullOrWhiteSpace($right)) { return $left }
    return "$left/$right"
}
function Get-OptionalSourceFile([string]$Repository, [string]$Commit, [string]$Path, [string]$Destination) {
    try {
        $blob = Get-PinnedGitBlobSha1 -Repository $Repository -Commit $Commit -Path $Path
        $record = Get-PinnedGitSourceFile -Repository $Repository -Commit $Commit -Path $Path -Destination $Destination
        return [pscustomobject]@{ Exists = $true; Blob = $blob; Record = $record; Error = "" }
    }
    catch {
        if ($_.Exception.Message -match 'Pinned upstream Git tree has no regular blob for') {
            return [pscustomobject]@{ Exists = $false; Blob = ""; Record = $null; Error = "ABSENT_AT_PINNED_COMMIT" }
        }
        throw
    }
}

foreach ($name in $expectedPackages) {
    $packageArchiveRoot = Join-Path $ArchiveEvidenceDirectory $name
    $archiveCsv = Join-Path $packageArchiveRoot "crate-archive.csv"
    $packageFilesCsv = Join-Path $packageArchiveRoot "package-files.csv"
    if (-not (Test-Path -LiteralPath $archiveCsv -PathType Leaf) -or -not (Test-Path -LiteralPath $packageFilesCsv -PathType Leaf)) {
        throw "Required P0.84 archive records are missing for $name."
    }
    $archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
    if ($archiveRows.Count -ne 1 -or $archiveRows[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
        $archiveRows[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
        $archiveRows[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH") {
        throw "Archive identity or legacy-expression preservation assertion failed for $name."
    }
    $archive = $archiveRows[0]
    $repoSlug = "TedDriggs/from_variants"
    if ($archive.Repository -cne "https://github.com/$repoSlug") { throw ("Unexpected upstream repository for " + $name + ": " + $archive.Repository) }
    if ($archive.VcsCommit -notmatch '^[0-9a-f]{40}$') { throw "Invalid immutable Cargo VCS commit for $name." }
    $commit = $archive.VcsCommit.ToLowerInvariant()
    $packagePath = ([string]$archive.VcsPathInRepository).Replace("\", "/").Trim("/")
    if ($packagePath -match '(^|/)\.\.?(/|$)' -or $packagePath.StartsWith("/") -or $packagePath.Contains(":")) {
        throw ("Unsafe Cargo VCS path for " + $name + ": '" + $packagePath + "'.")
    }

    $packageTree = Join-Path (Join-Path $packageArchiveRoot "package-tree") "$name-1.0.2"
    if (-not (Test-Path -LiteralPath $packageTree -PathType Container)) { throw "Extracted package tree is missing for $name." }
    $publishedFiles = @(Import-Csv -LiteralPath $packageFilesCsv)
    $sourceCount = 0
    foreach ($fileRow in $publishedFiles) {
        $relative = ([string]$fileRow.RelativePath).Replace("\", "/").Trim("/")
        if ($relative -in @("Cargo.toml", "Cargo.lock", ".cargo_vcs_info.json")) {
            $crosswalkRows.Add([pscustomobject]@{
                Package = $name; Version = "1.0.2"; ArchivePath = $relative
                UpstreamPath = ""; SourceCommit = $commit
                ArchiveSha256 = $fileRow.Sha256; SourceSha256 = ""
                ExpectedGitBlobSha1 = ""; ActualGitBlobSha1 = ""
                ArchiveMatchesPinnedSource = "GENERATED_PACKAGE_METADATA"
            })
            continue
        }
        $upstreamRelative = if ($relative -ceq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
        $upstreamPath = Join-GitPath -Prefix $packagePath -Relative $upstreamRelative
        $archiveFile = Join-Path $packageTree ($relative.Replace("/", [System.IO.Path]::DirectorySeparatorChar))
        if (-not (Test-Path -LiteralPath $archiveFile -PathType Leaf)) { throw "Published archive member is missing from package tree: $name/$relative" }
        $destination = Join-Path (Join-Path $upstreamFilesRoot $name) ($upstreamRelative.Replace("/", [System.IO.Path]::DirectorySeparatorChar))
        $sourceRecord = Get-PinnedGitSourceFile -Repository $repoSlug -Commit $commit -Path $upstreamPath -Destination $destination
        $archiveSha = (Get-FileHash -LiteralPath $archiveFile -Algorithm SHA256).Hash.ToLowerInvariant()
        $archiveSize = [int64](Get-Item -LiteralPath $archiveFile).Length
        $matches = $archiveSha -ceq $sourceRecord.Sha256 -and $archiveSize -eq [int64]$sourceRecord.SizeBytes
        if (-not $matches) { throw "Published source member mismatch for $name/$relative against $repoSlug commit $commit, path $upstreamPath." }
        $crosswalkRows.Add([pscustomobject]@{
            Package = $name; Version = "1.0.2"; ArchivePath = $relative
            UpstreamPath = $upstreamPath; SourceCommit = $commit
            ArchiveSha256 = $archiveSha; SourceSha256 = $sourceRecord.Sha256
            ExpectedGitBlobSha1 = $sourceRecord.ExpectedGitBlobSha1
            ActualGitBlobSha1 = $sourceRecord.ActualGitBlobSha1
            ArchiveMatchesPinnedSource = "True"
        })
        $sourceEvidenceRows.Add([pscustomobject]@{
            Package = $name; Repository = $repoSlug; Commit = $commit
            SourcePath = $upstreamPath; EvidenceType = "PUBLISHED_SOURCE_CROSSWALK"
            SizeBytes = $sourceRecord.SizeBytes; Sha256 = $sourceRecord.Sha256
            GitBlobSha1 = $sourceRecord.ActualGitBlobSha1
            EvidencePath = $destination; RawUrl = $sourceRecord.RawUrl
        })
        $sourceCount++
    }
    if ($sourceCount -eq 0) { throw "No published source members were crosswalked for $name." }

    $probeNames = @("LICENSE", "LICENSE.txt", "LICENSE.md", "LICENSE-MIT", "LICENSE-APACHE", "COPYING", "NOTICE", "COPYRIGHT", "AUTHORS", "README.md", "Cargo.toml")
    $probePaths = [System.Collections.Generic.List[string]]::new()
    foreach ($probe in $probeNames) {
        $probePaths.Add($probe)
        if (-not [string]::IsNullOrWhiteSpace($packagePath)) { $probePaths.Add((Join-GitPath $packagePath $probe)) }
    }
    $uniqueProbePaths = @($probePaths | Select-Object -Unique)
    foreach ($probe in $uniqueProbePaths) {
        $probeDestination = Join-Path (Join-Path $contextFilesRoot $name) ($probe.Replace("/", [System.IO.Path]::DirectorySeparatorChar))
        $result = Get-OptionalSourceFile -Repository $repoSlug -Commit $commit -Path $probe -Destination $probeDestination
        if ($result.Exists) {
            $record = $result.Record
            $role = if ([System.IO.Path]::GetFileName($probe) -match '^(?i:LICENSE|COPYING|NOTICE|COPYRIGHT|AUTHORS)([-_.].*)?$') { "UPSTREAM_LICENSE_NOTICE_CONTEXT" } else { "UPSTREAM_PACKAGE_REPOSITORY_CONTEXT" }
            $sourceEvidenceRows.Add([pscustomobject]@{
                Package = $name; Repository = $repoSlug; Commit = $commit
                SourcePath = $probe; EvidenceType = $role
                SizeBytes = $record.SizeBytes; Sha256 = $record.Sha256
                GitBlobSha1 = $record.ActualGitBlobSha1
                EvidencePath = $probeDestination; RawUrl = $record.RawUrl
            })
            $licenseProbeRows.Add([pscustomobject]@{
                Package = $name; Commit = $commit; SourcePath = $probe
                ExistsAtPinnedCommit = "True"; SizeBytes = $record.SizeBytes
                Sha256 = $record.Sha256; GitBlobSha1 = $record.ActualGitBlobSha1
                EvidenceType = $role; EvidencePath = $probeDestination
            })
        }
        else {
            $licenseProbeRows.Add([pscustomobject]@{
                Package = $name; Commit = $commit; SourcePath = $probe
                ExistsAtPinnedCommit = "False"; SizeBytes = ""
                Sha256 = ""; GitBlobSha1 = ""; EvidenceType = "NOT_PRESENT"; EvidencePath = ""
            })
        }
    }
    $manifestRows.Add([pscustomobject]@{
        Package = $name; Version = "1.0.2"; Repository = $repoSlug
        Commit = $commit; PackagePath = $packagePath
        PublishedSourceFilesCrosswalked = $sourceCount
        PublishedFilesMatchingPinnedSource = "True"
    })
}

$crosswalkRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "from-variants-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$sourceEvidenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "from-variants-upstream-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$licenseProbeRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "from-variants-license-source-probes.csv") -NoTypeInformation -Encoding UTF8
$manifestRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "from-variants-source-packages.csv") -NoTypeInformation -Encoding UTF8

foreach ($manifest in $manifestRows) {
    if ($manifest.PublishedSourceFilesCrosswalked -le 0 -or $manifest.PublishedFilesMatchingPinnedSource -cne "True") {
        throw "Final pinned source crosswalk assertion failed for $($manifest.Package)."
    }
}
$sourceManifest = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.Name -ne "from-variants-source-evidence-sha256.csv" })) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar).Replace("\", "/")
    $sourceManifest.Add([pscustomobject]@{
        RelativePath = $relative; SizeBytes = [int64]$file.Length
        Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    })
}
$sourceManifest | Export-Csv -LiteralPath (Join-Path $OutputDirectory "from-variants-source-evidence-sha256.csv") -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Pinned Cargo VCS source identities were verified for both from_variants packages."
Write-Host "[PASS] Every published source member matched immutable Git source by byte size, SHA-256 and Git blob SHA-1."
