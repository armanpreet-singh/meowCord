[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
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
foreach ($path in @($archiveCsv, $packageCsv)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.80 archive evidence is missing: $path" }
}
$archive = @(Import-Csv -LiteralPath $archiveCsv)
$packageFiles = @(Import-Csv -LiteralPath $packageCsv)
if ($archive.Count -ne 1 -or $archive[0].Package -cne "objc-sys" -or $archive[0].Version -cne "0.3.5" -or
    $archive[0].CargoLockChecksumSha256 -cne "cdb91bdd390c7ce1a8607f35f3ca7151b65afc0ff5ff3b34fa350f7d7c7e4310" -or
    $archive[0].VcsCommit -cne "4fc083f1c6d6784577e38b0ee8dbd344481e2fd2" -or
    $archive[0].VcsPathInRepository -cne "crates/objc-sys" -or
    $archive[0].NativeBuildSignalPresent -cne "True") {
    throw "P0.80 archive identity or native-build evidence does not match the exact objc-sys 0.3.5 checkpoint."
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$crosswalk = [System.Collections.Generic.List[object]]::new()
$sourceEvidence = [System.Collections.Generic.List[object]]::new()
$packageContext = [System.Collections.Generic.List[object]]::new()
$expectedRepository = "madsmtm/objc2"
$expectedCommit = "4fc083f1c6d6784577e38b0ee8dbd344481e2fd2"
$packagePath = "crates/objc-sys"
$sourceRoot = Join-Path $OutputDirectory "upstream-files"
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null

function Get-TomlString([string]$Text, [string]$Key) {
    $pattern = '(?m)^\s*' + [regex]::Escape($Key) + '\s*=\s*"(?<value>[^"]*)"\s*(?:#.*)?
try {
    foreach ($row in $packageFiles) {
        $relative = ([string]$row.ArchiveRelativePath).Replace("\", "/")
        if ($row.Role -in @("CARGO_MANIFEST_NORMALIZED", "CARGO_VCS_METADATA", "PACKAGE_GENERATED_LOCKFILE_CONTEXT")) {
            $packageContext.Add([pscustomobject]@{
                Project = $row.Project
                Package = "objc-sys"
                Version = "0.3.5"
                ArchivePath = $relative
                Role = $row.Role
                Status = if ($row.Role -eq "PACKAGE_GENERATED_LOCKFILE_CONTEXT") { "GENERATED_PACKAGE_LOCKFILE_NOT_UPSTREAM_SOURCE" } else { "GENERATED_PACKAGE_METADATA" }
                SourceRepository = $expectedRepository
                SourceCommit = $expectedCommit
                PackagePathInRepository = $packagePath
                ArchiveSizeBytes = [int64]$row.SizeBytes
                ArchiveSha256 = ([string]$row.Sha256).ToLowerInvariant()
            })
            continue
        }
        if ($relative.StartsWith("/") -or $relative -match '(^|/)\.\.?(/|$)' -or $relative.Contains(":")) {
            throw "Unsafe archive-relative source path: $relative"
        }
        $sourceRelative = if ($relative -eq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
        $sourcePath = "$packagePath/$sourceRelative"
        $safeName = $relative -replace '[^A-Za-z0-9_.-]', '_'
        $destination = Join-Path $sourceRoot $safeName
        $source = Get-PinnedGitSourceFile -Repository $expectedRepository -Commit $expectedCommit -Path $sourcePath -Destination $destination
        $archiveSha = ([string]$row.Sha256).ToLowerInvariant()
        if ($source.Sha256 -cne $archiveSha -or $source.SizeBytes -ne [int64]$row.SizeBytes) {
            throw "Published objc-sys archive member '$relative' does not match pinned source '$sourcePath'."
        }
        if ($source.ExpectedGitBlobSha1 -cne $source.ActualGitBlobSha1) {
            throw "Pinned Git blob identity mismatch for objc-sys source path '$sourcePath'."
        }
        $crosswalk.Add([pscustomobject]@{
            Project = $row.Project
            Package = "objc-sys"
            Version = "0.3.5"
            ArchivePath = $relative
            SourceRepository = $expectedRepository
            SourceCommit = $expectedCommit
            PackagePathInRepository = $packagePath
            SourcePath = $sourcePath
            Role = $row.Role
            ArchiveSizeBytes = [int64]$row.SizeBytes
            SourceSizeBytes = $source.SizeBytes
            ArchiveSha256 = $archiveSha
            SourceSha256 = $source.Sha256
            ExpectedGitBlobSha1 = $source.ExpectedGitBlobSha1
            ActualGitBlobSha1 = $source.ActualGitBlobSha1
            ArchiveMatchesPinnedSource = "True"
        })
        $sourceEvidence.Add([pscustomobject]@{
            Project = $row.Project
            Package = "objc-sys"
            Version = "0.3.5"
            EvidenceType = if ($relative -eq "build.rs") { "CUSTOM_BUILD_SCRIPT_SOURCE" } elseif ($relative -eq "extern/exception.m") { "OPTIONAL_OBJECTIVE_C_EXCEPTION_SOURCE" } else { "PUBLISHED_PACKAGE_SOURCE_FILE" }
            SourceRepository = $expectedRepository
            SourceCommit = $expectedCommit
            SourcePath = $sourcePath
            GitBlobSha1 = $source.ActualGitBlobSha1
            SizeBytes = $source.SizeBytes
            Sha256 = $source.Sha256
            ArchivePath = $relative
            ArchiveSourceMatch = "True"
        })
    }
    if ($crosswalk.Count -eq 0) { throw "No objc-sys archive source files were crosswalked." }

    $manifestDestination = Join-Path $OutputDirectory "package-context/objc-sys-Cargo.toml"
    $workspaceDestination = Join-Path $OutputDirectory "upstream-context/Cargo.toml"
    $licenseDestination = Join-Path $OutputDirectory "upstream-context/LICENSE.txt"
    foreach ($destination in @($manifestDestination, $workspaceDestination, $licenseDestination)) {
        New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
    }
    $manifestSource = Get-PinnedGitSourceFile -Repository $expectedRepository -Commit $expectedCommit -Path "$packagePath/Cargo.toml" -Destination $manifestDestination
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
    if ($packageName -cne "objc-sys" -or $packageVersion -cne "0.3.5" -or
        $packageLicense -cne "MIT" -or $packageRepository -cne "https://github.com/madsmtm/objc2" -or
        $links -cne "objc_0_3" -or $build -cne "build.rs" -or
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

    $buildPath = Join-Path (Join-Path $sourceRoot "build.rs") "unused"
    $buildRow = @($crosswalk | Where-Object ArchivePath -ceq "build.rs")
    $exceptionRow = @($crosswalk | Where-Object ArchivePath -ceq "extern/exception.m")
    if ($buildRow.Count -ne 1 -or $exceptionRow.Count -ne 1) {
        throw "Pinned archive crosswalk must include build.rs and extern/exception.m exactly once."
    }
    $buildSource = Get-Content -LiteralPath (Join-Path $sourceRoot "build.rs") -Raw
    if ($buildSource -notmatch 'cargo:rustc-link-lib=dylib=objc' -or
        $buildSource -notmatch 'cargo:rustc-link-lib=dylib=objfw-rt' -or
        $buildSource -notmatch 'cc::Build::new' -or
        $buildSource -notmatch 'builder\.file\("extern/exception\.m"\)') {
        throw "Pinned build.rs does not match the archive-declared Objective-C link/build signals."
    }
    if ($packageManifest -notmatch '(?ms)\[build-dependencies\].*?cc\s*=\s*\{[^}]*optional\s*=\s*true' -or
        $packageManifest -notmatch '(?m)^\s*unstable-exception\s*=\s*\["cc"\]') {
        throw "Pinned manifest does not map the optional cc build dependency to unstable-exception."
    }

    foreach ($context in @(
        [pscustomobject]@{ Path = "crates/objc-sys/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST_SOURCE"; File = $manifestSource; Local = $manifestDestination },
        [pscustomobject]@{ Path = "Cargo.toml"; EvidenceType = "UPSTREAM_WORKSPACE_MANIFEST_CONTEXT"; File = $workspaceSource; Local = $workspaceDestination },
        [pscustomobject]@{ Path = "LICENSE.txt"; EvidenceType = "UPSTREAM_REPOSITORY_MIT_LICENSE_CONTEXT"; File = $licenseSource; Local = $licenseDestination }
    )) {
        $sourceEvidence.Add([pscustomobject]@{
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
        $packageContext.Add([pscustomobject]@{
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

if (@($crosswalk | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -ne 0) {
    throw "One or more published objc-sys source members failed exact pinned Git crosswalk."
}
$sourceEvidence | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$packageContext | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-package-context.csv") -NoTypeInformation -Encoding UTF8
$summary = @(
    "# P0.80 objc-sys 0.3.5 Pinned Source Evidence",
    "",
    "- Published archive members crosswalked to madsmtm/objc2@4fc083f1c6d6784577e38b0ee8dbd344481e2fd2 by size, SHA-256 and Git blob SHA-1: $($crosswalk.Count).",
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
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant() })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Every published objc-sys 0.3.5 source member matches the exact archive-derived commit and package path."
Write-Host "[PASS] Git blob SHA-1, byte size and SHA-256 identities match."
Write-Host "[PASS] Direct MIT manifest metadata, root LICENSE.txt and workspace scope are separately captured."
Write-Host "[PASS] build.rs, links metadata, optional cc feature and Objective-C exception source are verified."
Write-Host "[PASS] P0.17 objc-sys 0.3.5 queue row remains OPEN."

    $match = [regex]::Match($Text, $pattern)
    if ($match.Success) { return [string]$match.Groups["value"].Value }
    return ""
}

try {
    foreach ($row in $packageFiles) {
        $relative = ([string]$row.ArchiveRelativePath).Replace("\", "/")
        if ($row.Role -in @("CARGO_MANIFEST_NORMALIZED", "CARGO_VCS_METADATA", "PACKAGE_GENERATED_LOCKFILE_CONTEXT")) {
            $packageContext.Add([pscustomobject]@{
                Project = $row.Project
                Package = "objc-sys"
                Version = "0.3.5"
                ArchivePath = $relative
                Role = $row.Role
                Status = if ($row.Role -eq "PACKAGE_GENERATED_LOCKFILE_CONTEXT") { "GENERATED_PACKAGE_LOCKFILE_NOT_UPSTREAM_SOURCE" } else { "GENERATED_PACKAGE_METADATA" }
                SourceRepository = $expectedRepository
                SourceCommit = $expectedCommit
                PackagePathInRepository = $packagePath
                ArchiveSizeBytes = [int64]$row.SizeBytes
                ArchiveSha256 = ([string]$row.Sha256).ToLowerInvariant()
            })
            continue
        }
        if ($relative.StartsWith("/") -or $relative -match '(^|/)\.\.?(/|$)' -or $relative.Contains(":")) {
            throw "Unsafe archive-relative source path: $relative"
        }
        $sourceRelative = if ($relative -eq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
        $sourcePath = "$packagePath/$sourceRelative"
        $safeName = $relative -replace '[^A-Za-z0-9_.-]', '_'
        $destination = Join-Path $sourceRoot $safeName
        $source = Get-PinnedGitSourceFile -Repository $expectedRepository -Commit $expectedCommit -Path $sourcePath -Destination $destination
        $archiveSha = ([string]$row.Sha256).ToLowerInvariant()
        if ($source.Sha256 -cne $archiveSha -or $source.SizeBytes -ne [int64]$row.SizeBytes) {
            throw "Published objc-sys archive member '$relative' does not match pinned source '$sourcePath'."
        }
        if ($source.ExpectedGitBlobSha1 -cne $source.ActualGitBlobSha1) {
            throw "Pinned Git blob identity mismatch for objc-sys source path '$sourcePath'."
        }
        $crosswalk.Add([pscustomobject]@{
            Project = $row.Project
            Package = "objc-sys"
            Version = "0.3.5"
            ArchivePath = $relative
            SourceRepository = $expectedRepository
            SourceCommit = $expectedCommit
            PackagePathInRepository = $packagePath
            SourcePath = $sourcePath
            Role = $row.Role
            ArchiveSizeBytes = [int64]$row.SizeBytes
            SourceSizeBytes = $source.SizeBytes
            ArchiveSha256 = $archiveSha
            SourceSha256 = $source.Sha256
            ExpectedGitBlobSha1 = $source.ExpectedGitBlobSha1
            ActualGitBlobSha1 = $source.ActualGitBlobSha1
            ArchiveMatchesPinnedSource = "True"
        })
        $sourceEvidence.Add([pscustomobject]@{
            Project = $row.Project
            Package = "objc-sys"
            Version = "0.3.5"
            EvidenceType = if ($relative -eq "build.rs") { "CUSTOM_BUILD_SCRIPT_SOURCE" } elseif ($relative -eq "extern/exception.m") { "OPTIONAL_OBJECTIVE_C_EXCEPTION_SOURCE" } else { "PUBLISHED_PACKAGE_SOURCE_FILE" }
            SourceRepository = $expectedRepository
            SourceCommit = $expectedCommit
            SourcePath = $sourcePath
            GitBlobSha1 = $source.ActualGitBlobSha1
            SizeBytes = $source.SizeBytes
            Sha256 = $source.Sha256
            ArchivePath = $relative
            ArchiveSourceMatch = "True"
        })
    }
    if ($crosswalk.Count -eq 0) { throw "No objc-sys archive source files were crosswalked." }

    $manifestDestination = Join-Path $OutputDirectory "package-context/objc-sys-Cargo.toml"
    $workspaceDestination = Join-Path $OutputDirectory "upstream-context/Cargo.toml"
    $licenseDestination = Join-Path $OutputDirectory "upstream-context/LICENSE.txt"
    foreach ($destination in @($manifestDestination, $workspaceDestination, $licenseDestination)) {
        New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
    }
    $manifestSource = Get-PinnedGitSourceFile -Repository $expectedRepository -Commit $expectedCommit -Path "$packagePath/Cargo.toml" -Destination $manifestDestination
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
    if ($packageName -cne "objc-sys" -or $packageVersion -cne "0.3.5" -or
        $packageLicense -cne "MIT" -or $packageRepository -cne "https://github.com/madsmtm/objc2" -or
        $links -cne "objc_0_3" -or $build -cne "build.rs" -or
        $packageManifest -match '(?m)^\s*license\.workspace\s*=\s*true') {
        throw "Pinned objc-sys package manifest identity, direct MIT declaration or native metadata mismatch."
    }
    if ($workspaceManifest -notmatch '(?m)"crates/\*"') {
        throw "Pinned objc2 workspace manifest does not include crates/*."
    }
    if ($workspaceManifest -match '(?ms)^\[workspace\.package\].*?^\[|\z') {
        $workspacePackage = [regex]::Match($workspaceManifest, '(?ms)^\[workspace\.package\](?<body>.*?)(?=^\[|\z)').Groups["body"].Value
        if ($workspacePackage -match '(?m)^\s*license\s*=') { throw "Workspace package license metadata unexpectedly exists; re-check direct/inherited license scope." }
    }
    if ($licenseText -notmatch '(?m)^MIT License\s*$' -or
        $licenseText -notmatch '(?is)Permission is hereby granted, free of charge' -or
        $licenseText -notmatch '(?is)copyright notice and this permission notice shall be included') {
        throw "Pinned repository-root LICENSE.txt does not contain the expected MIT grant and conditions."
    }

    $buildPath = Join-Path (Join-Path $sourceRoot "build.rs") "unused"
    $buildRow = @($crosswalk | Where-Object ArchivePath -ceq "build.rs")
    $exceptionRow = @($crosswalk | Where-Object ArchivePath -ceq "extern/exception.m")
    if ($buildRow.Count -ne 1 -or $exceptionRow.Count -ne 1) {
        throw "Pinned archive crosswalk must include build.rs and extern/exception.m exactly once."
    }
    $buildSource = Get-Content -LiteralPath (Join-Path $sourceRoot "build.rs") -Raw
    if ($buildSource -notmatch 'cargo:rustc-link-lib=dylib=objc' -or
        $buildSource -notmatch 'cargo:rustc-link-lib=dylib=objfw-rt' -or
        $buildSource -notmatch 'cc::Build::new' -or
        $buildSource -notmatch 'builder\.file\("extern/exception\.m"\)') {
        throw "Pinned build.rs does not match the archive-declared Objective-C link/build signals."
    }
    if ($packageManifest -notmatch '(?ms)\[build-dependencies\].*?cc\s*=\s*\{[^}]*optional\s*=\s*true' -or
        $packageManifest -notmatch '(?m)^\s*unstable-exception\s*=\s*\["cc"\]') {
        throw "Pinned manifest does not map the optional cc build dependency to unstable-exception."
    }

    foreach ($context in @(
        [pscustomobject]@{ Path = "crates/objc-sys/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST_SOURCE"; File = $manifestSource; Local = $manifestDestination },
        [pscustomobject]@{ Path = "Cargo.toml"; EvidenceType = "UPSTREAM_WORKSPACE_MANIFEST_CONTEXT"; File = $workspaceSource; Local = $workspaceDestination },
        [pscustomobject]@{ Path = "LICENSE.txt"; EvidenceType = "UPSTREAM_REPOSITORY_MIT_LICENSE_CONTEXT"; File = $licenseSource; Local = $licenseDestination }
    )) {
        $sourceEvidence.Add([pscustomobject]@{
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
        $packageContext.Add([pscustomobject]@{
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

if (@($crosswalk | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -ne 0) {
    throw "One or more published objc-sys source members failed exact pinned Git crosswalk."
}
$sourceEvidence | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$packageContext | Export-Csv -LiteralPath (Join-Path $OutputDirectory "objc-sys-0.3.5-package-context.csv") -NoTypeInformation -Encoding UTF8
$summary = @(
    "# P0.80 objc-sys 0.3.5 Pinned Source Evidence",
    "",
    "- Published archive members crosswalked to madsmtm/objc2@4fc083f1c6d6784577e38b0ee8dbd344481e2fd2 by size, SHA-256 and Git blob SHA-1: $($crosswalk.Count).",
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
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant() })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Every published objc-sys 0.3.5 source member matches the exact archive-derived commit and package path."
Write-Host "[PASS] Git blob SHA-1, byte size and SHA-256 identities match."
Write-Host "[PASS] Direct MIT manifest metadata, root LICENSE.txt and workspace scope are separately captured."
Write-Host "[PASS] build.rs, links metadata, optional cc feature and Objective-C exception source are verified."
Write-Host "[PASS] P0.17 objc-sys 0.3.5 queue row remains OPEN."
