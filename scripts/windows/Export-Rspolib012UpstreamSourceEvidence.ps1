[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {
    throw "ArchiveEvidenceDirectory is required; run the rspolib archive exporter first."
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-rspolib-012-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "rspolib-crate-archive.csv"
$packageCsv = Join-Path $ArchiveEvidenceDirectory "rspolib-package-files.csv"
foreach ($path in @($archiveCsv, $packageCsv)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.76 archive evidence is missing: $path" }
}
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$packageRows = @(Import-Csv -LiteralPath $packageCsv)
if ($archiveRows.Count -ne 1) { throw "Expected exactly one rspolib 0.1.2 archive identity row." }
$archive = $archiveRows[0]
if ($archive.Package -cne "rspolib" -or $archive.Version -cne "0.1.2" -or
    $archive.SourceRepository -cne "mondeja/rspolib" -or $archive.VcsPathMetadataStatus -cne "PRESENT") {
    throw "The published rspolib archive identity or embedded VCS metadata is incomplete."
}
$commit = ([string]$archive.VcsCommit).ToLowerInvariant()
$packagePath = ([string]$archive.VcsPathInRepository).Trim().Trim("/")
if ($commit -notmatch '^[0-9a-f]{40}$' -or [string]::IsNullOrWhiteSpace($packagePath) -or
    $packagePath.StartsWith("/") -or $packagePath -match '(^|/)\.\.?(/|$)') {
    throw "The exact Cargo VCS commit and safe package path must be present in the published archive."
}
$readmeInManifest = [string]$archive.ReadmePathInManifest
if ([string]::IsNullOrWhiteSpace($readmeInManifest)) { throw "Published rspolib manifest readme path was not recorded." }

function Resolve-RepositoryPath([string]$PackagePath, [string]$RelativePath) {
    $parts = [System.Collections.Generic.List[string]]::new()
    foreach ($segment in $PackagePath.Replace("\", "/").Split("/")) {
        if (-not [string]::IsNullOrWhiteSpace($segment)) { $parts.Add($segment) }
    }
    foreach ($segment in $RelativePath.Replace("\", "/").Split("/")) {
        if ([string]::IsNullOrWhiteSpace($segment) -or $segment -eq ".") { continue }
        if ($segment -eq "..") {
            if ($parts.Count -eq 0) { throw "Manifest path escapes the pinned repository root: $RelativePath" }
            $parts.RemoveAt($parts.Count - 1)
        }
        else {
            $parts.Add($segment)
        }
    }
    return ($parts -join "/")
}
function Add-PathRecord([System.Collections.Generic.List[object]]$Rows, [string]$Type, [string]$SourcePath, [string]$Status, [string]$Blob) {
    $Rows.Add([pscustomobject]@{
        Project = $archive.Project; Package = $archive.Package; Version = $archive.Version
        EvidenceType = $Type; SourceRepository = "mondeja/rspolib"; SourceCommit = $commit
        PackagePathInRepository = $packagePath; SourcePath = $SourcePath
        Status = $Status; GitBlobSha1 = $Blob
    })
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$sourceEvidence = [System.Collections.Generic.List[object]]::new()
$crosswalk = [System.Collections.Generic.List[object]]::new()
$probes = [System.Collections.Generic.List[object]]::new()
$packageContext = [System.Collections.Generic.List[object]]::new()
$sourceFileCount = 0
try {
    foreach ($row in $packageRows) {
        if ($row.Package -cne "rspolib" -or $row.Version -cne "0.1.2") { continue }
        $relative = ([string]$row.ArchiveRelativePath).Replace("\", "/")
        if ($row.Role -eq "CARGO_MANIFEST_NORMALIZED" -or $row.Role -eq "CARGO_VCS_METADATA") {
            $packageContext.Add([pscustomobject]@{
                Project = $row.Project; Package = $row.Package; Version = $row.Version
                ArchivePath = $relative; Role = $row.Role; Status = "GENERATED_PACKAGE_METADATA"
                SourceRepository = "mondeja/rspolib"; SourceCommit = $commit; PackagePathInRepository = $packagePath
                ArchiveSizeBytes = [int64]$row.SizeBytes; ArchiveSha256 = ([string]$row.Sha256).ToLowerInvariant()
            })
            continue
        }
        if ($relative -eq "Cargo.lock") {
            $lockSource = Resolve-RepositoryPath $packagePath "Cargo.lock"
            $status = "NOT_TRACKED_IN_UPSTREAM_TREE"
            $blob = ""
            try {
                $blob = Get-PinnedGitBlobSha1 -Repository "mondeja/rspolib" -Commit $commit -Path $lockSource
                $status = "PRESENT_IN_UPSTREAM_TREE"
            }
            catch {
                if ($_.Exception.Message -notmatch "has no regular blob") { throw }
            }
            $packageContext.Add([pscustomobject]@{
                Project = $row.Project; Package = $row.Package; Version = $row.Version
                ArchivePath = $relative; Role = "PACKAGE_GENERATED_LOCKFILE_CONTEXT"
                Status = $status; SourceRepository = "mondeja/rspolib"; SourceCommit = $commit
                PackagePathInRepository = $packagePath; ContextGitBlobSha1 = $blob
                ArchiveSizeBytes = [int64]$row.SizeBytes; ArchiveSha256 = ([string]$row.Sha256).ToLowerInvariant()
            })
            continue
        }

        if ($relative -eq "Cargo.toml.orig") {
            $sourcePath = Resolve-RepositoryPath $packagePath "Cargo.toml"
        }
        elseif ($relative -eq "README.md") {
            $sourcePath = Resolve-RepositoryPath $packagePath $readmeInManifest
        }
        else {
            $sourcePath = Resolve-RepositoryPath $packagePath $relative
        }

        $safeName = "rspolib-" + ($relative -replace '[^A-Za-z0-9_.-]', '_')
        $destination = Join-Path (Join-Path $OutputDirectory "upstream-files") $safeName
        try {
            $source = Get-PinnedGitSourceFile -Repository "mondeja/rspolib" -Commit $commit -Path $sourcePath -Destination $destination
        }
        catch {
            $licenseName = [System.IO.Path]::GetFileName($relative)
            $isLicenseContext = $licenseName -match '^(?i:LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE|AUTHORS?)(?:[-_.].*)?
        if ($source.Sha256 -cne $archiveSha -or $source.SizeBytes -ne [int64]$row.SizeBytes) {
            throw "Published rspolib archive bytes do not match pinned source at $sourcePath for archive member $relative."
        }
        if ($source.ExpectedGitBlobSha1 -cne $source.ActualGitBlobSha1) {
            throw "Published rspolib source Git blob identity mismatch at $sourcePath."
        }
        $crosswalk.Add([pscustomobject]@{
            Project = $row.Project; Package = $row.Package; Version = $row.Version
            ArchivePath = $relative; SourceRepository = "mondeja/rspolib"; SourceCommit = $commit
            PackagePathInRepository = $packagePath; SourcePath = $sourcePath; Role = $row.Role
            ArchiveSizeBytes = [int64]$row.SizeBytes; SourceSizeBytes = $source.SizeBytes
            ArchiveSha256 = $archiveSha; SourceSha256 = $source.Sha256
            GitBlobSha1 = $source.ActualGitBlobSha1; ArchiveMatchesPinnedSource = "True"
        })
        $sourceEvidence.Add([pscustomobject]@{
            Project = $row.Project; Package = $row.Package; Version = $row.Version
            EvidenceType = "PUBLISHED_ARCHIVE_SOURCE_FILE"; SourceRepository = "mondeja/rspolib"
            SourceCommit = $commit; PackagePathInRepository = $packagePath; SourcePath = $sourcePath
            GitBlobSha1 = $source.ActualGitBlobSha1; SizeBytes = $source.SizeBytes; Sha256 = $source.Sha256
            ArchivePath = $relative; ArchiveSourceMatch = "True"
        })
        $sourceFileCount++
    }

    if ($sourceFileCount -eq 0) { throw "No rspolib published source files were crosswalked." }
    $candidateNames = @("LICENSE", "LICENSE.txt", "LICENSE-MIT", "LICENSE-APACHE", "COPYING", "COPYRIGHT", "NOTICE", "PATENTS", "AUTHORS")
    $probePaths = [System.Collections.Generic.List[string]]::new()
    foreach ($name in $candidateNames) {
        $probePaths.Add($name)
        $probePaths.Add("$packagePath/$name")
    }
    foreach ($probePath in $probePaths) {
        try {
            $blob = Get-PinnedGitBlobSha1 -Repository "mondeja/rspolib" -Commit $commit -Path $probePath
            Add-PathRecord $probes "SOURCE_LICENSE_NOTICE_PATH_PROBE" $probePath "PRESENT" $blob
        }
        catch {
            if ($_.Exception.Message -notmatch "has no regular blob") { throw }
            Add-PathRecord $probes "SOURCE_LICENSE_NOTICE_PATH_PROBE" $probePath "ABSENT" ""
        }
    }
}
finally {
    Clear-PinnedGitSourceStores
}
$global:LASTEXITCODE = 0
if ($crosswalk.Count -ne $sourceFileCount -or @($crosswalk | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -ne 0) {
    throw "rspolib source crosswalk did not verify every published archive source file."
}

$sourceEvidence | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rspolib-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rspolib-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$probes | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rspolib-source-license-path-probes.csv") -NoTypeInformation -Encoding UTF8
$packageContext | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rspolib-package-context.csv") -NoTypeInformation -Encoding UTF8
$summary = @(
    "# P0.76 rspolib 0.1.2 Pinned Source Evidence", "",
    "- Exact published archive Cargo VCS commit: $commit.",
    "- Exact published archive package path: $packagePath.",
    "- Published source files crosswalked to immutable Git: $sourceFileCount.",
    "- Source/license candidate paths probed: $($probes.Count).",
    "- Source file bytes are matched by size, SHA-256 and Git blob SHA-1.",
    "- The P0.17 rspolib record remains OPEN; evidence is not legal clearance."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "rspolib-source-summary.md") -Value $summary -Encoding UTF8

$manifestPath = Join-Path $OutputDirectory "rspolib-source-evidence-sha256.csv"
$manifestRows = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{
        RelativePath = $relative
        SizeBytes = [int64]$file.Length
        Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Published rspolib files match the exact archive-derived immutable Git commit and package path."
Write-Host "[PASS] All archive/source byte comparisons match by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] Root and package-subtree license/notice paths are recorded separately."
Write-Host "[PASS] P0.17 rspolib review remains OPEN; no legal conclusion is inferred."

            if ($_.Exception.Message -notmatch "has no regular blob" -or -not $isLicenseContext -or $sourcePath -ceq $relative) { throw }
            $rootCandidate = $relative
            $source = Get-PinnedGitSourceFile -Repository "mondeja/rspolib" -Commit $commit -Path $rootCandidate -Destination $destination
            $sourcePath = $rootCandidate
        }
        $archiveSha = ([string]$row.Sha256).ToLowerInvariant()
        if ($source.Sha256 -cne $archiveSha -or $source.SizeBytes -ne [int64]$row.SizeBytes) {
            throw "Published rspolib archive bytes do not match pinned source at $sourcePath for archive member $relative."
        }
        if ($source.ExpectedGitBlobSha1 -cne $source.ActualGitBlobSha1) {
            throw "Published rspolib source Git blob identity mismatch at $sourcePath."
        }
        $crosswalk.Add([pscustomobject]@{
            Project = $row.Project; Package = $row.Package; Version = $row.Version
            ArchivePath = $relative; SourceRepository = "mondeja/rspolib"; SourceCommit = $commit
            PackagePathInRepository = $packagePath; SourcePath = $sourcePath; Role = $row.Role
            ArchiveSizeBytes = [int64]$row.SizeBytes; SourceSizeBytes = $source.SizeBytes
            ArchiveSha256 = $archiveSha; SourceSha256 = $source.Sha256
            GitBlobSha1 = $source.ActualGitBlobSha1; ArchiveMatchesPinnedSource = "True"
        })
        $sourceEvidence.Add([pscustomobject]@{
            Project = $row.Project; Package = $row.Package; Version = $row.Version
            EvidenceType = "PUBLISHED_ARCHIVE_SOURCE_FILE"; SourceRepository = "mondeja/rspolib"
            SourceCommit = $commit; PackagePathInRepository = $packagePath; SourcePath = $sourcePath
            GitBlobSha1 = $source.ActualGitBlobSha1; SizeBytes = $source.SizeBytes; Sha256 = $source.Sha256
            ArchivePath = $relative; ArchiveSourceMatch = "True"
        })
        $sourceFileCount++
    }

    if ($sourceFileCount -eq 0) { throw "No rspolib published source files were crosswalked." }
    $candidateNames = @("LICENSE", "LICENSE.txt", "LICENSE-MIT", "LICENSE-APACHE", "COPYING", "COPYRIGHT", "NOTICE", "PATENTS", "AUTHORS")
    $probePaths = [System.Collections.Generic.List[string]]::new()
    foreach ($name in $candidateNames) {
        $probePaths.Add($name)
        $probePaths.Add("$packagePath/$name")
    }
    foreach ($probePath in $probePaths) {
        try {
            $blob = Get-PinnedGitBlobSha1 -Repository "mondeja/rspolib" -Commit $commit -Path $probePath
            Add-PathRecord $probes "SOURCE_LICENSE_NOTICE_PATH_PROBE" $probePath "PRESENT" $blob
        }
        catch {
            if ($_.Exception.Message -notmatch "has no regular blob") { throw }
            Add-PathRecord $probes "SOURCE_LICENSE_NOTICE_PATH_PROBE" $probePath "ABSENT" ""
        }
    }
}
finally {
    Clear-PinnedGitSourceStores
}
$global:LASTEXITCODE = 0
if ($crosswalk.Count -ne $sourceFileCount -or @($crosswalk | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -ne 0) {
    throw "rspolib source crosswalk did not verify every published archive source file."
}

$sourceEvidence | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rspolib-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rspolib-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$probes | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rspolib-source-license-path-probes.csv") -NoTypeInformation -Encoding UTF8
$packageContext | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rspolib-package-context.csv") -NoTypeInformation -Encoding UTF8
$summary = @(
    "# P0.76 rspolib 0.1.2 Pinned Source Evidence", "",
    "- Exact published archive Cargo VCS commit: $commit.",
    "- Exact published archive package path: $packagePath.",
    "- Published source files crosswalked to immutable Git: $sourceFileCount.",
    "- Source/license candidate paths probed: $($probes.Count).",
    "- Source file bytes are matched by size, SHA-256 and Git blob SHA-1.",
    "- The P0.17 rspolib record remains OPEN; evidence is not legal clearance."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "rspolib-source-summary.md") -Value $summary -Encoding UTF8

$manifestPath = Join-Path $OutputDirectory "rspolib-source-evidence-sha256.csv"
$manifestRows = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{
        RelativePath = $relative
        SizeBytes = [int64]$file.Length
        Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Published rspolib files match the exact archive-derived immutable Git commit and package path."
Write-Host "[PASS] All archive/source byte comparisons match by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] Root and package-subtree license/notice paths are recorded separately."
Write-Host "[PASS] P0.17 rspolib review remains OPEN; no legal conclusion is inferred."
