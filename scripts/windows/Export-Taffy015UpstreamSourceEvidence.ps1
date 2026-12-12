[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {
    throw "ArchiveEvidenceDirectory is required; run the taffy archive exporter first."
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-taffy-0151-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "taffy-0.15.1-crate-archive.csv"
$packageCsv = Join-Path $ArchiveEvidenceDirectory "taffy-0.15.1-package-files.csv"
foreach ($path in @($archiveCsv, $packageCsv)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.77 archive evidence is missing: $path" }
}
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$packageRows = @(Import-Csv -LiteralPath $packageCsv)
if ($archiveRows.Count -ne 1) { throw "Expected exactly one taffy 0.15.1 archive identity row." }
$archive = $archiveRows[0]
if ($archive.Package -cne "taffy" -or $archive.Version -cne "0.15.1" -or
    $archive.SourceRepository -cne "DioxusLabs/taffy" -or
    $archive.VcsPathInRepository -cne "") {
    throw "Published taffy identity, upstream repository or repository-root Cargo VCS path is incomplete."
}
$commit = ([string]$archive.VcsCommit).ToLowerInvariant()
if ($commit -cne "0064bd54cbe38bf1d8bcd6ec6ab0704d45fb048a") {
    throw "Published taffy archive VCS commit does not match the immutable v0.15.1 tag commit."
}
$packagePath = ([string]$archive.VcsPathInRepository).Trim().Trim("/")
$readmeInManifest = [string]$archive.ReadmePathInManifest
if ([string]::IsNullOrWhiteSpace($readmeInManifest)) { throw "Published taffy archive did not resolve a README path." }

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
    if ($parts.Count -eq 0) { throw "Resolved pinned source path is empty: $RelativePath" }
    return ($parts -join "/")
}
function Add-PathRecord([System.Collections.Generic.List[object]]$Rows, [string]$Type, [string]$SourcePath, [string]$Status, [string]$Blob) {
    $Rows.Add([pscustomobject]@{
        Project = $archive.Project; Package = $archive.Package; Version = $archive.Version
        EvidenceType = $Type; SourceRepository = "DioxusLabs/taffy"; SourceCommit = $commit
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
        if ($row.Package -cne "taffy" -or $row.Version -cne "0.15.1") { continue }
        $relative = ([string]$row.ArchiveRelativePath).Replace("\", "/")
        if ($row.Role -eq "CARGO_MANIFEST_NORMALIZED" -or $row.Role -eq "CARGO_VCS_METADATA") {
            $packageContext.Add([pscustomobject]@{
                Project = $row.Project; Package = $row.Package; Version = $row.Version
                ArchivePath = $relative; Role = $row.Role; Status = "GENERATED_PACKAGE_METADATA"
                SourceRepository = "DioxusLabs/taffy"; SourceCommit = $commit
                PackagePathInRepository = $packagePath
                ArchiveSizeBytes = [int64]$row.SizeBytes; ArchiveSha256 = ([string]$row.Sha256).ToLowerInvariant()
            })
            continue
        }
        if ($relative -eq "Cargo.lock") {
            $packageContext.Add([pscustomobject]@{
                Project = $row.Project; Package = $row.Package; Version = $row.Version
                ArchivePath = $relative; Role = "PACKAGE_GENERATED_LOCKFILE_CONTEXT"
                Status = "ARCHIVE_ONLY_UNLESS_PINNED_SOURCE_PROVES_OTHERWISE"
                SourceRepository = "DioxusLabs/taffy"; SourceCommit = $commit
                PackagePathInRepository = $packagePath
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

        $safeName = "taffy-" + ($relative -replace '[^A-Za-z0-9_.-]', '_')
        $destination = Join-Path (Join-Path $OutputDirectory "upstream-files") $safeName
        $source = Get-PinnedGitSourceFile -Repository "DioxusLabs/taffy" -Commit $commit -Path $sourcePath -Destination $destination
        $archiveSha = ([string]$row.Sha256).ToLowerInvariant()
        if ($source.Sha256 -cne $archiveSha -or $source.SizeBytes -ne [int64]$row.SizeBytes) {
            throw "Published taffy archive bytes do not match pinned source at $sourcePath for archive member $relative."
        }
        if ($source.ExpectedGitBlobSha1 -cne $source.ActualGitBlobSha1) {
            throw "Published taffy source Git blob identity mismatch at $sourcePath."
        }
        $crosswalk.Add([pscustomobject]@{
            Project = $row.Project; Package = $row.Package; Version = $row.Version
            ArchivePath = $relative; SourceRepository = "DioxusLabs/taffy"; SourceCommit = $commit
            PackagePathInRepository = $packagePath; SourcePath = $sourcePath; Role = $row.Role
            ArchiveSizeBytes = [int64]$row.SizeBytes; SourceSizeBytes = $source.SizeBytes
            ArchiveSha256 = $archiveSha; SourceSha256 = $source.Sha256
            GitBlobSha1 = $source.ActualGitBlobSha1; ArchiveMatchesPinnedSource = "True"
        })
        $sourceEvidence.Add([pscustomobject]@{
            Project = $row.Project; Package = $row.Package; Version = $row.Version
            EvidenceType = "PUBLISHED_ARCHIVE_SOURCE_FILE"; SourceRepository = "DioxusLabs/taffy"
            SourceCommit = $commit; PackagePathInRepository = $packagePath; SourcePath = $sourcePath
            GitBlobSha1 = $source.ActualGitBlobSha1; SizeBytes = $source.SizeBytes; Sha256 = $source.Sha256
            ArchivePath = $relative; ArchiveSourceMatch = "True"
        })
        $sourceFileCount++
    }
    if ($sourceFileCount -eq 0) { throw "No taffy published source files were crosswalked." }

    # LICENSE exists at the pinned repository root. Preserve it separately and state whether the crate archive carries it.
    $rootLicenseDestination = Join-Path (Join-Path $OutputDirectory "upstream-context") "LICENSE"
    $rootLicenseSource = Get-PinnedGitSourceFile -Repository "DioxusLabs/taffy" -Commit $commit -Path "LICENSE" -Destination $rootLicenseDestination
    $licenseText = Get-Content -LiteralPath $rootLicenseDestination -Raw
    if ($licenseText -notmatch '(?is)^\s*MIT License') { throw "Pinned taffy repository-root LICENSE is not the expected MIT license text." }
    $publishedRootLicense = @($packageRows | Where-Object { $_.ArchiveRelativePath -ceq "LICENSE" })
    $licenseArchiveStatus = if ($publishedRootLicense.Count -gt 0) { "PUBLISHED_CRATE_MEMBER" } else { "NOT_IN_PUBLISHED_CRATE" }
    if ($publishedRootLicense.Count -gt 0 -and
        (([string]$publishedRootLicense[0].Sha256).ToLowerInvariant() -cne $rootLicenseSource.Sha256 -or
         [int64]$publishedRootLicense[0].SizeBytes -ne $rootLicenseSource.SizeBytes)) {
        throw "Published archive LICENSE member differs from the root LICENSE at the pinned tag commit."
    }
    $sourceEvidence.Add([pscustomobject]@{
        Project = $archive.Project; Package = $archive.Package; Version = $archive.Version
        EvidenceType = "UPSTREAM_REPOSITORY_LICENSE_CONTEXT"; SourceRepository = "DioxusLabs/taffy"
        SourceCommit = $commit; PackagePathInRepository = $packagePath; SourcePath = "LICENSE"
        GitBlobSha1 = $rootLicenseSource.ActualGitBlobSha1; SizeBytes = $rootLicenseSource.SizeBytes
        Sha256 = $rootLicenseSource.Sha256; ArchivePath = if ($publishedRootLicense.Count -gt 0) { "LICENSE" } else { "" }
        ArchiveSourceMatch = $licenseArchiveStatus
    })

    $candidateNames = @("LICENSE", "LICENSE.txt", "LICENSE-MIT", "LICENSE-APACHE", "COPYING", "COPYRIGHT", "NOTICE", "PATENTS", "AUTHORS")
    $probePaths = [System.Collections.Generic.List[string]]::new()
    foreach ($name in $candidateNames) {
        $probePaths.Add($name)
        $probePaths.Add("src/$name")
        $probePaths.Add("examples/$name")
    }
    foreach ($probePath in $probePaths) {
        try {
            $blob = Get-PinnedGitBlobSha1 -Repository "DioxusLabs/taffy" -Commit $commit -Path $probePath
            Add-PathRecord $probes "SOURCE_LICENSE_NOTICE_PATH_PROBE" $probePath "PRESENT" $blob
        }
        catch {
            if ($_.Exception.Message -notmatch "has no regular blob") { throw }
            Add-PathRecord $probes "SOURCE_LICENSE_NOTICE_PATH_PROBE" $probePath "ABSENT" ""
        }
    }
    try {
        $buildBlob = Get-PinnedGitBlobSha1 -Repository "DioxusLabs/taffy" -Commit $commit -Path "build.rs"
        Add-PathRecord $probes "BUILD_SCRIPT_SOURCE_PATH_PROBE" "build.rs" "PRESENT" $buildBlob
    }
    catch {
        if ($_.Exception.Message -notmatch "has no regular blob") { throw }
        Add-PathRecord $probes "BUILD_SCRIPT_SOURCE_PATH_PROBE" "build.rs" "ABSENT" ""
    }
}
finally {
    Clear-PinnedGitSourceStores
}
$global:LASTEXITCODE = 0
if ($crosswalk.Count -ne $sourceFileCount -or @($crosswalk | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -ne 0) {
    throw "taffy source crosswalk did not verify every published archive source file."
}

$sourceEvidence | Export-Csv -LiteralPath (Join-Path $OutputDirectory "taffy-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "taffy-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$probes | Export-Csv -LiteralPath (Join-Path $OutputDirectory "taffy-source-license-path-probes.csv") -NoTypeInformation -Encoding UTF8
$packageContext | Export-Csv -LiteralPath (Join-Path $OutputDirectory "taffy-package-context.csv") -NoTypeInformation -Encoding UTF8
$summary = @(
    "# P0.77 taffy 0.15.1 Pinned Source Evidence", "",
    "- Exact published archive Cargo VCS commit: $commit.",
    "- Package path in the source repository: repository root (empty path_in_vcs).",
    "- Published package source files crosswalked to immutable Git: $sourceFileCount.",
    "- Source/license candidate paths probed: $($probes.Count).",
    "- Root LICENSE source blob: $($rootLicenseSource.ActualGitBlobSha1).",
    "- Root LICENSE archive status: $licenseArchiveStatus.",
    "- Source files match by size, SHA-256 and Git blob SHA-1.",
    "- The P0.17 taffy record remains OPEN; evidence is not legal clearance."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "taffy-source-summary.md") -Value $summary -Encoding UTF8

$manifestPath = Join-Path $OutputDirectory "taffy-source-evidence-sha256.csv"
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
Write-Host "[PASS] Published taffy files match the exact archive-derived immutable Git commit and root package path."
Write-Host "[PASS] Archive/source bytes match by size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] Root MIT LICENSE is retained as source context and its archive membership is explicit."
Write-Host "[PASS] Root, src, examples and build.rs license/build path probes are recorded."
Write-Host "[PASS] P0.17 taffy 0.15.1 review remains OPEN; no legal conclusion is inferred."
