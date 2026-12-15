[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {
    $ArchiveEvidenceDirectory = Join-Path ([System.IO.Path]::GetTempPath()) "meowCord-objc-sys-0.3.5-crate-archive-evidence"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-objc-sys-0.3.5-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "objc-sys-0.3.5-crate-archives.csv"
$packageCsv = Join-Path $ArchiveEvidenceDirectory "objc-sys-0.3.5-package-files.csv"
foreach ($requiredPath in @($archiveCsv, $packageCsv)) {
    if (-not (Test-Path -LiteralPath $requiredPath -PathType Leaf)) {
        throw "Required P0.80 archive evidence is missing: $requiredPath"
    }
}

function Get-TomlString {
    param(
        [Parameter(Mandatory = $true)][string]$Text,
        [Parameter(Mandatory = $true)][string]$Key
    )
    $pattern = '(?m)^\s*' + [regex]::Escape($Key) + '\s*=\s*"(?<value>[^"]*)"\s*(?:#.*)?$'
    $match = [regex]::Match($Text, $pattern)
    if ($match.Success) { return [string]$match.Groups["value"].Value }
    return ""
}

$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$packageRows = @(Import-Csv -LiteralPath $packageCsv)
$expectedRepository = "madsmtm/objc2"
$expectedCommit = "4fc083f1c6d6784577e38b0ee8dbd344481e2fd2"
$expectedPackagePath = "crates/objc-sys"
$expectedChecksum = "cdb91bdd390c7ce1a8607f35f3ca7151b65afc0ff5ff3b34fa350f7d7c7e4310"
if ($archiveRows.Count -ne 1 -or
    $archiveRows[0].Package -cne "objc-sys" -or
    $archiveRows[0].Version -cne "0.3.5" -or
    $archiveRows[0].LicenseExpression -cne "MIT" -or
    $archiveRows[0].CargoLockChecksumSha256 -cne $expectedChecksum -or
    $archiveRows[0].ArchiveSha256 -cne $expectedChecksum -or
    $archiveRows[0].VcsCommit -cne $expectedCommit -or
    $archiveRows[0].VcsPathInRepository -cne $expectedPackagePath) {
    throw "P0.80 archive identity does not match the exact objc-sys 0.3.5 lockfile/source checkpoint."
}
if ($packageRows.Count -eq 0) { throw "Published objc-sys package member inventory is empty." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$upstreamFilesRoot = Join-Path $OutputDirectory "upstream-files"
$upstreamContextRoot = Join-Path $OutputDirectory "upstream-context"
$packageContextRoot = Join-Path $OutputDirectory "package-context"
foreach ($directory in @($upstreamFilesRoot, $upstreamContextRoot, $packageContextRoot)) {
    New-Item -ItemType Directory -Path $directory -Force | Out-Null
}
$crosswalkRows = [System.Collections.Generic.List[object]]::new()
$sourceEvidenceRows = [System.Collections.Generic.List[object]]::new()
$packageContextRows = [System.Collections.Generic.List[object]]::new()

try {
    foreach ($row in $packageRows) {
        $archiveRelativePath = ([string]$row.ArchiveRelativePath).Replace("\", "/")
        if ($archiveRelativePath.StartsWith("/") -or
            $archiveRelativePath -match '(^|/)\.\.?(/|$)' -or
            $archiveRelativePath.Contains(":")) {
            throw "Unsafe archive-relative source path: $archiveRelativePath"
        }

        if ($row.Role -in @("CARGO_MANIFEST_NORMALIZED", "CARGO_VCS_METADATA", "PACKAGE_GENERATED_LOCKFILE_CONTEXT")) {
            $contextStatus = if ($row.Role -eq "PACKAGE_GENERATED_LOCKFILE_CONTEXT") {
                "GENERATED_PACKAGE_LOCKFILE_NOT_UPSTREAM_SOURCE"
            } else {
                "GENERATED_PACKAGE_METADATA"
            }
            $packageContextRows.Add([pscustomobject]@{
                Project = $row.Project
                Package = "objc-sys"
                Version = "0.3.5"
                ArchivePath = $archiveRelativePath
                Role = $row.Role
                Status = $contextStatus
                SourceRepository = $expectedRepository
                SourceCommit = $expectedCommit
                PackagePathInRepository = $expectedPackagePath
                SourcePath = ""
                GitBlobSha1 = ""
                ArchiveSizeBytes = [int64]$row.SizeBytes
                ArchiveSha256 = ([string]$row.Sha256).ToLowerInvariant()
                SizeBytes = ""
                Sha256 = ""
            })
            continue
        }

        $sourceRelativePath = if ($archiveRelativePath -eq "Cargo.toml.orig") {
            "Cargo.toml"
        } else {
            $archiveRelativePath
        }
        $sourcePath = "$expectedPackagePath/$sourceRelativePath"
        $safeName = $archiveRelativePath -replace '[^A-Za-z0-9_.-]', '_'
        $destination = Join-Path $upstreamFilesRoot $safeName
        $source = Get-PinnedGitSourceFile -Repository $expectedRepository -Commit $expectedCommit -Path $sourcePath -Destination $destination
        $archiveSha = ([string]$row.Sha256).ToLowerInvariant()

        if ($source.Sha256 -cne $archiveSha -or $source.SizeBytes -ne [int64]$row.SizeBytes) {
            throw "Published objc-sys archive member '$archiveRelativePath' does not match pinned source '$sourcePath'."
        }
        if ($source.ExpectedGitBlobSha1 -cne $source.ActualGitBlobSha1) {
            throw "Git blob identity mismatch for pinned objc-sys source path '$sourcePath'."
        }

        $sourcePathKind = if ($archiveRelativePath -eq "Cargo.toml.orig") {
            "ORIGINAL_PACKAGE_MANIFEST"
        } else {
            "REGULAR_FILE"
        }
        $crosswalkRows.Add([pscustomobject]@{
            Project = $row.Project
            Package = "objc-sys"
            Version = "0.3.5"
            ArchivePath = $archiveRelativePath
            SourceRepository = $expectedRepository
            SourceCommit = $expectedCommit
            PackagePathInRepository = $expectedPackagePath
            SourcePath = $sourcePath
            SourcePathKind = $sourcePathKind
            Role = $row.Role
            ArchiveSizeBytes = [int64]$row.SizeBytes
            SourceSizeBytes = $source.SizeBytes
            ArchiveSha256 = $archiveSha
            SourceSha256 = $source.Sha256
            ExpectedGitBlobSha1 = $source.ExpectedGitBlobSha1
            ActualGitBlobSha1 = $source.ActualGitBlobSha1
            ArchiveMatchesPinnedSource = "True"
        })
        $sourceEvidenceRows.Add([pscustomobject]@{
            Project = $row.Project
            Package = "objc-sys"
            Version = "0.3.5"
            EvidenceType = if ($archiveRelativePath -eq "build.rs") {
                "CUSTOM_BUILD_SCRIPT_SOURCE"
            } elseif ($archiveRelativePath -eq "extern/exception.m") {
                "OPTIONAL_OBJECTIVE_C_EXCEPTION_SOURCE"
            } else {
                "PUBLISHED_PACKAGE_SOURCE_FILE"
            }
            SourceRepository = $expectedRepository
            SourceCommit = $expectedCommit
            SourcePath = $sourcePath
            SourcePathKind = $sourcePathKind
            GitBlobSha1 = $source.ActualGitBlobSha1
            SizeBytes = $source.SizeBytes
            Sha256 = $source.Sha256
            ArchivePath = $archiveRelativePath
            ArchiveSourceMatch = "True"
        })
    }

    if ($crosswalkRows.Count -eq 0) {
        throw "No objc-sys published source members were crosswalked."
    }

    $manifestDestination = Join-Path $packageContextRoot "objc-sys-Cargo.toml"
    $workspaceDestination = Join-Path $upstreamContextRoot "Cargo.toml"
    $licenseDestination = Join-Path $upstreamContextRoot "LICENSE.txt"
    $manifestSource = Get-PinnedGitSourceFile -Repository $expectedRepository -Commit $expectedCommit -Path "$expectedPackagePath/Cargo.toml" -Destination $manifestDestination
    $workspaceSource = Get-PinnedGitSourceFile -Repository $expectedRepository -Commit $expectedCommit -Path "Cargo.toml" -Destination $workspaceDestination
    $licenseSource = Get-PinnedGitSourceFile -Repository $expectedRepository -Commit $expectedCommit -Path "LICENSE.txt" -Destination $licenseDestination

    $packageManifest = Get-Content -LiteralPath $manifestDestination -Raw
    $workspaceManifest = Get-Content -LiteralPath $workspaceDestination -Raw
    $licenseText = Get-Content -LiteralPath $licenseDestination -Raw
    $packageName = Get-TomlString -Text $packageManifest -Key "name"
    $packageVersion = Get-TomlString -Text $packageManifest -Key "version"
    $packageLicense = Get-TomlString -Text $packageManifest -Key "license"
    $packageRepository = Get-TomlString -Text $packageManifest -Key "repository"
    $links = Get-TomlString -Text $packageManifest -Key "links"
    $build = Get-TomlString -Text $packageManifest -Key "build"

    if ($packageName -cne "objc-sys" -or
        $packageVersion -cne "0.3.5" -or
        $packageLicense -cne "MIT" -or
        $packageRepository -cne "https://github.com/madsmtm/objc2" -or
        $links -cne "objc_0_3" -or
        $build -cne "build.rs" -or
        $packageManifest -match '(?m)^\s*license\.workspace\s*=\s*true') {
        throw "Pinned objc-sys package manifest identity, direct MIT declaration or native metadata mismatch."
    }
    if ($workspaceManifest -notmatch '(?m)"crates/\*"') {
        throw "Pinned objc2 workspace manifest does not include crates/*."
    }
    $workspacePackageMatch = [regex]::Match($workspaceManifest, '(?ms)^\[workspace\.package\](?<body>.*?)(?=^\[|\z)')
    if ($workspacePackageMatch.Success -and $workspacePackageMatch.Groups["body"].Value -match '(?m)^\s*license\s*=') {
        throw "Workspace package license metadata unexpectedly exists; re-check direct/inherited license scope."
    }
    if ($licenseText -notmatch '(?m)^MIT License\s*$' -or
        $licenseText -notmatch '(?is)Permission is hereby granted, free of charge' -or
        $licenseText -notmatch '(?is)copyright notice and this permission notice shall be included') {
        throw "Pinned repository-root LICENSE.txt does not contain the expected MIT grant and conditions."
    }

    $buildRows = @($crosswalkRows | Where-Object ArchivePath -ceq "build.rs")
    $exceptionRows = @($crosswalkRows | Where-Object ArchivePath -ceq "extern/exception.m")
    if ($buildRows.Count -ne 1 -or $exceptionRows.Count -ne 1) {
        throw "Pinned archive crosswalk must include build.rs and extern/exception.m exactly once."
    }
    $buildSourceText = Get-Content -LiteralPath (Join-Path $upstreamFilesRoot "build.rs") -Raw
    if ($buildSourceText -notmatch 'cargo:rustc-link-lib=dylib=objc' -or
        $buildSourceText -notmatch 'cargo:rustc-link-lib=dylib=objfw-rt' -or
        $buildSourceText -notmatch 'cc::Build::new' -or
        $buildSourceText -notmatch 'builder\.file\("extern/exception\.m"\)') {
        throw "Pinned build.rs does not match the archive-declared Objective-C link/build signals."
    }
    if ($packageManifest -notmatch '(?ms)\[build-dependencies\].*?cc\s*=\s*\{[^}]*optional\s*=\s*true' -or
        $packageManifest -notmatch '(?m)^\s*unstable-exception\s*=\s*\["cc"\]') {
        throw "Pinned manifest does not map the optional cc build dependency to unstable-exception."
    }

    foreach ($context in @(
        [pscustomobject]@{ Path = "crates/objc-sys/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST_SOURCE"; File = $manifestSource },
        [pscustomobject]@{ Path = "Cargo.toml"; EvidenceType = "UPSTREAM_WORKSPACE_MANIFEST_CONTEXT"; File = $workspaceSource },
        [pscustomobject]@{ Path = "LICENSE.txt"; EvidenceType = "UPSTREAM_REPOSITORY_MIT_LICENSE_CONTEXT"; File = $licenseSource }
    )) {
        $sourceEvidenceRows.Add([pscustomobject]@{
            Project = "slint-tokio"
            Package = "objc-sys"
            Version = "0.3.5"
            EvidenceType = $context.EvidenceType
            SourceRepository = $expectedRepository
            SourceCommit = $expectedCommit
            SourcePath = $context.Path
            GitBlobSha1 = $context.File.ActualGitBlobSha1
            SizeBytes = $context.File.SizeBytes
            Sha256 = $context.File.Sha256
            ArchivePath = ""
            ArchiveSourceMatch = "REPOSITORY_CONTEXT_NOT_PACKAGE_MEMBER"
        })
        $packageContextRows.Add([pscustomobject]@{
            Project = "slint-tokio"
            Package = "objc-sys"
            Version = "0.3.5"
            ArchivePath = ""
            Role = $context.EvidenceType
            Status = "OUTSIDE_PUBLISHED_PACKAGE_ROOT"
            SourceRepository = $expectedRepository
            SourceCommit = $expectedCommit
            SourcePath = $context.Path
            GitBlobSha1 = $context.File.ActualGitBlobSha1
            SizeBytes = $context.File.SizeBytes
            Sha256 = $context.File.Sha256
        })
    }
}
finally {
    Clear-PinnedGitSourceStores
}

if (@($crosswalkRows | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -ne 0) {
    throw "One or more published objc-sys source members failed exact pinned Git crosswalk."
}
$sourceEvidenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$crosswalkRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$packageContextRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-package-context.csv") -NoTypeInformation -Encoding UTF8
$summary = @(
    "# P0.80 objc-sys 0.3.5 Pinned Source Evidence",
    "",
    "- Published archive members crosswalked to madsmtm/objc2@4fc083f1c6d6784577e38b0ee8dbd344481e2fd2 by size, SHA-256 and Git blob SHA-1: $($crosswalkRows.Count).",
    "- Original package manifest directly declares MIT, repository madsmtm/objc2, links=objc_0_3 and build=build.rs.",
    "- Pinned build.rs emits libobjc or libobjfw-rt; optional unstable-exception feature enables cc compilation of extern/exception.m.",
    "- The workspace manifest includes crates/* but has no workspace.package license field; the package itself directly declares MIT.",
    "- Repository-root LICENSE.txt contains MIT grant and conditions but is outside the published crate package path.",
    "- P0.17 objc-sys 0.3.5 remains P2 / STANDARD_ID_MISSING_EVIDENCE / OPEN; this is evidence, not legal clearance."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-source-summary.md") -Value $summary -Encoding UTF8

$manifestPath = Join-Path $OutputDirectory "objc-sys-0.3.5-source-evidence-sha256.csv"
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
Write-Host "[PASS] Every published objc-sys 0.3.5 source member matches the exact archive-derived commit and package path."
Write-Host "[PASS] Git blob SHA-1, byte size and SHA-256 identities match."
Write-Host "[PASS] Direct MIT manifest metadata, root LICENSE.txt and workspace scope are separately captured."
Write-Host "[PASS] build.rs, links metadata, optional cc feature and Objective-C exception source are verified."
Write-Host "[PASS] P0.17 objc-sys 0.3.5 queue row remains OPEN."
