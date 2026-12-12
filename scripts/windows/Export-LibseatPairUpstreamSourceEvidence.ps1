[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force

if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {
    throw "ArchiveEvidenceDirectory is required; run the archive exporter first."
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-libseat-pair-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$packageCsv = Join-Path $ArchiveEvidenceDirectory "libseat-pair-package-files.csv"
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "libseat-pair-crate-archives.csv"
$evidenceCsv = Join-Path $ArchiveEvidenceDirectory "libseat-pair-crate-evidence-files.csv"
foreach ($path in @($packageCsv, $archiveCsv, $evidenceCsv)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.75 archive evidence is missing: $path" }
}
$packages = @(Import-Csv -LiteralPath $archiveCsv)
$packageFiles = @(Import-Csv -LiteralPath $packageCsv)
if ($packages.Count -ne 2) { throw "Expected exactly two selected package archive rows." }
$expected = @{
    "libseat" = @{ Commit = "00a7f14ae1cac8e475ec90bfdfb05884f53e1d0c"; Path = "" }
    "libseat-sys" = @{ Commit = "cfc67eeb449b5a034a192a2fa8d23ca44d59832d"; Path = "libseat-sys" }
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$sourceRows = [System.Collections.Generic.List[object]]::new()
$crosswalkRows = [System.Collections.Generic.List[object]]::new()
$probeRows = [System.Collections.Generic.List[object]]::new()
$packageContextRows = [System.Collections.Generic.List[object]]::new()
$sourceCommits = @{}

try {
    foreach ($archive in $packages) {
        $identity = $expected[[string]$archive.Package]
        if ($null -eq $identity -or $archive.VcsCommit -cne $identity.Commit -or $archive.ExpectedUpstreamPackagePath -cne $identity.Path) {
            throw "Archive evidence does not match the separate pinned source identity for $($archive.Package)."
        }
        $rows = @($packageFiles | Where-Object { $_.Package -ceq $archive.Package -and $_.Version -ceq $archive.Version })
        if ($rows.Count -eq 0) { throw "No published package file inventory exists for $($archive.Package)." }

        $manifestRelative = if ([string]::IsNullOrWhiteSpace($identity.Path)) { "Cargo.toml" } else { "$($identity.Path)/Cargo.toml" }
        $manifestDestination = Join-Path $OutputDirectory ("upstream-manifests/" + $archive.Package + "-Cargo.toml")
        $manifestResult = Get-PinnedGitSourceFile -Repository "PolyMeilex/libseat-rs" -Commit $identity.Commit -Path $manifestRelative -Destination $manifestDestination
        if ($manifestResult.ExpectedGitBlobSha1 -cne $manifestResult.ActualGitBlobSha1) {
            throw "Pinned package manifest Git blob does not match for $($archive.Package)."
        }
        $sourceRows.Add([pscustomobject]@{
            Project = $archive.Project; Package = $archive.Package; Version = $archive.Version
            EvidenceType = "PINNED_PACKAGE_MANIFEST_SOURCE"; SourceRepository = "PolyMeilex/libseat-rs"
            SourceCommit = $identity.Commit; SourcePath = $manifestRelative
            GitBlobSha1 = $manifestResult.ActualGitBlobSha1; SizeBytes = $manifestResult.SizeBytes; Sha256 = $manifestResult.Sha256
            ArchivePath = "package-tree/$($archive.Package)-$($archive.Version)/Cargo.toml"
            ArchiveSourceMatch = "SEMANTIC_MANIFEST_IDENTITY_CHECKED_BY_ARCHIVE_EXPORTER"
        })

        $readmeRelative = "README.md"
        if ([string]::IsNullOrWhiteSpace($identity.Path)) {
            $readmeDestination = Join-Path $OutputDirectory "upstream-context/libseat-root-README.md"
            $readmeResult = Get-PinnedGitSourceFile -Repository "PolyMeilex/libseat-rs" -Commit $identity.Commit -Path $readmeRelative -Destination $readmeDestination
            $readmeArchiveRow = @($rows | Where-Object { $_.ArchiveRelativePath -ceq "README.md" })
            $readmeMatch = "SOURCE_CONTEXT_ONLY_NOT_IN_ARCHIVE"
            $readmeArchivePath = ""
            if ($readmeArchiveRow.Count -eq 1) {
                if (([string]$readmeArchiveRow[0].Sha256).ToLowerInvariant() -cne $readmeResult.Sha256 -or
                    [int64]$readmeArchiveRow[0].SizeBytes -ne $readmeResult.SizeBytes) {
                    throw "Published libseat README bytes do not match the pinned upstream README."
                }
                $readmeMatch = "BYTE_MATCHED"
                $readmeArchivePath = "README.md"
            }
            $sourceRows.Add([pscustomobject]@{
                Project = $archive.Project; Package = $archive.Package; Version = $archive.Version
                EvidenceType = "UPSTREAM_README_CONTEXT"; SourceRepository = "PolyMeilex/libseat-rs"
                SourceCommit = $identity.Commit; SourcePath = $readmeRelative
                GitBlobSha1 = $readmeResult.ActualGitBlobSha1; SizeBytes = $readmeResult.SizeBytes; Sha256 = $readmeResult.Sha256
                ArchivePath = $readmeArchivePath
                ArchiveSourceMatch = $readmeMatch
            })
        }

        foreach ($row in $rows) {
            if ($row.Role -eq "CARGO_MANIFEST_NORMALIZED" -or $row.Role -eq "CARGO_VCS_METADATA") { continue }
            $archiveRelative = [string]$row.ArchiveRelativePath
            if ($archiveRelative -ceq "Cargo.lock") {
                $packageLockSourcePath = if ([string]::IsNullOrWhiteSpace($identity.Path)) { "Cargo.lock" } else { "$($identity.Path)/Cargo.lock" }
                $lockSourceStatus = "NOT_TRACKED_IN_UPSTREAM_TREE"
                try {
                    [void](Get-PinnedGitBlobSha1 -Repository "PolyMeilex/libseat-rs" -Commit $identity.Commit -Path $packageLockSourcePath)
                    throw "Published package Cargo.lock unexpectedly exists in the pinned upstream Git tree: $packageLockSourcePath"
                }
                catch {
                    if ($_.Exception.Message -notmatch "has no regular blob") { throw }
                }
                $packageContextRows.Add([pscustomobject]@{
                    Project = $archive.Project; Package = $archive.Package; Version = $archive.Version
                    ContextType = "PACKAGE_GENERATED_LOCKFILE_CONTEXT"
                    ArchivePath = $archiveRelative; ArchiveSizeBytes = [int64]$row.SizeBytes
                    ArchiveSha256 = ([string]$row.Sha256).ToLowerInvariant()
                    ExpectedUpstreamPath = $packageLockSourcePath
                    UpstreamRepository = "PolyMeilex/libseat-rs"; UpstreamCommit = $identity.Commit
                    UpstreamGitTreeStatus = $lockSourceStatus
                })
                $sourceRows.Add([pscustomobject]@{
                    Project = $archive.Project; Package = $archive.Package; Version = $archive.Version
                    EvidenceType = "PACKAGE_GENERATED_LOCKFILE_CONTEXT"
                    SourceRepository = "PolyMeilex/libseat-rs"; SourceCommit = $identity.Commit
                    SourcePath = $packageLockSourcePath; GitBlobSha1 = ""
                    SizeBytes = [int64]$row.SizeBytes; Sha256 = ([string]$row.Sha256).ToLowerInvariant()
                    ArchivePath = $archiveRelative; ArchiveSourceMatch = "NOT_TRACKED_IN_UPSTREAM_TREE"
                })
                continue
            }
            if ($row.Role -eq "CARGO_MANIFEST_ORIGINAL") {
                $sourcePath = if ([string]::IsNullOrWhiteSpace($identity.Path)) { "Cargo.toml" } else { "$($identity.Path)/Cargo.toml" }
            }
            else {
                $sourcePath = [string]$row.UpstreamPath
            }
            if ([string]::IsNullOrWhiteSpace($sourcePath)) { throw "Could not map archive file to an upstream path for $($archive.Package): $archiveRelative" }
            $safeName = ($archive.Package + "-" + ($archiveRelative -replace '[^A-Za-z0-9_.-]', '_'))
            $destination = Join-Path (Join-Path $OutputDirectory "upstream-files") $safeName
            $source = Get-PinnedGitSourceFile -Repository "PolyMeilex/libseat-rs" -Commit $identity.Commit -Path $sourcePath -Destination $destination
            $bytesMatch = $source.Sha256 -ceq ([string]$row.Sha256).ToLowerInvariant() -and $source.SizeBytes -eq [int64]$row.SizeBytes
            if (-not $bytesMatch) {
                throw "Published package/source byte mismatch for $($archive.Package) archive path '$archiveRelative' and upstream '$sourcePath'."
            }
            $record = [pscustomobject]@{
                Project = $archive.Project; Package = $archive.Package; Version = $archive.Version
                ArchivePath = $archiveRelative; SourceRepository = "PolyMeilex/libseat-rs"
                SourceCommit = $identity.Commit; SourcePackagePath = $identity.Path; SourcePath = $sourcePath
                Role = $row.Role; ArchiveSizeBytes = [int64]$row.SizeBytes; SourceSizeBytes = $source.SizeBytes
                ArchiveSha256 = ([string]$row.Sha256).ToLowerInvariant(); SourceSha256 = $source.Sha256
                GitBlobSha1 = $source.ActualGitBlobSha1; ArchiveMatchesPinnedSource = "True"
            }
            $crosswalkRows.Add($record)
            $sourceRows.Add([pscustomobject]@{
                Project = $archive.Project; Package = $archive.Package; Version = $archive.Version
                EvidenceType = "ARCHIVE_PAYLOAD_PINNED_SOURCE_FILE"; SourceRepository = "PolyMeilex/libseat-rs"
                SourceCommit = $identity.Commit; SourcePath = $sourcePath
                GitBlobSha1 = $source.ActualGitBlobSha1; SizeBytes = $source.SizeBytes; Sha256 = $source.Sha256
                ArchivePath = $archiveRelative; ArchiveSourceMatch = "True"
            })
        }

        $candidateNames = @("LICENSE", "LICENSE.txt", "LICENSE-MIT", "LICENSE-APACHE", "COPYING", "NOTICE", "AUTHORS")
        $probePaths = [System.Collections.Generic.List[string]]::new()
        foreach ($name in $candidateNames) {
            $probePaths.Add($name)
            $probePaths.Add("libseat-sys/$name")
        }
        foreach ($probePath in $probePaths) {
            try {
                $blob = Get-PinnedGitBlobSha1 -Repository "PolyMeilex/libseat-rs" -Commit $identity.Commit -Path $probePath
                $probeRows.Add([pscustomobject]@{
                    Project = $archive.Project; Package = $archive.Package; Version = $archive.Version
                    SourceRepository = "PolyMeilex/libseat-rs"; SourceCommit = $identity.Commit
                    SourcePath = $probePath; Status = "PRESENT"; GitBlobSha1 = $blob
                })
            }
            catch {
                if ($_.Exception.Message -notmatch "has no regular blob") { throw }
                $probeRows.Add([pscustomobject]@{
                    Project = $archive.Project; Package = $archive.Package; Version = $archive.Version
                    SourceRepository = "PolyMeilex/libseat-rs"; SourceCommit = $identity.Commit
                    SourcePath = $probePath; Status = "ABSENT"; GitBlobSha1 = ""
                })
            }
        }
        $sourceCommits[$archive.Package] = $identity.Commit
    }
}
finally {
    Clear-PinnedGitSourceStores
}
$global:LASTEXITCODE = 0

if ($sourceCommits.Count -ne 2 -or $crosswalkRows.Count -eq 0 -or @($crosswalkRows | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -ne 0) {
    throw "P0.75 source provenance crosswalk did not verify both package identities and all payload files."
}
$sourceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "libseat-pair-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$crosswalkRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "libseat-pair-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$probeRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "libseat-pair-source-license-path-probes.csv") -NoTypeInformation -Encoding UTF8
$packageContextRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "libseat-pair-package-context-probes.csv") -NoTypeInformation -Encoding UTF8

$manifestPath = Join-Path $OutputDirectory "libseat-pair-source-sha256.csv"
$manifestRows = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant() })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] libseat and libseat-sys archive files match their separate pinned Git commits and package paths."
Write-Host "[PASS] Both package manifest sources, package file crosswalks and source SHA-256 records are captured."
Write-Host "[PASS] Root and libseat-sys license/notice path probes are recorded without legal conclusions."
Write-Host "[PASS] Source provenance is evidence only; P0.17 rows remain OPEN."
