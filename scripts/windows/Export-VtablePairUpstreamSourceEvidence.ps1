[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {
    throw "ArchiveEvidenceDirectory is required; run the vtable-pair archive exporter first."
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-vtable-pair-051-source-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "vtable-pair-crate-archives.csv"
$packageCsv = Join-Path $ArchiveEvidenceDirectory "vtable-pair-package-files.csv"
foreach ($path in @($archiveCsv, $packageCsv)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required P0.78 archive evidence is missing: $path" }
}
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$packageRows = @(Import-Csv -LiteralPath $packageCsv)
$archiveNames = @($archiveRows | Select-Object -ExpandProperty Package -Unique)
if ($archiveRows.Count -ne 2 -or $archiveNames.Count -ne 2 -or
    @($archiveRows | Where-Object Package -ceq "vtable").Count -ne 1 -or
    @($archiveRows | Where-Object Package -ceq "vtable-macro").Count -ne 1) {
    throw "Expected exactly one published archive identity row for vtable and one for vtable-macro."
}

$expected = @{
    "vtable" = [pscustomobject]@{
        Version = "0.5.1"; Repository = "slint-ui/slint"
        Commit = "e436f546f71481d786cbc2a74316b1be1ef678c1"; PackagePath = "helper_crates/vtable"
        Checksum = "b61cfbcacfc3669ee9afb88566e2b5eb7de86ebcf7b81409c3f8a767e0e0e7ce"
    }
    "vtable-macro" = [pscustomobject]@{
        Version = "0.5.1"; Repository = "slint-ui/slint"
        Commit = "e436f546f71481d786cbc2a74316b1be1ef678c1"; PackagePath = "helper_crates/vtable/macro"
        Checksum = "66a8daeaea1a2d710306a00be752bda09b11011e4aa0e816ad768348491a1ab6"
    }
}
foreach ($archive in $archiveRows) {
    if (-not $expected.ContainsKey([string]$archive.Package)) { throw "Unexpected package in P0.78 archive evidence: $($archive.Package)" }
    $identity = $expected[[string]$archive.Package]
    if ($archive.Version -cne $identity.Version -or $archive.SourceRepository -cne $identity.Repository -or
        $archive.VcsCommit -cne $identity.Commit -or $archive.VcsPathInRepository -cne $identity.PackagePath -or
        $archive.CargoLockChecksumSha256 -cne $identity.Checksum -or
        $archive.ArchiveSha256 -cne $identity.Checksum -or $archive.ArchiveChecksumMatchesCargoLock -cne "True") {
        throw "P0.78 archive identity/checksum/source boundary mismatch for $($archive.Package)."
    }
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$sourceEvidence = [System.Collections.Generic.List[object]]::new()
$crosswalk = [System.Collections.Generic.List[object]]::new()
$probes = [System.Collections.Generic.List[object]]::new()
$packageContext = [System.Collections.Generic.List[object]]::new()
$sourceFileCounts = @{}
try {
    foreach ($archive in $archiveRows) {
        $name = [string]$archive.Package
        $identity = $expected[$name]
        $packagePath = [string]$identity.PackagePath
        $commit = ([string]$archive.VcsCommit).ToLowerInvariant()
        $rows = @($packageRows | Where-Object { $_.Package -ceq $name -and $_.Version -ceq $identity.Version })
        if ($rows.Count -eq 0) { throw "No package file inventory exists for $name." }
        $sourceFileCounts[$name] = 0
        $licenseSymlinkTargets = @{
            "vtable|LICENSES/MIT.txt" = [pscustomobject]@{
                TargetPath = "LICENSES/MIT.txt"; LinkBlobSha1 = "311c4dbf056ba54aed69fe3c0cd72b83c5509ef3"
            }
            "vtable|LICENSES/Apache-2.0.txt" = [pscustomobject]@{
                TargetPath = "LICENSES/Apache-2.0.txt"; LinkBlobSha1 = "85e6c3285921194baed55143030c30b46f66ba61"
            }
            "vtable-macro|LICENSES/MIT.txt" = [pscustomobject]@{
                TargetPath = "LICENSES/MIT.txt"; LinkBlobSha1 = "93480b448d2eb89cc71022532c371cefd21514fb"
            }
            "vtable-macro|LICENSES/Apache-2.0.txt" = [pscustomobject]@{
                TargetPath = "LICENSES/Apache-2.0.txt"; LinkBlobSha1 = "9f0f8ffdbe41352a0e120edb0b7431c09e5a75b9"
            }
        }
        foreach ($row in $rows) {
            $relative = ([string]$row.ArchiveRelativePath).Replace("\", "/")
            if ($row.Role -eq "CARGO_MANIFEST_NORMALIZED" -or $row.Role -eq "CARGO_VCS_METADATA") {
                $packageContext.Add([pscustomobject]@{
                    Project = $row.Project; Package = $name; Version = $identity.Version
                    ArchivePath = $relative; Role = $row.Role; Status = "GENERATED_PACKAGE_METADATA"
                    SourceRepository = $identity.Repository; SourceCommit = $commit
                    PackagePathInRepository = $packagePath
                    ArchiveSizeBytes = [int64]$row.SizeBytes; ArchiveSha256 = ([string]$row.Sha256).ToLowerInvariant()
                })
                continue
            }
            if ($relative -eq "Cargo.lock") {
                $packageContext.Add([pscustomobject]@{
                    Project = $row.Project; Package = $name; Version = $identity.Version
                    ArchivePath = $relative; Role = "PACKAGE_GENERATED_LOCKFILE_CONTEXT"
                    Status = "GENERATED_PACKAGE_LOCKFILE_NOT_UPSTREAM_SOURCE"
                    SourceRepository = $identity.Repository; SourceCommit = $commit
                    PackagePathInRepository = $packagePath
                    ArchiveSizeBytes = [int64]$row.SizeBytes; ArchiveSha256 = ([string]$row.Sha256).ToLowerInvariant()
                })
                continue
            }

            $sourceRelative = if ($relative -eq "Cargo.toml.orig") { "Cargo.toml" } else { $relative }
            $sourcePath = "$packagePath/$sourceRelative"
            $sourcePathKind = "REGULAR_FILE"
            $symlinkPath = ""
            $symlinkBlobSha1 = ""
            $licenseKey = "$name|$relative"
            if ($licenseSymlinkTargets.ContainsKey($licenseKey)) {
                $link = $licenseSymlinkTargets[$licenseKey]
                $symlinkPath = "$packagePath/$relative"
                $symlinkBlobSha1 = Get-PinnedGitBlobSha1 -Repository $identity.Repository -Commit $commit -Path $symlinkPath
                if ($symlinkBlobSha1 -cne $link.LinkBlobSha1) {
                    throw "Pinned $name license symlink identity mismatch at $symlinkPath. Expected $($link.LinkBlobSha1), found $symlinkBlobSha1."
                }
                $sourcePath = $link.TargetPath
                $sourcePathKind = "GIT_SYMLINK_TARGET"
            }

            $safeName = $name + "-" + ($relative -replace '[^A-Za-z0-9_.-]', '_')
            $destination = Join-Path (Join-Path $OutputDirectory "upstream-files") $safeName
            $source = Get-PinnedGitSourceFile -Repository $identity.Repository -Commit $commit -Path $sourcePath -Destination $destination
            $archiveSha = ([string]$row.Sha256).ToLowerInvariant()
            if ($source.Sha256 -cne $archiveSha -or $source.SizeBytes -ne [int64]$row.SizeBytes) {
                throw "Published $name archive bytes do not match pinned source $sourcePath (archive member $relative)."
            }
            if ($source.ExpectedGitBlobSha1 -cne $source.ActualGitBlobSha1) {
                throw "Published $name source Git blob identity mismatch at $sourcePath."
            }
            $crosswalk.Add([pscustomobject]@{
                Project = $row.Project; Package = $name; Version = $identity.Version
                ArchivePath = $relative; SourceRepository = $identity.Repository; SourceCommit = $commit
                PackagePathInRepository = $packagePath; SourcePath = $sourcePath; Role = $row.Role
                SourcePathKind = $sourcePathKind; SourceLinkPath = $symlinkPath; SourceLinkGitBlobSha1 = $symlinkBlobSha1
                ArchiveSizeBytes = [int64]$row.SizeBytes; SourceSizeBytes = $source.SizeBytes
                ArchiveSha256 = $archiveSha; SourceSha256 = $source.Sha256
                GitBlobSha1 = $source.ActualGitBlobSha1; ArchiveMatchesPinnedSource = "True"
            })
            $sourceEvidence.Add([pscustomobject]@{
                Project = $row.Project; Package = $name; Version = $identity.Version
                EvidenceType = if ($sourcePathKind -eq "GIT_SYMLINK_TARGET") { "PUBLISHED_ARCHIVE_SYMLINK_TARGET_FILE" } else { "PUBLISHED_ARCHIVE_SOURCE_FILE" }
                SourceRepository = $identity.Repository; SourceCommit = $commit
                PackagePathInRepository = $packagePath; SourcePath = $sourcePath
                GitBlobSha1 = $source.ActualGitBlobSha1; SizeBytes = $source.SizeBytes; Sha256 = $source.Sha256
                ArchivePath = $relative; ArchiveSourceMatch = "True"
                SourcePathKind = $sourcePathKind; SourceLinkPath = $symlinkPath; SourceLinkGitBlobSha1 = $symlinkBlobSha1
            })
            $sourceFileCounts[$name]++
        }
        if ($sourceFileCounts[$name] -eq 0) { throw "No source files were crosswalked for $name." }

        foreach ($path in @(
            "$packagePath/LICENSES/MIT.txt",
            "$packagePath/LICENSES/Apache-2.0.txt",
            "$packagePath/LICENSE.md",
            "$packagePath/LICENSE",
            "$packagePath/NOTICE",
            "$packagePath/build.rs"
        )) {
            try {
                $blob = Get-PinnedGitBlobSha1 -Repository $identity.Repository -Commit $commit -Path $path
                $probes.Add([pscustomobject]@{
                    Project = "slint-tokio"; Package = $name; Version = $identity.Version
                    EvidenceType = if ($path.EndsWith("build.rs")) { "BUILD_SCRIPT_SOURCE_PATH_PROBE" } else { "PACKAGE_LICENSE_NOTICE_PATH_PROBE" }
                    SourceRepository = $identity.Repository; SourceCommit = $commit
                    PackagePathInRepository = $packagePath; SourcePath = $path
                    Status = "PRESENT"; GitBlobSha1 = $blob
                })
            }
            catch {
                if ($_.Exception.Message -notmatch "has no regular blob") { throw }
                $probes.Add([pscustomobject]@{
                    Project = "slint-tokio"; Package = $name; Version = $identity.Version
                    EvidenceType = if ($path.EndsWith("build.rs")) { "BUILD_SCRIPT_SOURCE_PATH_PROBE" } else { "PACKAGE_LICENSE_NOTICE_PATH_PROBE" }
                    SourceRepository = $identity.Repository; SourceCommit = $commit
                    PackagePathInRepository = $packagePath; SourcePath = $path
                    Status = "ABSENT"; GitBlobSha1 = ""
                })
            }
        }
    }

    $rootContextFiles = @(
        [pscustomobject]@{ Path = "Cargo.toml"; Role = "UPSTREAM_WORKSPACE_MANIFEST_CONTEXT" },
        [pscustomobject]@{ Path = "LICENSE.md"; Role = "UPSTREAM_REPOSITORY_LICENSE_SCOPE_CONTEXT" },
        [pscustomobject]@{ Path = "LICENSES/MIT.txt"; Role = "UPSTREAM_MIT_LICENSE_TEXT_CONTEXT" },
        [pscustomobject]@{ Path = "LICENSES/Apache-2.0.txt"; Role = "UPSTREAM_APACHE_2_0_LICENSE_TEXT_CONTEXT" }
    )
    foreach ($context in $rootContextFiles) {
        $destination = Join-Path (Join-Path $OutputDirectory "upstream-context") ($context.Path -replace '/', '_')
        $file = Get-PinnedGitSourceFile -Repository "slint-ui/slint" -Commit "e436f546f71481d786cbc2a74316b1be1ef678c1" -Path $context.Path -Destination $destination
        $sourceEvidence.Add([pscustomobject]@{
            Project = "slint-tokio"; Package = "vtable/vtable-macro"; Version = "0.5.1"
            EvidenceType = $context.Role; SourceRepository = "slint-ui/slint"
            SourceCommit = "e436f546f71481d786cbc2a74316b1be1ef678c1"
            PackagePathInRepository = ""; SourcePath = $context.Path
            GitBlobSha1 = $file.ActualGitBlobSha1; SizeBytes = $file.SizeBytes
            Sha256 = $file.Sha256; ArchivePath = ""; ArchiveSourceMatch = "REPOSITORY_CONTEXT_NOT_PACKAGE_MEMBER"
        })
        $packageContext.Add([pscustomobject]@{
            Project = "slint-tokio"; Package = "vtable/vtable-macro"; Version = "0.5.1"
            ArchivePath = ""; Role = $context.Role; Status = "OUTSIDE_PUBLISHED_PACKAGE_ROOT"
            SourceRepository = "slint-ui/slint"; SourceCommit = "e436f546f71481d786cbc2a74316b1be1ef678c1"
            PackagePathInRepository = ""; ArchiveSizeBytes = $file.SizeBytes; ArchiveSha256 = $file.Sha256
        })
    }
}
finally {
    Clear-PinnedGitSourceStores
}
if ($crosswalk.Count -eq 0 -or @($crosswalk | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -ne 0) {
    throw "vtable package-pair source crosswalk did not verify every published source file."
}

$sourceEvidence | Export-Csv -LiteralPath (Join-Path $OutputDirectory "vtable-pair-source-evidence.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "vtable-pair-source-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$probes | Export-Csv -LiteralPath (Join-Path $OutputDirectory "vtable-pair-source-path-probes.csv") -NoTypeInformation -Encoding UTF8
$packageContext | Export-Csv -LiteralPath (Join-Path $OutputDirectory "vtable-pair-package-context.csv") -NoTypeInformation -Encoding UTF8
$summary = @(
    "# P0.78 vtable 0.5.1 Package-Pair Pinned Source Evidence", "",
    "- Both archives derive from slint-ui/slint commit e436f546f71481d786cbc2a74316b1be1ef678c1.",
    "- vtable package path: helper_crates/vtable; published source files matched: $($sourceFileCounts['vtable']).",
    "- vtable-macro package path: helper_crates/vtable/macro; published source files matched: $($sourceFileCounts['vtable-macro']).",
    "- Published Cargo.lock files are recorded as generated package context rather than falsely crosswalked to upstream source.",
    "- Package LICENSES symlink pointers are verified by Git blob SHA-1; their published archive bytes are crosswalked to the resolved root LICENSES target files.",
    "- Each published source file is matched by size, SHA-256 and target Git blob SHA-1.",
    "- Both package-local LICENSES/MIT.txt and LICENSES/Apache-2.0.txt files are crosswalked from the actual crate archives.",
    "- Root LICENSE.md, workspace Cargo.toml and canonical MIT/Apache texts are retained as separate repository context, not substituted for package members.",
    "- The P0.17 rows remain OPEN; evidence is not legal clearance."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "vtable-pair-source-summary.md") -Value $summary -Encoding UTF8

$manifestPath = Join-Path $OutputDirectory "vtable-pair-source-evidence-sha256.csv"
$manifestRows = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{
        RelativePath = $relative; SizeBytes = [int64]$file.Length
        Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Both vtable 0.5.1 packages match the exact archive-derived immutable Git commit and package paths."
Write-Host "[PASS] All published source files match by file size, SHA-256 and Git blob SHA-1."
Write-Host "[PASS] Package-local MIT and Apache-2.0 license texts are source-crosswalked from the published crates."
Write-Host "[PASS] Workspace root manifest and license texts are captured separately as repository context."
Write-Host "[PASS] Both P0.17 queue rows remain OPEN; no legal conclusion is inferred."
