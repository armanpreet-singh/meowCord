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
    $ArchiveEvidenceDirectory = Join-Path $RepoRoot "artifacts\gl-generator-0.14.0-crate-archive-evidence"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-gl-generator-0.14.0-source-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

$expectedRepository = "rust-windowing/gl-rs"
$expectedCommit = "ea503e8d5fb6d73c6030e6191ce738cd3bf3433e"
$expectedCargoLockChecksum = "1a95dfc23a2b4a9a2f5ab41d194f8bfda3cabec42af4e39f08c339eb2a0c124d"
$expectedManifestBlob = "e49ff88c9812101d5a7c048e0146ba7bb50ec62d"
$expectedReadmeBlob = "36d3e707b6c9adc64560b1c8b5ecf513503ff6d3"
$expectedLibraryBlob = "ebeb07be2556dbc27040f1b64159b15c35d9bed3"
$expectedLicenseBlob = "d645695673349e3947e8e5ae42332d0ac3164cd7"
$expectedWorkspaceBlob = "b4d7ce1d2ba739177ba1974e7de299edaaba0fca"
$expectedVersion = "0.14.0"
$expectedLicense = "Apache-2.0"
$expectedDeclaredRepository = "https://github.com/brendanzab/gl-rs/"
$expectedPackagePath = "gl_generator"

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-TomlString([string]$Text, [string]$Section, [string]$Key) {
    $sectionPattern = [regex]::Escape($Section)
    $sectionMatch = [regex]::Match($Text, "(?ms)^\[$sectionPattern\]\s*(?<body>.*?)(?=^\[|\z)")
    if (-not $sectionMatch.Success) { return "" }
    $keyPattern = [regex]::Escape($Key)
    $valueMatch = [regex]::Match([string]$sectionMatch.Groups["body"].Value, "(?m)^\s*$keyPattern\s*=\s*""(?<v>[^""]*)""\s*(?:#.*)?$")
    if ($valueMatch.Success) { return [string]$valueMatch.Groups["v"].Value }
    return ""
}
function Assert-SafeRelativePath([string]$Path) {
    $normalized = ([string]$Path).Replace("\", "/")
    if ([string]::IsNullOrWhiteSpace($normalized) -or $normalized.StartsWith("/") -or
        $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or
        $normalized.Contains(":") -or $normalized -match '[\x00-\x1f]') {
        throw "Unsafe pinned gl_generator source path '$Path'."
    }
    return $normalized
}
function Get-GlSourceFile([string]$Path, [string]$Destination) {
    $safe = Assert-SafeRelativePath $Path
    return Get-PinnedGitSourceFile -Repository $expectedRepository -Commit $expectedCommit -Path $safe -Destination $Destination
}
function Add-SourceEvidence([System.Collections.Generic.List[object]]$Records, [string]$Path, [string]$Type, [string]$Blob, [string]$Actual, [string]$Url, [string]$RelativePath, [int64]$Size, [string]$Sha) {
    $Records.Add([pscustomobject]@{
        Project = "slint-tokio"; Package = "gl_generator"; Version = $expectedVersion
        SourceRepository = $expectedRepository; SourceCommit = $expectedCommit
        SourcePath = $Path; SourceUrl = $Url; EvidenceType = $Type
        ExpectedGitBlobSha1 = $Blob; ActualGitBlobSha1 = $Actual
        SizeBytes = $Size; Sha256 = $Sha; RelativePath = $RelativePath
        DeclaredLicenseExpression = $expectedLicense
        CargoVcsPathInRepository = $pathInVcs; CargoVcsPathMetadataStatus = $pathMetadataStatus
        UpstreamPackagePath = $expectedPackagePath
        LicenseAbsenceStatus = ""; CheckedPaths = ""
    })
}

$archiveCsv = Join-Path $ArchiveEvidenceDirectory "gl-generator-0.14.0-crate-archives.csv"
if (-not (Test-Path -LiteralPath $archiveCsv -PathType Leaf)) { throw "gl_generator archive evidence CSV is missing: $archiveCsv" }
$archives = @(Import-Csv -LiteralPath $archiveCsv)
if ($archives.Count -ne 1) { throw "Expected exactly one gl_generator 0.14.0 archive row." }
$archive = $archives[0]
if ($archive.Package -cne "gl_generator" -or $archive.Version -cne $expectedVersion -or
    $archive.Project -cne "slint-tokio" -or $archive.CargoLockChecksumSha256 -cne $expectedCargoLockChecksum -or
    $archive.ArchiveSha256 -cne $expectedCargoLockChecksum -or $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.NormalizedManifestLicense -cne $expectedLicense -or
    $archive.SourceRepository -cne $expectedRepository -or $archive.VcsCommit -cne $expectedCommit -or
    -not [string]::IsNullOrEmpty([string]$archive.VcsPathInRepository) -or
    $archive.VcsPathMetadataStatus -notin @("EMPTY", "NOT_RECORDED") -or
    $archive.UpstreamPackagePath -cne $expectedPackagePath -or
    $archive.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED" -or $archive.BuildScriptPresent -cne "False") {
    throw "gl_generator 0.14.0 archive evidence does not reconcile with the exact locked package/source identity."
}

$vcsPath = Join-Path (Join-Path $ArchiveEvidenceDirectory "gl_generator-0.14.0/vcs-provenance") ".cargo_vcs_info.json"
if (-not (Test-Path -LiteralPath $vcsPath -PathType Leaf)) { throw "Captured gl_generator Cargo VCS provenance is missing." }
$vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
$pathProperty = $vcs.PSObject.Properties["path_in_vcs"]
$pathInVcs = if ($null -ne $pathProperty) { [string]$pathProperty.Value } else { "" }
$pathMetadataStatus = if ($null -eq $pathProperty) { "NOT_RECORDED" } elseif ([string]::IsNullOrWhiteSpace($pathInVcs)) { "EMPTY" } else { "PRESENT" }
if (([string]$vcs.git.sha1).ToLowerInvariant() -cne $expectedCommit -or
    (-not [string]::IsNullOrWhiteSpace($pathInVcs) -and $pathInVcs.Trim("/") -cne $expectedPackagePath) -or
    $pathMetadataStatus -cne $archive.VcsPathMetadataStatus) {
    throw "gl_generator Cargo VCS commit or optional path_in_vcs metadata conflicts with the archive evidence."
}
$pathInVcs = if ($null -ne $pathProperty) { [string]$pathProperty.Value } else { "" }
if (([string]$vcs.git.sha1).ToLowerInvariant() -cne $expectedCommit -or $pathInVcs.Trim("/") -cne $expectedPackagePath) {
    throw "gl_generator Cargo VCS metadata does not identify the pinned release commit/subdirectory."
}

$sourceRoot = Join-Path $OutputDirectory "gl-generator-0.14.0-source-evidence"
$group = "gl_generator-rust-windowing-gl-rs-$expectedCommit"
$records = New-Object System.Collections.Generic.List[object]

$manifestRel = "package-source/gl_generator/Cargo.toml"
$manifestPath = Join-Path (Join-Path $sourceRoot $group) $manifestRel
$manifestResult = Get-GlSourceFile -Path "gl_generator/Cargo.toml" -Destination $manifestPath
if ($manifestResult.ExpectedGitBlobSha1 -cne $expectedManifestBlob) { throw "Pinned gl_generator Cargo.toml Git blob changed." }
$manifestText = Get-Content -LiteralPath $manifestPath -Raw
$name = Get-TomlString $manifestText "package" "name"
$version = Get-TomlString $manifestText "package" "version"
$license = Get-TomlString $manifestText "package" "license"
$repository = Get-TomlString $manifestText "package" "repository"
$readme = Get-TomlString $manifestText "package" "readme"
$licenseFile = Get-TomlString $manifestText "package" "license-file"
$build = Get-TomlString $manifestText "package" "build"
$links = Get-TomlString $manifestText "package" "links"
if ($name -cne "gl_generator" -or $version -cne $expectedVersion -or $license -cne $expectedLicense -or
    $repository -cne $expectedDeclaredRepository -or $readme -cne "README.md" -or
    -not [string]::IsNullOrEmpty($licenseFile) -or -not [string]::IsNullOrEmpty($build) -or
    -not [string]::IsNullOrEmpty($links)) {
    throw "Pinned package manifest identity, Apache-2.0 declaration, README or no-build/no-links boundary mismatch."
}
Add-SourceEvidence $records "gl_generator/Cargo.toml" "PACKAGE_MANIFEST" $manifestResult.ExpectedGitBlobSha1 $manifestResult.ActualGitBlobSha1 $manifestResult.RawUrl "$group/$manifestRel" $manifestResult.SizeBytes $manifestResult.Sha256

$workspacePath = Join-Path (Join-Path $sourceRoot $group) "workspace/Cargo.toml"
$workspaceResult = Get-GlSourceFile -Path "Cargo.toml" -Destination $workspacePath
if ($workspaceResult.ExpectedGitBlobSha1 -cne $expectedWorkspaceBlob) { throw "Pinned workspace Cargo.toml Git blob changed." }
$workspaceText = Get-Content -LiteralPath $workspacePath -Raw
if ($workspaceText -notmatch '(?m)^\s*"gl_generator"\s*,?\s*$') { throw "Pinned workspace manifest no longer identifies gl_generator as a workspace member." }
Add-SourceEvidence $records "Cargo.toml" "WORKSPACE_MANIFEST" $workspaceResult.ExpectedGitBlobSha1 $workspaceResult.ActualGitBlobSha1 $workspaceResult.RawUrl "$group/workspace/Cargo.toml" $workspaceResult.SizeBytes $workspaceResult.Sha256

$readmePath = Join-Path (Join-Path $sourceRoot $group) "readme/README.md"
$readmeResult = Get-GlSourceFile -Path "gl_generator/README.md" -Destination $readmePath
if ($readmeResult.ExpectedGitBlobSha1 -cne $expectedReadmeBlob) { throw "Pinned gl_generator README Git blob changed." }
Add-SourceEvidence $records "gl_generator/README.md" "README_CONTEXT" $readmeResult.ExpectedGitBlobSha1 $readmeResult.ActualGitBlobSha1 $readmeResult.RawUrl "$group/readme/README.md" $readmeResult.SizeBytes $readmeResult.Sha256

$libraryPath = Join-Path (Join-Path $sourceRoot $group) "source/lib.rs"
$libraryResult = Get-GlSourceFile -Path "gl_generator/lib.rs" -Destination $libraryPath
if ($libraryResult.ExpectedGitBlobSha1 -cne $expectedLibraryBlob) { throw "Pinned gl_generator lib.rs Git blob changed." }
$libraryText = Get-Content -LiteralPath $libraryPath -Raw
if ($libraryText -notmatch '(?s)Licensed under the Apache License, Version 2\.0') { throw "Pinned gl_generator source header no longer identifies Apache-2.0." }
Add-SourceEvidence $records "gl_generator/lib.rs" "LIBRARY_SOURCE_HEADER" $libraryResult.ExpectedGitBlobSha1 $libraryResult.ActualGitBlobSha1 $libraryResult.RawUrl "$group/source/lib.rs" $libraryResult.SizeBytes $libraryResult.Sha256

$licensePath = Join-Path (Join-Path $sourceRoot $group) "repository-license/LICENSE"
$licenseResult = Get-GlSourceFile -Path "LICENSE" -Destination $licensePath
if ($licenseResult.ExpectedGitBlobSha1 -cne $expectedLicenseBlob) { throw "Pinned gl-rs repository LICENSE Git blob changed." }
$licenseText = Get-Content -LiteralPath $licensePath -Raw
if ($licenseText -notmatch '(?is)^\s*Apache License\s+Version 2\.0') { throw "Pinned repository LICENSE is not Apache License 2.0." }
Add-SourceEvidence $records "LICENSE" "REPOSITORY_LICENSE_TEXT" $licenseResult.ExpectedGitBlobSha1 $licenseResult.ActualGitBlobSha1 $licenseResult.RawUrl "$group/repository-license/LICENSE" $licenseResult.SizeBytes $licenseResult.Sha256

# Fail closed if a probed upstream path unexpectedly exists or the Git service cannot prove its absence.
$absencePaths = @(
    "LICENSE-APACHE", "LICENSE-MIT", "LICENSE.txt", "COPYING", "COPYRIGHT", "NOTICE", "UNLICENSE",
    "gl_generator/LICENSE", "gl_generator/LICENSE-APACHE", "gl_generator/LICENSE-MIT", "gl_generator/NOTICE",
    "gl_generator/build.rs"
)
foreach ($candidatePath in $absencePaths) {
    try {
        $blob = Get-PinnedGitBlobSha1 -Repository $expectedRepository -Commit $expectedCommit -Path $candidatePath
        if ($blob -match '^[0-9a-f]{40}$') { throw "Pinned upstream path unexpectedly exists: $candidatePath (blob $blob)." }
        throw "Pinned upstream lookup returned an invalid blob identity for $candidatePath."
    }
    catch {
        $message = $_.Exception.Message
        $expectedAbsent = "Pinned upstream Git tree has no regular blob for $expectedRepository/$candidatePath at commit $expectedCommit."
        if ($message -cne $expectedAbsent) { throw "Unable to verify expected absence of $candidatePath. $message" }
    }
}
$records.Add([pscustomobject]@{
    Project = "slint-tokio"; Package = "gl_generator"; Version = $expectedVersion
    SourceRepository = $expectedRepository; SourceCommit = $expectedCommit
    SourcePath = [string]::Join(";", [string[]]$absencePaths)
    SourceUrl = "https://github.com/$expectedRepository/tree/$expectedCommit"
    EvidenceType = "PINNED_SOURCE_PATHS_ABSENT"; ExpectedGitBlobSha1 = ""; ActualGitBlobSha1 = ""
    SizeBytes = 0; Sha256 = ""; RelativePath = ""; DeclaredLicenseExpression = $expectedLicense
    CargoVcsPathInRepository = $pathInVcs; CargoVcsPathMetadataStatus = $pathMetadataStatus
    UpstreamPackagePath = $expectedPackagePath
    LicenseAbsenceStatus = "ALL_PROBED_PATHS_ABSENT"; CheckedPaths = [string]::Join(";", [string[]]$absencePaths)
})

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$recordsPath = Join-Path $OutputDirectory "gl-generator-0.14.0-source-evidence.csv"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8
$manifestOutput = Join-Path $OutputDirectory "gl-generator-0.14.0-source-sha256.csv"
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $sourceRoot -File -Recurse | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName })
}
$manifestRows.Add([pscustomobject]@{ RelativePath = "gl-generator-0.14.0-source-evidence.csv"; SizeBytes = [int64](Get-Item $recordsPath).Length; Sha256 = Get-Sha256 $recordsPath })
$manifestRows | Export-Csv -LiteralPath $manifestOutput -NoTypeInformation -Encoding UTF8

Write-Host "[PASS] gl_generator manifest, workspace membership, README and source header match pinned Git blobs."
Write-Host "[PASS] Cargo VCS path_in_vcs is optional metadata; upstream package path is independently pinned by Git tree and workspace manifest."
Write-Host "[PASS] Root repository LICENSE is pinned Apache-2.0 context for the nested crate."
Write-Host "[PASS] Probed license/notice and build.rs paths are absent at the exact release commit."
Write-Host "[PASS] The missing crate-local license/build-script paths remain evidence facts, not legal clearance."
Clear-PinnedGitSourceStores
exit 0
