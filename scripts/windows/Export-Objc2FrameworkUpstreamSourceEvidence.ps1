[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {
    $ArchiveEvidenceDirectory = Join-Path $RepoRoot "artifacts\objc2-app-kit-0.2.2-crate-archive-evidence"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-objc2-app-kit-0.2.2-source-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "objc2-app-kit-0.2.2-crate-archives.csv"
if (-not (Test-Path -LiteralPath $archiveCsv -PathType Leaf)) {
    throw "objc2-app-kit 0.2.2 archive evidence CSV not found: $archiveCsv"
}
$expectedRepository = "madsmtm/objc2"
$expectedLicense = "MIT"
$expectedVersion = "0.2.2"
$expectedChecksum = "e4e89ad9e3d7d297152b17d39ed92cd50ca8063a89a9fa569046d41568891eff"
$expectedCommit = "e282618be4c3a3b9542957e0c8540e9588472ce8"
$expectedPath = "framework-crates/objc2-app-kit"

function Get-Sha256 {
    param([Parameter(Mandatory = $true)][string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-GitBlobSha1 {
    param([Parameter(Mandatory = $true)][string]$Path)
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $prefix = [System.Text.Encoding]::UTF8.GetBytes(("blob {0}" -f $bytes.Length) + [char]0)
    $payload = New-Object byte[] ($prefix.Length + $bytes.Length)
    [System.Buffer]::BlockCopy($prefix, 0, $payload, 0, $prefix.Length)
    [System.Buffer]::BlockCopy($bytes, 0, $payload, $prefix.Length, $bytes.Length)
    $sha = [System.Security.Cryptography.SHA1]::Create()
    try {
        return ([System.BitConverter]::ToString($sha.ComputeHash($payload))).Replace("-", "").ToLowerInvariant()
    }
    finally { $sha.Dispose() }
}
function Get-TomlSection {
    param([string]$Text, [string]$Section)
    $escaped = [regex]::Escape($Section)
    $match = [regex]::Match($Text, "(?ms)^\[$escaped\]\s*(?<body>.*?)(?=^\[|\z)")
    if ($match.Success) { return [string]$match.Groups["body"].Value }
    return ""
}
function Get-TomlString {
    param([string]$Text, [string]$Section, [string]$Key)
    $body = Get-TomlSection -Text $Text -Section $Section
    $escapedKey = [regex]::Escape($Key)
    $match = [regex]::Match($body, "(?m)^\s*$escapedKey\s*=\s*""(?<value>[^""]+)""\s*(?:#.*)?$")
    if ($match.Success) { return [string]$match.Groups["value"].Value }
    return ""
}
function Assert-SafeSourcePath {
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.Trim("/") -eq ".") { return "" }
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":") -or
        $normalized -match '[\x00-\x1f]') {
        throw "Unsafe upstream source path: '$Path'."
    }
    return $normalized.Trim("/")
}
$script:GitObjectDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-objc2-app-kit-git-" + [guid]::NewGuid().ToString("N"))
$script:GitObjectCommit = ""

function Get-PinnedGitBlobSha1 {
    param([string]$Repository, [string]$Commit, [string]$Path)
    if ($Repository -cne $expectedRepository) { throw "Unexpected Git object repository: '$Repository'." }
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Git object lookup requires an immutable 40-character commit SHA." }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Git object lookup requires a non-empty repository path." }

    if ([string]::IsNullOrWhiteSpace($script:GitObjectCommit)) {
        New-Item -ItemType Directory -Path $script:GitObjectDirectory -Force | Out-Null
        & git -C $script:GitObjectDirectory init --quiet
        if ($LASTEXITCODE -ne 0) { throw "Could not initialize the temporary upstream Git object store." }
        & git -C $script:GitObjectDirectory fetch --quiet --no-tags --depth=1 "https://github.com/$Repository.git" $Commit
        if ($LASTEXITCODE -ne 0) { throw "Could not fetch immutable upstream commit $Commit from $Repository using Git transport." }
        $script:GitObjectCommit = $Commit
    }
    elseif ($script:GitObjectCommit -cne $Commit) {
        throw "One source-evidence export cannot mix upstream Git commits."
    }

    return Get-GitTreeBlobSha1 -GitDirectory $script:GitObjectDirectory -Commit $Commit -Path $Path
}

function Get-GitTreeBlobSha1 {
    param([string]$GitDirectory, [string]$Commit, [string]$Path)
    if ($Commit -notmatch '^[0-9a-f]{40}

function Get-SourceFile {
    param([string]$Repository, [string]$Commit, [string]$Path, [string]$Destination)
    if ($Repository -cne $expectedRepository) { throw "Unexpected objc2 upstream repository: '$Repository'." }
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Source commit is not an immutable 40-character SHA: '$Commit'." }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Cannot fetch an empty upstream source path." }
    $encodedPath = (($Path -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    $rawUrl = "https://raw.githubusercontent.com/$Repository/$Commit/$encodedPath"
    $expectedBlob = Get-PinnedGitBlobSha1 -Repository $Repository -Commit $Commit -Path $Path
    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null
    Invoke-WebRequest -Uri $rawUrl -OutFile $Destination -UseBasicParsing
    $actualBlob = Get-GitBlobSha1 -Path $Destination
    if ($actualBlob -cne $expectedBlob) {
        throw "Pinned Git blob mismatch for $Repository/$Path at commit $Commit. Expected $expectedBlob, found $actualBlob."
    }
    return [pscustomobject]@{
        ExpectedGitBlobSha1 = $expectedBlob
        ActualGitBlobSha1 = $actualBlob
        SizeBytes = [int64](Get-Item -LiteralPath $Destination).Length
        Sha256 = Get-Sha256 -Path $Destination
        RawUrl = $rawUrl
    }
}

$archives = @(Import-Csv -LiteralPath $archiveCsv)
if ($archives.Count -ne 1) { throw "Expected exactly one unique objc2-app-kit 0.2.2 archive row; found $($archives.Count)." }
$archive = $archives[0]
if ($archive.Package -cne "objc2-app-kit" -or $archive.Version -cne $expectedVersion -or
    $archive.Projects -cne "slint-tokio" -or $archive.ProjectLockfileCount -ne "1" -or
    $archive.CargoLockChecksumSha256 -cne $expectedChecksum -or $archive.ArchiveSha256 -cne $expectedChecksum -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.ExpectedLicenseExpression -cne $expectedLicense -or $archive.NormalizedManifestLicense -cne $expectedLicense -or
    $archive.SourceRepository -cne $expectedRepository -or $archive.VcsCommit -cne $expectedCommit -or
    $archive.VcsPathInRepository -cne $expectedPath -or $archive.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED") {
    throw "objc2-app-kit archive row does not match the exact 0.2.2 Slint-only P0.17 scope."
}

$packageKey = "objc2-app-kit-$expectedVersion"
$vcsFile = Join-Path $ArchiveEvidenceDirectory ("package-evidence/" + $packageKey + "/vcs-provenance/cargo-vcs-info.json")
if (-not (Test-Path -LiteralPath $vcsFile -PathType Leaf)) { throw "Captured Cargo VCS provenance is missing for $packageKey." }
$vcs = Get-Content -LiteralPath $vcsFile -Raw | ConvertFrom-Json
$vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
$vcsPath = Assert-SafeSourcePath -Path ([string]$vcs.path_in_vcs)
if ($vcsCommit -cne $expectedCommit -or $vcsPath -cne $expectedPath -or
    $vcsCommit -cne [string]$archive.VcsCommit.ToLowerInvariant() -or $vcsPath -cne [string]$archive.VcsPathInRepository) {
    throw "objc2-app-kit 0.2.2 archive VCS provenance does not match the pinned release commit/path. Commit '$vcsCommit', path '$vcsPath'."
}

$sourceRoot = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-source-evidence"
$safeGroup = "objc2-app-kit-madsmtm-objc2-$vcsCommit"
$records = New-Object System.Collections.Generic.List[object]

$packageManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "package-source/objc2-app-kit-0.2.2/Cargo.toml"
$packageResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "framework-crates/objc2-app-kit/Cargo.toml" -Destination $packageManifestPath
$packageText = Get-Content -LiteralPath $packageManifestPath -Raw
$packageName = Get-TomlString -Text $packageText -Section "package" -Key "name"
$packageVersion = Get-TomlString -Text $packageText -Section "package" -Key "version"
$packageLicense = Get-TomlString -Text $packageText -Section "package" -Key "license"
$packageRepository = Get-TomlString -Text $packageText -Section "package" -Key "repository"
$repositoryInherited = [regex]::IsMatch($packageText, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
$licenseInherited = [regex]::IsMatch($packageText, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
if ($packageName -cne "objc2-app-kit" -or $packageVersion -cne $expectedVersion -or
    $packageLicense -cne $expectedLicense -or $packageRepository -cne "https://github.com/madsmtm/objc2" -or
    $repositoryInherited -or $licenseInherited) {
    throw "Pinned objc2-app-kit 0.2.2 manifest must declare exact identity, MIT and repository directly without workspace inheritance."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "framework-crates/objc2-app-kit/Cargo.toml"
    SourceUrl = $packageResult.RawUrl
    EvidenceType = "PACKAGE_MANIFEST"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = 'license = "MIT"'
    RepositoryDeclaration = $packageRepository
    LicenseEvidenceKind = "PACKAGE_EXPLICIT_MIT_AND_REPOSITORY"
    ExpectedGitBlobSha1 = $packageResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $packageResult.ActualGitBlobSha1
    SizeBytes = $packageResult.SizeBytes
    Sha256 = $packageResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/package-source/objc2-app-kit-0.2.2/Cargo.toml"
})

$workspaceManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "workspace-source/Cargo.toml"
$workspaceResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "Cargo.toml" -Destination $workspaceManifestPath
$workspaceText = Get-Content -LiteralPath $workspaceManifestPath -Raw
$workspaceMembers = [regex]::IsMatch($workspaceText, '(?m)"framework-crates/\*"(?:\s*,|\s*$)')
$workspacePackageSection = Get-TomlSection -Text $workspaceText -Section "workspace.package"
if (-not $workspaceMembers -or -not [string]::IsNullOrWhiteSpace($workspacePackageSection)) {
    throw "Pinned objc2-app-kit 0.2.2 workspace must include framework-crates/* and must not supply inherited workspace package metadata."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "Cargo.toml"
    SourceUrl = $workspaceResult.RawUrl
    EvidenceType = "WORKSPACE_MEMBERSHIP"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "No workspace.package.license field"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "WORKSPACE_MEMBERSHIP_ONLY_NO_LICENSE_INHERITANCE"
    ExpectedGitBlobSha1 = $workspaceResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $workspaceResult.ActualGitBlobSha1
    SizeBytes = $workspaceResult.SizeBytes
    Sha256 = $workspaceResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/workspace-source/Cargo.toml"
})

$licenseDestination = Join-Path (Join-Path $sourceRoot $safeGroup) "license-scope/LICENSE.txt"
$licenseResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "LICENSE.txt" -Destination $licenseDestination
$licenseText = Get-Content -LiteralPath $licenseDestination -Raw
if ($licenseText -notmatch '(?m)^MIT License\s*$' -or
    $licenseText -notmatch '(?is)Permission is hereby granted, free of charge' -or
    $licenseText -notmatch '(?is)copyright notice and this permission notice shall be included') {
    throw "Pinned objc2-app-kit 0.2.2 LICENSE.txt does not contain the expected MIT grant and conditions."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "LICENSE.txt"
    SourceUrl = $licenseResult.RawUrl
    EvidenceType = "LICENSE_SCOPE_SOURCE"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "MIT License text"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "VERSIONED_ROOT_MIT_LICENSE_TEXT"
    ExpectedGitBlobSha1 = $licenseResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $licenseResult.ActualGitBlobSha1
    SizeBytes = $licenseResult.SizeBytes
    Sha256 = $licenseResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/license-scope/LICENSE.txt"
})

if ($records.Count -ne 3 -or
    @($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "WORKSPACE_MEMBERSHIP").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "LICENSE_SCOPE_SOURCE").Count -ne 1) {
    throw "Expected one package manifest, one workspace membership manifest and one license scope source."
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$recordsPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-summary.md"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{
        RelativePath = $relative
        SizeBytes = [int64]$file.Length
        Sha256 = Get-Sha256 -Path $file.FullName
    })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
$verifiedBlobCount = @($records | Where-Object { $_.ExpectedGitBlobSha1 -eq $_.ActualGitBlobSha1 }).Count
if ($verifiedBlobCount -ne 3) { throw "One or more objc2-app-kit 0.2.2 source files failed Git blob identity verification." }
$summary = @(
    "# P0.40 objc2-app-kit 0.2.2 Pinned Source Evidence",
    "",
    "- Package manifests: 1",
    "- Workspace membership manifests: 1",
    "- License scope sources: 1",
    "- Archive-derived immutable commit: $vcsCommit",
    "- Source path in repository: $vcsPath",
    "- Package license declaration: MIT (explicit in the package manifest)",
    "- Package repository declaration: $packageRepository (explicit in the package manifest)",
    "- Workspace package license inheritance: none",
    "- Verified Git blob SHA-1 identities: $verifiedBlobCount",
    "- SHA-256/size manifest entries: $($manifestRows.Count)",
    "",
    "The version-pinned LICENSE.txt contains the MIT grant and conditions. This source capture does not establish the full scope of generated/native materials or approve redistribution. The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8
Write-Host "[PASS] Captured objc2-app-kit 0.2.2 package manifest at the archive-derived immutable commit."
Write-Host "[PASS] Verified package MIT and repository metadata are direct, not workspace-inherited."
Write-Host "[PASS] Verified workspace membership and absence of inherited package license metadata."
Write-Host "[PASS] Captured version-pinned LICENSE.txt with MIT grant and conditions."
Write-Host "[PASS] Verified all three source files against Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
) { throw "Git object lookup requires an immutable commit SHA." }
    if ([string]::IsNullOrWhiteSpace($script:GitObjectCommit)) {
        New-Item -ItemType Directory -Path $script:GitObjectDirectory -Force | Out-Null
        & git -C $script:GitObjectDirectory init --quiet
        if ($LASTEXITCODE -ne 0) { throw "Could not initialize temporary Git object store." }
        & git -C $script:GitObjectDirectory fetch --quiet --no-tags --depth=1 "https://github.com/$Repository.git" $Commit
        if ($LASTEXITCODE -ne 0) { throw "Could not fetch pinned Git commit $Commit from $Repository using Git transport." }
        $script:GitObjectCommit = $Commit
    }
    elseif ($script:GitObjectCommit -cne $Commit) {
        throw "One exporter invocation cannot mix upstream Git commits."
    }
    $objectSpec = "{0}:{1}" -f $Commit, $Path
    $blob = (& git -C $script:GitObjectDirectory rev-parse --verify $objectSpec 2>$null | Out-String).Trim().ToLowerInvariant()
    if ($LASTEXITCODE -ne 0 -or $blob -notmatch '^[0-9a-f]{40}
    param([string]$Repository, [string]$Commit, [string]$Path, [string]$Destination)
    if ($Repository -cne $expectedRepository) { throw "Unexpected objc2 upstream repository: '$Repository'." }
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Source commit is not an immutable 40-character SHA: '$Commit'." }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Cannot fetch an empty upstream source path." }
    $encodedPath = (($Path -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    $rawUrl = "https://raw.githubusercontent.com/$Repository/$Commit/$encodedPath"
    $expectedBlob = Get-PinnedGitBlobSha1 -Repository $Repository -Commit $Commit -Path $Path
    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null
    Invoke-WebRequest -Uri $rawUrl -OutFile $Destination -UseBasicParsing
    $actualBlob = Get-GitBlobSha1 -Path $Destination
    if ($actualBlob -cne $expectedBlob) {
        throw "Pinned Git blob mismatch for $Repository/$Path at commit $Commit. Expected $expectedBlob, found $actualBlob."
    }
    return [pscustomobject]@{
        ExpectedGitBlobSha1 = $expectedBlob
        ActualGitBlobSha1 = $actualBlob
        SizeBytes = [int64](Get-Item -LiteralPath $Destination).Length
        Sha256 = Get-Sha256 -Path $Destination
        RawUrl = $rawUrl
    }
}

$archives = @(Import-Csv -LiteralPath $archiveCsv)
if ($archives.Count -ne 1) { throw "Expected exactly one unique objc2-app-kit 0.2.2 archive row; found $($archives.Count)." }
$archive = $archives[0]
if ($archive.Package -cne "objc2-app-kit" -or $archive.Version -cne $expectedVersion -or
    $archive.Projects -cne "slint-tokio" -or $archive.ProjectLockfileCount -ne "1" -or
    $archive.CargoLockChecksumSha256 -cne $expectedChecksum -or $archive.ArchiveSha256 -cne $expectedChecksum -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.ExpectedLicenseExpression -cne $expectedLicense -or $archive.NormalizedManifestLicense -cne $expectedLicense -or
    $archive.SourceRepository -cne $expectedRepository -or $archive.VcsCommit -cne $expectedCommit -or
    $archive.VcsPathInRepository -cne $expectedPath -or $archive.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED") {
    throw "objc2-app-kit archive row does not match the exact 0.2.2 Slint-only P0.17 scope."
}

$packageKey = "objc2-app-kit-$expectedVersion"
$vcsFile = Join-Path $ArchiveEvidenceDirectory ("package-evidence/" + $packageKey + "/vcs-provenance/cargo-vcs-info.json")
if (-not (Test-Path -LiteralPath $vcsFile -PathType Leaf)) { throw "Captured Cargo VCS provenance is missing for $packageKey." }
$vcs = Get-Content -LiteralPath $vcsFile -Raw | ConvertFrom-Json
$vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
$vcsPath = Assert-SafeSourcePath -Path ([string]$vcs.path_in_vcs)
if ($vcsCommit -cne $expectedCommit -or $vcsPath -cne $expectedPath -or
    $vcsCommit -cne [string]$archive.VcsCommit.ToLowerInvariant() -or $vcsPath -cne [string]$archive.VcsPathInRepository) {
    throw "objc2-app-kit 0.2.2 archive VCS provenance does not match the pinned release commit/path. Commit '$vcsCommit', path '$vcsPath'."
}

$sourceRoot = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-source-evidence"
$safeGroup = "objc2-app-kit-madsmtm-objc2-$vcsCommit"
$records = New-Object System.Collections.Generic.List[object]

$packageManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "package-source/objc2-app-kit-0.2.2/Cargo.toml"
$packageResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "framework-crates/objc2-app-kit/Cargo.toml" -Destination $packageManifestPath
$packageText = Get-Content -LiteralPath $packageManifestPath -Raw
$packageName = Get-TomlString -Text $packageText -Section "package" -Key "name"
$packageVersion = Get-TomlString -Text $packageText -Section "package" -Key "version"
$packageLicense = Get-TomlString -Text $packageText -Section "package" -Key "license"
$packageRepository = Get-TomlString -Text $packageText -Section "package" -Key "repository"
$repositoryInherited = [regex]::IsMatch($packageText, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
$licenseInherited = [regex]::IsMatch($packageText, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
if ($packageName -cne "objc2-app-kit" -or $packageVersion -cne $expectedVersion -or
    $packageLicense -cne $expectedLicense -or $packageRepository -cne "https://github.com/madsmtm/objc2" -or
    $repositoryInherited -or $licenseInherited) {
    throw "Pinned objc2-app-kit 0.2.2 manifest must declare exact identity, MIT and repository directly without workspace inheritance."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "framework-crates/objc2-app-kit/Cargo.toml"
    SourceUrl = $packageResult.RawUrl
    EvidenceType = "PACKAGE_MANIFEST"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = 'license = "MIT"'
    RepositoryDeclaration = $packageRepository
    LicenseEvidenceKind = "PACKAGE_EXPLICIT_MIT_AND_REPOSITORY"
    ExpectedGitBlobSha1 = $packageResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $packageResult.ActualGitBlobSha1
    SizeBytes = $packageResult.SizeBytes
    Sha256 = $packageResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/package-source/objc2-app-kit-0.2.2/Cargo.toml"
})

$workspaceManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "workspace-source/Cargo.toml"
$workspaceResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "Cargo.toml" -Destination $workspaceManifestPath
$workspaceText = Get-Content -LiteralPath $workspaceManifestPath -Raw
$workspaceMembers = [regex]::IsMatch($workspaceText, '(?m)"framework-crates/\*"(?:\s*,|\s*$)')
$workspacePackageSection = Get-TomlSection -Text $workspaceText -Section "workspace.package"
if (-not $workspaceMembers -or -not [string]::IsNullOrWhiteSpace($workspacePackageSection)) {
    throw "Pinned objc2-app-kit 0.2.2 workspace must include framework-crates/* and must not supply inherited workspace package metadata."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "Cargo.toml"
    SourceUrl = $workspaceResult.RawUrl
    EvidenceType = "WORKSPACE_MEMBERSHIP"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "No workspace.package.license field"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "WORKSPACE_MEMBERSHIP_ONLY_NO_LICENSE_INHERITANCE"
    ExpectedGitBlobSha1 = $workspaceResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $workspaceResult.ActualGitBlobSha1
    SizeBytes = $workspaceResult.SizeBytes
    Sha256 = $workspaceResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/workspace-source/Cargo.toml"
})

$licenseDestination = Join-Path (Join-Path $sourceRoot $safeGroup) "license-scope/LICENSE.txt"
$licenseResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "LICENSE.txt" -Destination $licenseDestination
$licenseText = Get-Content -LiteralPath $licenseDestination -Raw
if ($licenseText -notmatch '(?m)^MIT License\s*$' -or
    $licenseText -notmatch '(?is)Permission is hereby granted, free of charge' -or
    $licenseText -notmatch '(?is)copyright notice and this permission notice shall be included') {
    throw "Pinned objc2-app-kit 0.2.2 LICENSE.txt does not contain the expected MIT grant and conditions."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "LICENSE.txt"
    SourceUrl = $licenseResult.RawUrl
    EvidenceType = "LICENSE_SCOPE_SOURCE"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "MIT License text"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "VERSIONED_ROOT_MIT_LICENSE_TEXT"
    ExpectedGitBlobSha1 = $licenseResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $licenseResult.ActualGitBlobSha1
    SizeBytes = $licenseResult.SizeBytes
    Sha256 = $licenseResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/license-scope/LICENSE.txt"
})

if ($records.Count -ne 3 -or
    @($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "WORKSPACE_MEMBERSHIP").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "LICENSE_SCOPE_SOURCE").Count -ne 1) {
    throw "Expected one package manifest, one workspace membership manifest and one license scope source."
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$recordsPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-summary.md"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{
        RelativePath = $relative
        SizeBytes = [int64]$file.Length
        Sha256 = Get-Sha256 -Path $file.FullName
    })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
$verifiedBlobCount = @($records | Where-Object { $_.ExpectedGitBlobSha1 -eq $_.ActualGitBlobSha1 }).Count
if ($verifiedBlobCount -ne 3) { throw "One or more objc2-app-kit 0.2.2 source files failed Git blob identity verification." }
$summary = @(
    "# P0.40 objc2-app-kit 0.2.2 Pinned Source Evidence",
    "",
    "- Package manifests: 1",
    "- Workspace membership manifests: 1",
    "- License scope sources: 1",
    "- Archive-derived immutable commit: $vcsCommit",
    "- Source path in repository: $vcsPath",
    "- Package license declaration: MIT (explicit in the package manifest)",
    "- Package repository declaration: $packageRepository (explicit in the package manifest)",
    "- Workspace package license inheritance: none",
    "- Verified Git blob SHA-1 identities: $verifiedBlobCount",
    "- SHA-256/size manifest entries: $($manifestRows.Count)",
    "",
    "The version-pinned LICENSE.txt contains the MIT grant and conditions. This source capture does not establish the full scope of generated/native materials or approve redistribution. The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8
Write-Host "[PASS] Captured objc2-app-kit 0.2.2 package manifest at the archive-derived immutable commit."
Write-Host "[PASS] Verified package MIT and repository metadata are direct, not workspace-inherited."
Write-Host "[PASS] Verified workspace membership and absence of inherited package license metadata."
Write-Host "[PASS] Captured version-pinned LICENSE.txt with MIT grant and conditions."
Write-Host "[PASS] Verified all three source files against Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
) {
        throw "Pinned Git tree has no regular blob for $Repository/$Path at $Commit."
    }
    return $blob
}

function Get-SourceFile {
    param([string]$Repository, [string]$Commit, [string]$Path, [string]$Destination)
    if ($Repository -cne $expectedRepository) { throw "Unexpected objc2 upstream repository: '$Repository'." }
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Source commit is not an immutable 40-character SHA: '$Commit'." }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Cannot fetch an empty upstream source path." }
    $encodedPath = (($Path -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    $rawUrl = "https://raw.githubusercontent.com/$Repository/$Commit/$encodedPath"
    $expectedBlob = Get-PinnedGitBlobSha1 -Repository $Repository -Commit $Commit -Path $Path
    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null
    Invoke-WebRequest -Uri $rawUrl -OutFile $Destination -UseBasicParsing
    $actualBlob = Get-GitBlobSha1 -Path $Destination
    if ($actualBlob -cne $expectedBlob) {
        throw "Pinned Git blob mismatch for $Repository/$Path at commit $Commit. Expected $expectedBlob, found $actualBlob."
    }
    return [pscustomobject]@{
        ExpectedGitBlobSha1 = $expectedBlob
        ActualGitBlobSha1 = $actualBlob
        SizeBytes = [int64](Get-Item -LiteralPath $Destination).Length
        Sha256 = Get-Sha256 -Path $Destination
        RawUrl = $rawUrl
    }
}

$archives = @(Import-Csv -LiteralPath $archiveCsv)
if ($archives.Count -ne 1) { throw "Expected exactly one unique objc2-app-kit 0.2.2 archive row; found $($archives.Count)." }
$archive = $archives[0]
if ($archive.Package -cne "objc2-app-kit" -or $archive.Version -cne $expectedVersion -or
    $archive.Projects -cne "slint-tokio" -or $archive.ProjectLockfileCount -ne "1" -or
    $archive.CargoLockChecksumSha256 -cne $expectedChecksum -or $archive.ArchiveSha256 -cne $expectedChecksum -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.ExpectedLicenseExpression -cne $expectedLicense -or $archive.NormalizedManifestLicense -cne $expectedLicense -or
    $archive.SourceRepository -cne $expectedRepository -or $archive.VcsCommit -cne $expectedCommit -or
    $archive.VcsPathInRepository -cne $expectedPath -or $archive.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED") {
    throw "objc2-app-kit archive row does not match the exact 0.2.2 Slint-only P0.17 scope."
}

$packageKey = "objc2-app-kit-$expectedVersion"
$vcsFile = Join-Path $ArchiveEvidenceDirectory ("package-evidence/" + $packageKey + "/vcs-provenance/cargo-vcs-info.json")
if (-not (Test-Path -LiteralPath $vcsFile -PathType Leaf)) { throw "Captured Cargo VCS provenance is missing for $packageKey." }
$vcs = Get-Content -LiteralPath $vcsFile -Raw | ConvertFrom-Json
$vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
$vcsPath = Assert-SafeSourcePath -Path ([string]$vcs.path_in_vcs)
if ($vcsCommit -cne $expectedCommit -or $vcsPath -cne $expectedPath -or
    $vcsCommit -cne [string]$archive.VcsCommit.ToLowerInvariant() -or $vcsPath -cne [string]$archive.VcsPathInRepository) {
    throw "objc2-app-kit 0.2.2 archive VCS provenance does not match the pinned release commit/path. Commit '$vcsCommit', path '$vcsPath'."
}

$sourceRoot = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-source-evidence"
$safeGroup = "objc2-app-kit-madsmtm-objc2-$vcsCommit"
$records = New-Object System.Collections.Generic.List[object]

$packageManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "package-source/objc2-app-kit-0.2.2/Cargo.toml"
$packageResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "framework-crates/objc2-app-kit/Cargo.toml" -Destination $packageManifestPath
$packageText = Get-Content -LiteralPath $packageManifestPath -Raw
$packageName = Get-TomlString -Text $packageText -Section "package" -Key "name"
$packageVersion = Get-TomlString -Text $packageText -Section "package" -Key "version"
$packageLicense = Get-TomlString -Text $packageText -Section "package" -Key "license"
$packageRepository = Get-TomlString -Text $packageText -Section "package" -Key "repository"
$repositoryInherited = [regex]::IsMatch($packageText, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
$licenseInherited = [regex]::IsMatch($packageText, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
if ($packageName -cne "objc2-app-kit" -or $packageVersion -cne $expectedVersion -or
    $packageLicense -cne $expectedLicense -or $packageRepository -cne "https://github.com/madsmtm/objc2" -or
    $repositoryInherited -or $licenseInherited) {
    throw "Pinned objc2-app-kit 0.2.2 manifest must declare exact identity, MIT and repository directly without workspace inheritance."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "framework-crates/objc2-app-kit/Cargo.toml"
    SourceUrl = $packageResult.RawUrl
    EvidenceType = "PACKAGE_MANIFEST"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = 'license = "MIT"'
    RepositoryDeclaration = $packageRepository
    LicenseEvidenceKind = "PACKAGE_EXPLICIT_MIT_AND_REPOSITORY"
    ExpectedGitBlobSha1 = $packageResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $packageResult.ActualGitBlobSha1
    SizeBytes = $packageResult.SizeBytes
    Sha256 = $packageResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/package-source/objc2-app-kit-0.2.2/Cargo.toml"
})

$workspaceManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "workspace-source/Cargo.toml"
$workspaceResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "Cargo.toml" -Destination $workspaceManifestPath
$workspaceText = Get-Content -LiteralPath $workspaceManifestPath -Raw
$workspaceMembers = [regex]::IsMatch($workspaceText, '(?m)"framework-crates/\*"(?:\s*,|\s*$)')
$workspacePackageSection = Get-TomlSection -Text $workspaceText -Section "workspace.package"
if (-not $workspaceMembers -or -not [string]::IsNullOrWhiteSpace($workspacePackageSection)) {
    throw "Pinned objc2-app-kit 0.2.2 workspace must include framework-crates/* and must not supply inherited workspace package metadata."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "Cargo.toml"
    SourceUrl = $workspaceResult.RawUrl
    EvidenceType = "WORKSPACE_MEMBERSHIP"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "No workspace.package.license field"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "WORKSPACE_MEMBERSHIP_ONLY_NO_LICENSE_INHERITANCE"
    ExpectedGitBlobSha1 = $workspaceResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $workspaceResult.ActualGitBlobSha1
    SizeBytes = $workspaceResult.SizeBytes
    Sha256 = $workspaceResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/workspace-source/Cargo.toml"
})

$licenseDestination = Join-Path (Join-Path $sourceRoot $safeGroup) "license-scope/LICENSE.txt"
$licenseResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "LICENSE.txt" -Destination $licenseDestination
$licenseText = Get-Content -LiteralPath $licenseDestination -Raw
if ($licenseText -notmatch '(?m)^MIT License\s*$' -or
    $licenseText -notmatch '(?is)Permission is hereby granted, free of charge' -or
    $licenseText -notmatch '(?is)copyright notice and this permission notice shall be included') {
    throw "Pinned objc2-app-kit 0.2.2 LICENSE.txt does not contain the expected MIT grant and conditions."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "LICENSE.txt"
    SourceUrl = $licenseResult.RawUrl
    EvidenceType = "LICENSE_SCOPE_SOURCE"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "MIT License text"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "VERSIONED_ROOT_MIT_LICENSE_TEXT"
    ExpectedGitBlobSha1 = $licenseResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $licenseResult.ActualGitBlobSha1
    SizeBytes = $licenseResult.SizeBytes
    Sha256 = $licenseResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/license-scope/LICENSE.txt"
})

if ($records.Count -ne 3 -or
    @($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "WORKSPACE_MEMBERSHIP").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "LICENSE_SCOPE_SOURCE").Count -ne 1) {
    throw "Expected one package manifest, one workspace membership manifest and one license scope source."
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$recordsPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-summary.md"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{
        RelativePath = $relative
        SizeBytes = [int64]$file.Length
        Sha256 = Get-Sha256 -Path $file.FullName
    })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
$verifiedBlobCount = @($records | Where-Object { $_.ExpectedGitBlobSha1 -eq $_.ActualGitBlobSha1 }).Count
if ($verifiedBlobCount -ne 3) { throw "One or more objc2-app-kit 0.2.2 source files failed Git blob identity verification." }
$summary = @(
    "# P0.40 objc2-app-kit 0.2.2 Pinned Source Evidence",
    "",
    "- Package manifests: 1",
    "- Workspace membership manifests: 1",
    "- License scope sources: 1",
    "- Archive-derived immutable commit: $vcsCommit",
    "- Source path in repository: $vcsPath",
    "- Package license declaration: MIT (explicit in the package manifest)",
    "- Package repository declaration: $packageRepository (explicit in the package manifest)",
    "- Workspace package license inheritance: none",
    "- Verified Git blob SHA-1 identities: $verifiedBlobCount",
    "- SHA-256/size manifest entries: $($manifestRows.Count)",
    "",
    "The version-pinned LICENSE.txt contains the MIT grant and conditions. This source capture does not establish the full scope of generated/native materials or approve redistribution. The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8
Write-Host "[PASS] Captured objc2-app-kit 0.2.2 package manifest at the archive-derived immutable commit."
Write-Host "[PASS] Verified package MIT and repository metadata are direct, not workspace-inherited."
Write-Host "[PASS] Verified workspace membership and absence of inherited package license metadata."
Write-Host "[PASS] Captured version-pinned LICENSE.txt with MIT grant and conditions."
Write-Host "[PASS] Verified all three source files against Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
) { throw "Git tree lookup requires an immutable 40-character commit SHA." }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Git tree lookup requires a non-empty repository path." }
    $objectSpec = "{0}:{1}" -f $Commit, $Path
    $blobOutput = & git -C $GitDirectory rev-parse --verify $objectSpec 2>$null
    $gitExitCode = $LASTEXITCODE
    $blob = ($blobOutput | Out-String).Trim().ToLowerInvariant()
    if ($gitExitCode -ne 0 -or $blob -notmatch '^[0-9a-f]{40}

function Get-SourceFile {
    param([string]$Repository, [string]$Commit, [string]$Path, [string]$Destination)
    if ($Repository -cne $expectedRepository) { throw "Unexpected objc2 upstream repository: '$Repository'." }
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Source commit is not an immutable 40-character SHA: '$Commit'." }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Cannot fetch an empty upstream source path." }
    $encodedPath = (($Path -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    $rawUrl = "https://raw.githubusercontent.com/$Repository/$Commit/$encodedPath"
    $expectedBlob = Get-PinnedGitBlobSha1 -Repository $Repository -Commit $Commit -Path $Path
    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null
    Invoke-WebRequest -Uri $rawUrl -OutFile $Destination -UseBasicParsing
    $actualBlob = Get-GitBlobSha1 -Path $Destination
    if ($actualBlob -cne $expectedBlob) {
        throw "Pinned Git blob mismatch for $Repository/$Path at commit $Commit. Expected $expectedBlob, found $actualBlob."
    }
    return [pscustomobject]@{
        ExpectedGitBlobSha1 = $expectedBlob
        ActualGitBlobSha1 = $actualBlob
        SizeBytes = [int64](Get-Item -LiteralPath $Destination).Length
        Sha256 = Get-Sha256 -Path $Destination
        RawUrl = $rawUrl
    }
}

$archives = @(Import-Csv -LiteralPath $archiveCsv)
if ($archives.Count -ne 1) { throw "Expected exactly one unique objc2-app-kit 0.2.2 archive row; found $($archives.Count)." }
$archive = $archives[0]
if ($archive.Package -cne "objc2-app-kit" -or $archive.Version -cne $expectedVersion -or
    $archive.Projects -cne "slint-tokio" -or $archive.ProjectLockfileCount -ne "1" -or
    $archive.CargoLockChecksumSha256 -cne $expectedChecksum -or $archive.ArchiveSha256 -cne $expectedChecksum -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.ExpectedLicenseExpression -cne $expectedLicense -or $archive.NormalizedManifestLicense -cne $expectedLicense -or
    $archive.SourceRepository -cne $expectedRepository -or $archive.VcsCommit -cne $expectedCommit -or
    $archive.VcsPathInRepository -cne $expectedPath -or $archive.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED") {
    throw "objc2-app-kit archive row does not match the exact 0.2.2 Slint-only P0.17 scope."
}

$packageKey = "objc2-app-kit-$expectedVersion"
$vcsFile = Join-Path $ArchiveEvidenceDirectory ("package-evidence/" + $packageKey + "/vcs-provenance/cargo-vcs-info.json")
if (-not (Test-Path -LiteralPath $vcsFile -PathType Leaf)) { throw "Captured Cargo VCS provenance is missing for $packageKey." }
$vcs = Get-Content -LiteralPath $vcsFile -Raw | ConvertFrom-Json
$vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
$vcsPath = Assert-SafeSourcePath -Path ([string]$vcs.path_in_vcs)
if ($vcsCommit -cne $expectedCommit -or $vcsPath -cne $expectedPath -or
    $vcsCommit -cne [string]$archive.VcsCommit.ToLowerInvariant() -or $vcsPath -cne [string]$archive.VcsPathInRepository) {
    throw "objc2-app-kit 0.2.2 archive VCS provenance does not match the pinned release commit/path. Commit '$vcsCommit', path '$vcsPath'."
}

$sourceRoot = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-source-evidence"
$safeGroup = "objc2-app-kit-madsmtm-objc2-$vcsCommit"
$records = New-Object System.Collections.Generic.List[object]

$packageManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "package-source/objc2-app-kit-0.2.2/Cargo.toml"
$packageResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "framework-crates/objc2-app-kit/Cargo.toml" -Destination $packageManifestPath
$packageText = Get-Content -LiteralPath $packageManifestPath -Raw
$packageName = Get-TomlString -Text $packageText -Section "package" -Key "name"
$packageVersion = Get-TomlString -Text $packageText -Section "package" -Key "version"
$packageLicense = Get-TomlString -Text $packageText -Section "package" -Key "license"
$packageRepository = Get-TomlString -Text $packageText -Section "package" -Key "repository"
$repositoryInherited = [regex]::IsMatch($packageText, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
$licenseInherited = [regex]::IsMatch($packageText, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
if ($packageName -cne "objc2-app-kit" -or $packageVersion -cne $expectedVersion -or
    $packageLicense -cne $expectedLicense -or $packageRepository -cne "https://github.com/madsmtm/objc2" -or
    $repositoryInherited -or $licenseInherited) {
    throw "Pinned objc2-app-kit 0.2.2 manifest must declare exact identity, MIT and repository directly without workspace inheritance."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "framework-crates/objc2-app-kit/Cargo.toml"
    SourceUrl = $packageResult.RawUrl
    EvidenceType = "PACKAGE_MANIFEST"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = 'license = "MIT"'
    RepositoryDeclaration = $packageRepository
    LicenseEvidenceKind = "PACKAGE_EXPLICIT_MIT_AND_REPOSITORY"
    ExpectedGitBlobSha1 = $packageResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $packageResult.ActualGitBlobSha1
    SizeBytes = $packageResult.SizeBytes
    Sha256 = $packageResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/package-source/objc2-app-kit-0.2.2/Cargo.toml"
})

$workspaceManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "workspace-source/Cargo.toml"
$workspaceResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "Cargo.toml" -Destination $workspaceManifestPath
$workspaceText = Get-Content -LiteralPath $workspaceManifestPath -Raw
$workspaceMembers = [regex]::IsMatch($workspaceText, '(?m)"framework-crates/\*"(?:\s*,|\s*$)')
$workspacePackageSection = Get-TomlSection -Text $workspaceText -Section "workspace.package"
if (-not $workspaceMembers -or -not [string]::IsNullOrWhiteSpace($workspacePackageSection)) {
    throw "Pinned objc2-app-kit 0.2.2 workspace must include framework-crates/* and must not supply inherited workspace package metadata."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "Cargo.toml"
    SourceUrl = $workspaceResult.RawUrl
    EvidenceType = "WORKSPACE_MEMBERSHIP"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "No workspace.package.license field"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "WORKSPACE_MEMBERSHIP_ONLY_NO_LICENSE_INHERITANCE"
    ExpectedGitBlobSha1 = $workspaceResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $workspaceResult.ActualGitBlobSha1
    SizeBytes = $workspaceResult.SizeBytes
    Sha256 = $workspaceResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/workspace-source/Cargo.toml"
})

$licenseDestination = Join-Path (Join-Path $sourceRoot $safeGroup) "license-scope/LICENSE.txt"
$licenseResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "LICENSE.txt" -Destination $licenseDestination
$licenseText = Get-Content -LiteralPath $licenseDestination -Raw
if ($licenseText -notmatch '(?m)^MIT License\s*$' -or
    $licenseText -notmatch '(?is)Permission is hereby granted, free of charge' -or
    $licenseText -notmatch '(?is)copyright notice and this permission notice shall be included') {
    throw "Pinned objc2-app-kit 0.2.2 LICENSE.txt does not contain the expected MIT grant and conditions."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "LICENSE.txt"
    SourceUrl = $licenseResult.RawUrl
    EvidenceType = "LICENSE_SCOPE_SOURCE"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "MIT License text"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "VERSIONED_ROOT_MIT_LICENSE_TEXT"
    ExpectedGitBlobSha1 = $licenseResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $licenseResult.ActualGitBlobSha1
    SizeBytes = $licenseResult.SizeBytes
    Sha256 = $licenseResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/license-scope/LICENSE.txt"
})

if ($records.Count -ne 3 -or
    @($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "WORKSPACE_MEMBERSHIP").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "LICENSE_SCOPE_SOURCE").Count -ne 1) {
    throw "Expected one package manifest, one workspace membership manifest and one license scope source."
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$recordsPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-summary.md"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{
        RelativePath = $relative
        SizeBytes = [int64]$file.Length
        Sha256 = Get-Sha256 -Path $file.FullName
    })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
$verifiedBlobCount = @($records | Where-Object { $_.ExpectedGitBlobSha1 -eq $_.ActualGitBlobSha1 }).Count
if ($verifiedBlobCount -ne 3) { throw "One or more objc2-app-kit 0.2.2 source files failed Git blob identity verification." }
$summary = @(
    "# P0.40 objc2-app-kit 0.2.2 Pinned Source Evidence",
    "",
    "- Package manifests: 1",
    "- Workspace membership manifests: 1",
    "- License scope sources: 1",
    "- Archive-derived immutable commit: $vcsCommit",
    "- Source path in repository: $vcsPath",
    "- Package license declaration: MIT (explicit in the package manifest)",
    "- Package repository declaration: $packageRepository (explicit in the package manifest)",
    "- Workspace package license inheritance: none",
    "- Verified Git blob SHA-1 identities: $verifiedBlobCount",
    "- SHA-256/size manifest entries: $($manifestRows.Count)",
    "",
    "The version-pinned LICENSE.txt contains the MIT grant and conditions. This source capture does not establish the full scope of generated/native materials or approve redistribution. The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8
Write-Host "[PASS] Captured objc2-app-kit 0.2.2 package manifest at the archive-derived immutable commit."
Write-Host "[PASS] Verified package MIT and repository metadata are direct, not workspace-inherited."
Write-Host "[PASS] Verified workspace membership and absence of inherited package license metadata."
Write-Host "[PASS] Captured version-pinned LICENSE.txt with MIT grant and conditions."
Write-Host "[PASS] Verified all three source files against Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
) { throw "Git object lookup requires an immutable commit SHA." }
    if ([string]::IsNullOrWhiteSpace($script:GitObjectCommit)) {
        New-Item -ItemType Directory -Path $script:GitObjectDirectory -Force | Out-Null
        & git -C $script:GitObjectDirectory init --quiet
        if ($LASTEXITCODE -ne 0) { throw "Could not initialize temporary Git object store." }
        & git -C $script:GitObjectDirectory fetch --quiet --no-tags --depth=1 "https://github.com/$Repository.git" $Commit
        if ($LASTEXITCODE -ne 0) { throw "Could not fetch pinned Git commit $Commit from $Repository using Git transport." }
        $script:GitObjectCommit = $Commit
    }
    elseif ($script:GitObjectCommit -cne $Commit) {
        throw "One exporter invocation cannot mix upstream Git commits."
    }
    $objectSpec = "{0}:{1}" -f $Commit, $Path
    $blob = (& git -C $script:GitObjectDirectory rev-parse --verify $objectSpec 2>$null | Out-String).Trim().ToLowerInvariant()
    if ($LASTEXITCODE -ne 0 -or $blob -notmatch '^[0-9a-f]{40}
    param([string]$Repository, [string]$Commit, [string]$Path, [string]$Destination)
    if ($Repository -cne $expectedRepository) { throw "Unexpected objc2 upstream repository: '$Repository'." }
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Source commit is not an immutable 40-character SHA: '$Commit'." }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Cannot fetch an empty upstream source path." }
    $encodedPath = (($Path -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    $rawUrl = "https://raw.githubusercontent.com/$Repository/$Commit/$encodedPath"
    $expectedBlob = Get-PinnedGitBlobSha1 -Repository $Repository -Commit $Commit -Path $Path
    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null
    Invoke-WebRequest -Uri $rawUrl -OutFile $Destination -UseBasicParsing
    $actualBlob = Get-GitBlobSha1 -Path $Destination
    if ($actualBlob -cne $expectedBlob) {
        throw "Pinned Git blob mismatch for $Repository/$Path at commit $Commit. Expected $expectedBlob, found $actualBlob."
    }
    return [pscustomobject]@{
        ExpectedGitBlobSha1 = $expectedBlob
        ActualGitBlobSha1 = $actualBlob
        SizeBytes = [int64](Get-Item -LiteralPath $Destination).Length
        Sha256 = Get-Sha256 -Path $Destination
        RawUrl = $rawUrl
    }
}

$archives = @(Import-Csv -LiteralPath $archiveCsv)
if ($archives.Count -ne 1) { throw "Expected exactly one unique objc2-app-kit 0.2.2 archive row; found $($archives.Count)." }
$archive = $archives[0]
if ($archive.Package -cne "objc2-app-kit" -or $archive.Version -cne $expectedVersion -or
    $archive.Projects -cne "slint-tokio" -or $archive.ProjectLockfileCount -ne "1" -or
    $archive.CargoLockChecksumSha256 -cne $expectedChecksum -or $archive.ArchiveSha256 -cne $expectedChecksum -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.ExpectedLicenseExpression -cne $expectedLicense -or $archive.NormalizedManifestLicense -cne $expectedLicense -or
    $archive.SourceRepository -cne $expectedRepository -or $archive.VcsCommit -cne $expectedCommit -or
    $archive.VcsPathInRepository -cne $expectedPath -or $archive.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED") {
    throw "objc2-app-kit archive row does not match the exact 0.2.2 Slint-only P0.17 scope."
}

$packageKey = "objc2-app-kit-$expectedVersion"
$vcsFile = Join-Path $ArchiveEvidenceDirectory ("package-evidence/" + $packageKey + "/vcs-provenance/cargo-vcs-info.json")
if (-not (Test-Path -LiteralPath $vcsFile -PathType Leaf)) { throw "Captured Cargo VCS provenance is missing for $packageKey." }
$vcs = Get-Content -LiteralPath $vcsFile -Raw | ConvertFrom-Json
$vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
$vcsPath = Assert-SafeSourcePath -Path ([string]$vcs.path_in_vcs)
if ($vcsCommit -cne $expectedCommit -or $vcsPath -cne $expectedPath -or
    $vcsCommit -cne [string]$archive.VcsCommit.ToLowerInvariant() -or $vcsPath -cne [string]$archive.VcsPathInRepository) {
    throw "objc2-app-kit 0.2.2 archive VCS provenance does not match the pinned release commit/path. Commit '$vcsCommit', path '$vcsPath'."
}

$sourceRoot = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-source-evidence"
$safeGroup = "objc2-app-kit-madsmtm-objc2-$vcsCommit"
$records = New-Object System.Collections.Generic.List[object]

$packageManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "package-source/objc2-app-kit-0.2.2/Cargo.toml"
$packageResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "framework-crates/objc2-app-kit/Cargo.toml" -Destination $packageManifestPath
$packageText = Get-Content -LiteralPath $packageManifestPath -Raw
$packageName = Get-TomlString -Text $packageText -Section "package" -Key "name"
$packageVersion = Get-TomlString -Text $packageText -Section "package" -Key "version"
$packageLicense = Get-TomlString -Text $packageText -Section "package" -Key "license"
$packageRepository = Get-TomlString -Text $packageText -Section "package" -Key "repository"
$repositoryInherited = [regex]::IsMatch($packageText, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
$licenseInherited = [regex]::IsMatch($packageText, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
if ($packageName -cne "objc2-app-kit" -or $packageVersion -cne $expectedVersion -or
    $packageLicense -cne $expectedLicense -or $packageRepository -cne "https://github.com/madsmtm/objc2" -or
    $repositoryInherited -or $licenseInherited) {
    throw "Pinned objc2-app-kit 0.2.2 manifest must declare exact identity, MIT and repository directly without workspace inheritance."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "framework-crates/objc2-app-kit/Cargo.toml"
    SourceUrl = $packageResult.RawUrl
    EvidenceType = "PACKAGE_MANIFEST"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = 'license = "MIT"'
    RepositoryDeclaration = $packageRepository
    LicenseEvidenceKind = "PACKAGE_EXPLICIT_MIT_AND_REPOSITORY"
    ExpectedGitBlobSha1 = $packageResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $packageResult.ActualGitBlobSha1
    SizeBytes = $packageResult.SizeBytes
    Sha256 = $packageResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/package-source/objc2-app-kit-0.2.2/Cargo.toml"
})

$workspaceManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "workspace-source/Cargo.toml"
$workspaceResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "Cargo.toml" -Destination $workspaceManifestPath
$workspaceText = Get-Content -LiteralPath $workspaceManifestPath -Raw
$workspaceMembers = [regex]::IsMatch($workspaceText, '(?m)"framework-crates/\*"(?:\s*,|\s*$)')
$workspacePackageSection = Get-TomlSection -Text $workspaceText -Section "workspace.package"
if (-not $workspaceMembers -or -not [string]::IsNullOrWhiteSpace($workspacePackageSection)) {
    throw "Pinned objc2-app-kit 0.2.2 workspace must include framework-crates/* and must not supply inherited workspace package metadata."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "Cargo.toml"
    SourceUrl = $workspaceResult.RawUrl
    EvidenceType = "WORKSPACE_MEMBERSHIP"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "No workspace.package.license field"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "WORKSPACE_MEMBERSHIP_ONLY_NO_LICENSE_INHERITANCE"
    ExpectedGitBlobSha1 = $workspaceResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $workspaceResult.ActualGitBlobSha1
    SizeBytes = $workspaceResult.SizeBytes
    Sha256 = $workspaceResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/workspace-source/Cargo.toml"
})

$licenseDestination = Join-Path (Join-Path $sourceRoot $safeGroup) "license-scope/LICENSE.txt"
$licenseResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "LICENSE.txt" -Destination $licenseDestination
$licenseText = Get-Content -LiteralPath $licenseDestination -Raw
if ($licenseText -notmatch '(?m)^MIT License\s*$' -or
    $licenseText -notmatch '(?is)Permission is hereby granted, free of charge' -or
    $licenseText -notmatch '(?is)copyright notice and this permission notice shall be included') {
    throw "Pinned objc2-app-kit 0.2.2 LICENSE.txt does not contain the expected MIT grant and conditions."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "LICENSE.txt"
    SourceUrl = $licenseResult.RawUrl
    EvidenceType = "LICENSE_SCOPE_SOURCE"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "MIT License text"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "VERSIONED_ROOT_MIT_LICENSE_TEXT"
    ExpectedGitBlobSha1 = $licenseResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $licenseResult.ActualGitBlobSha1
    SizeBytes = $licenseResult.SizeBytes
    Sha256 = $licenseResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/license-scope/LICENSE.txt"
})

if ($records.Count -ne 3 -or
    @($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "WORKSPACE_MEMBERSHIP").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "LICENSE_SCOPE_SOURCE").Count -ne 1) {
    throw "Expected one package manifest, one workspace membership manifest and one license scope source."
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$recordsPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-summary.md"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{
        RelativePath = $relative
        SizeBytes = [int64]$file.Length
        Sha256 = Get-Sha256 -Path $file.FullName
    })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
$verifiedBlobCount = @($records | Where-Object { $_.ExpectedGitBlobSha1 -eq $_.ActualGitBlobSha1 }).Count
if ($verifiedBlobCount -ne 3) { throw "One or more objc2-app-kit 0.2.2 source files failed Git blob identity verification." }
$summary = @(
    "# P0.40 objc2-app-kit 0.2.2 Pinned Source Evidence",
    "",
    "- Package manifests: 1",
    "- Workspace membership manifests: 1",
    "- License scope sources: 1",
    "- Archive-derived immutable commit: $vcsCommit",
    "- Source path in repository: $vcsPath",
    "- Package license declaration: MIT (explicit in the package manifest)",
    "- Package repository declaration: $packageRepository (explicit in the package manifest)",
    "- Workspace package license inheritance: none",
    "- Verified Git blob SHA-1 identities: $verifiedBlobCount",
    "- SHA-256/size manifest entries: $($manifestRows.Count)",
    "",
    "The version-pinned LICENSE.txt contains the MIT grant and conditions. This source capture does not establish the full scope of generated/native materials or approve redistribution. The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8
Write-Host "[PASS] Captured objc2-app-kit 0.2.2 package manifest at the archive-derived immutable commit."
Write-Host "[PASS] Verified package MIT and repository metadata are direct, not workspace-inherited."
Write-Host "[PASS] Verified workspace membership and absence of inherited package license metadata."
Write-Host "[PASS] Captured version-pinned LICENSE.txt with MIT grant and conditions."
Write-Host "[PASS] Verified all three source files against Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
) {
        throw "Pinned Git tree has no regular blob for $Repository/$Path at $Commit."
    }
    return $blob
}

function Get-SourceFile {
    param([string]$Repository, [string]$Commit, [string]$Path, [string]$Destination)
    if ($Repository -cne $expectedRepository) { throw "Unexpected objc2 upstream repository: '$Repository'." }
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Source commit is not an immutable 40-character SHA: '$Commit'." }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Cannot fetch an empty upstream source path." }
    $encodedPath = (($Path -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    $rawUrl = "https://raw.githubusercontent.com/$Repository/$Commit/$encodedPath"
    $expectedBlob = Get-PinnedGitBlobSha1 -Repository $Repository -Commit $Commit -Path $Path
    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null
    Invoke-WebRequest -Uri $rawUrl -OutFile $Destination -UseBasicParsing
    $actualBlob = Get-GitBlobSha1 -Path $Destination
    if ($actualBlob -cne $expectedBlob) {
        throw "Pinned Git blob mismatch for $Repository/$Path at commit $Commit. Expected $expectedBlob, found $actualBlob."
    }
    return [pscustomobject]@{
        ExpectedGitBlobSha1 = $expectedBlob
        ActualGitBlobSha1 = $actualBlob
        SizeBytes = [int64](Get-Item -LiteralPath $Destination).Length
        Sha256 = Get-Sha256 -Path $Destination
        RawUrl = $rawUrl
    }
}

$archives = @(Import-Csv -LiteralPath $archiveCsv)
if ($archives.Count -ne 1) { throw "Expected exactly one unique objc2-app-kit 0.2.2 archive row; found $($archives.Count)." }
$archive = $archives[0]
if ($archive.Package -cne "objc2-app-kit" -or $archive.Version -cne $expectedVersion -or
    $archive.Projects -cne "slint-tokio" -or $archive.ProjectLockfileCount -ne "1" -or
    $archive.CargoLockChecksumSha256 -cne $expectedChecksum -or $archive.ArchiveSha256 -cne $expectedChecksum -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.ExpectedLicenseExpression -cne $expectedLicense -or $archive.NormalizedManifestLicense -cne $expectedLicense -or
    $archive.SourceRepository -cne $expectedRepository -or $archive.VcsCommit -cne $expectedCommit -or
    $archive.VcsPathInRepository -cne $expectedPath -or $archive.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED") {
    throw "objc2-app-kit archive row does not match the exact 0.2.2 Slint-only P0.17 scope."
}

$packageKey = "objc2-app-kit-$expectedVersion"
$vcsFile = Join-Path $ArchiveEvidenceDirectory ("package-evidence/" + $packageKey + "/vcs-provenance/cargo-vcs-info.json")
if (-not (Test-Path -LiteralPath $vcsFile -PathType Leaf)) { throw "Captured Cargo VCS provenance is missing for $packageKey." }
$vcs = Get-Content -LiteralPath $vcsFile -Raw | ConvertFrom-Json
$vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
$vcsPath = Assert-SafeSourcePath -Path ([string]$vcs.path_in_vcs)
if ($vcsCommit -cne $expectedCommit -or $vcsPath -cne $expectedPath -or
    $vcsCommit -cne [string]$archive.VcsCommit.ToLowerInvariant() -or $vcsPath -cne [string]$archive.VcsPathInRepository) {
    throw "objc2-app-kit 0.2.2 archive VCS provenance does not match the pinned release commit/path. Commit '$vcsCommit', path '$vcsPath'."
}

$sourceRoot = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-source-evidence"
$safeGroup = "objc2-app-kit-madsmtm-objc2-$vcsCommit"
$records = New-Object System.Collections.Generic.List[object]

$packageManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "package-source/objc2-app-kit-0.2.2/Cargo.toml"
$packageResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "framework-crates/objc2-app-kit/Cargo.toml" -Destination $packageManifestPath
$packageText = Get-Content -LiteralPath $packageManifestPath -Raw
$packageName = Get-TomlString -Text $packageText -Section "package" -Key "name"
$packageVersion = Get-TomlString -Text $packageText -Section "package" -Key "version"
$packageLicense = Get-TomlString -Text $packageText -Section "package" -Key "license"
$packageRepository = Get-TomlString -Text $packageText -Section "package" -Key "repository"
$repositoryInherited = [regex]::IsMatch($packageText, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
$licenseInherited = [regex]::IsMatch($packageText, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
if ($packageName -cne "objc2-app-kit" -or $packageVersion -cne $expectedVersion -or
    $packageLicense -cne $expectedLicense -or $packageRepository -cne "https://github.com/madsmtm/objc2" -or
    $repositoryInherited -or $licenseInherited) {
    throw "Pinned objc2-app-kit 0.2.2 manifest must declare exact identity, MIT and repository directly without workspace inheritance."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "framework-crates/objc2-app-kit/Cargo.toml"
    SourceUrl = $packageResult.RawUrl
    EvidenceType = "PACKAGE_MANIFEST"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = 'license = "MIT"'
    RepositoryDeclaration = $packageRepository
    LicenseEvidenceKind = "PACKAGE_EXPLICIT_MIT_AND_REPOSITORY"
    ExpectedGitBlobSha1 = $packageResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $packageResult.ActualGitBlobSha1
    SizeBytes = $packageResult.SizeBytes
    Sha256 = $packageResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/package-source/objc2-app-kit-0.2.2/Cargo.toml"
})

$workspaceManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "workspace-source/Cargo.toml"
$workspaceResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "Cargo.toml" -Destination $workspaceManifestPath
$workspaceText = Get-Content -LiteralPath $workspaceManifestPath -Raw
$workspaceMembers = [regex]::IsMatch($workspaceText, '(?m)"framework-crates/\*"(?:\s*,|\s*$)')
$workspacePackageSection = Get-TomlSection -Text $workspaceText -Section "workspace.package"
if (-not $workspaceMembers -or -not [string]::IsNullOrWhiteSpace($workspacePackageSection)) {
    throw "Pinned objc2-app-kit 0.2.2 workspace must include framework-crates/* and must not supply inherited workspace package metadata."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "Cargo.toml"
    SourceUrl = $workspaceResult.RawUrl
    EvidenceType = "WORKSPACE_MEMBERSHIP"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "No workspace.package.license field"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "WORKSPACE_MEMBERSHIP_ONLY_NO_LICENSE_INHERITANCE"
    ExpectedGitBlobSha1 = $workspaceResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $workspaceResult.ActualGitBlobSha1
    SizeBytes = $workspaceResult.SizeBytes
    Sha256 = $workspaceResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/workspace-source/Cargo.toml"
})

$licenseDestination = Join-Path (Join-Path $sourceRoot $safeGroup) "license-scope/LICENSE.txt"
$licenseResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "LICENSE.txt" -Destination $licenseDestination
$licenseText = Get-Content -LiteralPath $licenseDestination -Raw
if ($licenseText -notmatch '(?m)^MIT License\s*$' -or
    $licenseText -notmatch '(?is)Permission is hereby granted, free of charge' -or
    $licenseText -notmatch '(?is)copyright notice and this permission notice shall be included') {
    throw "Pinned objc2-app-kit 0.2.2 LICENSE.txt does not contain the expected MIT grant and conditions."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "LICENSE.txt"
    SourceUrl = $licenseResult.RawUrl
    EvidenceType = "LICENSE_SCOPE_SOURCE"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "MIT License text"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "VERSIONED_ROOT_MIT_LICENSE_TEXT"
    ExpectedGitBlobSha1 = $licenseResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $licenseResult.ActualGitBlobSha1
    SizeBytes = $licenseResult.SizeBytes
    Sha256 = $licenseResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/license-scope/LICENSE.txt"
})

if ($records.Count -ne 3 -or
    @($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "WORKSPACE_MEMBERSHIP").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "LICENSE_SCOPE_SOURCE").Count -ne 1) {
    throw "Expected one package manifest, one workspace membership manifest and one license scope source."
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$recordsPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-summary.md"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{
        RelativePath = $relative
        SizeBytes = [int64]$file.Length
        Sha256 = Get-Sha256 -Path $file.FullName
    })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
$verifiedBlobCount = @($records | Where-Object { $_.ExpectedGitBlobSha1 -eq $_.ActualGitBlobSha1 }).Count
if ($verifiedBlobCount -ne 3) { throw "One or more objc2-app-kit 0.2.2 source files failed Git blob identity verification." }
$summary = @(
    "# P0.40 objc2-app-kit 0.2.2 Pinned Source Evidence",
    "",
    "- Package manifests: 1",
    "- Workspace membership manifests: 1",
    "- License scope sources: 1",
    "- Archive-derived immutable commit: $vcsCommit",
    "- Source path in repository: $vcsPath",
    "- Package license declaration: MIT (explicit in the package manifest)",
    "- Package repository declaration: $packageRepository (explicit in the package manifest)",
    "- Workspace package license inheritance: none",
    "- Verified Git blob SHA-1 identities: $verifiedBlobCount",
    "- SHA-256/size manifest entries: $($manifestRows.Count)",
    "",
    "The version-pinned LICENSE.txt contains the MIT grant and conditions. This source capture does not establish the full scope of generated/native materials or approve redistribution. The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8
Write-Host "[PASS] Captured objc2-app-kit 0.2.2 package manifest at the archive-derived immutable commit."
Write-Host "[PASS] Verified package MIT and repository metadata are direct, not workspace-inherited."
Write-Host "[PASS] Verified workspace membership and absence of inherited package license metadata."
Write-Host "[PASS] Captured version-pinned LICENSE.txt with MIT grant and conditions."
Write-Host "[PASS] Verified all three source files against Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
) {
        throw "Pinned upstream Git tree has no regular blob for $Path at commit $Commit."
    }
    return $blob
}

function Get-SourceFile {
    param([string]$Repository, [string]$Commit, [string]$Path, [string]$Destination)
    if ($Repository -cne $expectedRepository) { throw "Unexpected objc2 upstream repository: '$Repository'." }
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Source commit is not an immutable 40-character SHA: '$Commit'." }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Cannot fetch an empty upstream source path." }
    $encodedPath = (($Path -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    $rawUrl = "https://raw.githubusercontent.com/$Repository/$Commit/$encodedPath"
    $expectedBlob = Get-PinnedGitBlobSha1 -Repository $Repository -Commit $Commit -Path $Path
    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null
    Invoke-WebRequest -Uri $rawUrl -OutFile $Destination -UseBasicParsing
    $actualBlob = Get-GitBlobSha1 -Path $Destination
    if ($actualBlob -cne $expectedBlob) {
        throw "Pinned Git blob mismatch for $Repository/$Path at commit $Commit. Expected $expectedBlob, found $actualBlob."
    }
    return [pscustomobject]@{
        ExpectedGitBlobSha1 = $expectedBlob
        ActualGitBlobSha1 = $actualBlob
        SizeBytes = [int64](Get-Item -LiteralPath $Destination).Length
        Sha256 = Get-Sha256 -Path $Destination
        RawUrl = $rawUrl
    }
}

$archives = @(Import-Csv -LiteralPath $archiveCsv)
if ($archives.Count -ne 1) { throw "Expected exactly one unique objc2-app-kit 0.2.2 archive row; found $($archives.Count)." }
$archive = $archives[0]
if ($archive.Package -cne "objc2-app-kit" -or $archive.Version -cne $expectedVersion -or
    $archive.Projects -cne "slint-tokio" -or $archive.ProjectLockfileCount -ne "1" -or
    $archive.CargoLockChecksumSha256 -cne $expectedChecksum -or $archive.ArchiveSha256 -cne $expectedChecksum -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.ExpectedLicenseExpression -cne $expectedLicense -or $archive.NormalizedManifestLicense -cne $expectedLicense -or
    $archive.SourceRepository -cne $expectedRepository -or $archive.VcsCommit -cne $expectedCommit -or
    $archive.VcsPathInRepository -cne $expectedPath -or $archive.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED") {
    throw "objc2-app-kit archive row does not match the exact 0.2.2 Slint-only P0.17 scope."
}

$packageKey = "objc2-app-kit-$expectedVersion"
$vcsFile = Join-Path $ArchiveEvidenceDirectory ("package-evidence/" + $packageKey + "/vcs-provenance/cargo-vcs-info.json")
if (-not (Test-Path -LiteralPath $vcsFile -PathType Leaf)) { throw "Captured Cargo VCS provenance is missing for $packageKey." }
$vcs = Get-Content -LiteralPath $vcsFile -Raw | ConvertFrom-Json
$vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
$vcsPath = Assert-SafeSourcePath -Path ([string]$vcs.path_in_vcs)
if ($vcsCommit -cne $expectedCommit -or $vcsPath -cne $expectedPath -or
    $vcsCommit -cne [string]$archive.VcsCommit.ToLowerInvariant() -or $vcsPath -cne [string]$archive.VcsPathInRepository) {
    throw "objc2-app-kit 0.2.2 archive VCS provenance does not match the pinned release commit/path. Commit '$vcsCommit', path '$vcsPath'."
}

$sourceRoot = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-source-evidence"
$safeGroup = "objc2-app-kit-madsmtm-objc2-$vcsCommit"
$records = New-Object System.Collections.Generic.List[object]

$packageManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "package-source/objc2-app-kit-0.2.2/Cargo.toml"
$packageResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "framework-crates/objc2-app-kit/Cargo.toml" -Destination $packageManifestPath
$packageText = Get-Content -LiteralPath $packageManifestPath -Raw
$packageName = Get-TomlString -Text $packageText -Section "package" -Key "name"
$packageVersion = Get-TomlString -Text $packageText -Section "package" -Key "version"
$packageLicense = Get-TomlString -Text $packageText -Section "package" -Key "license"
$packageRepository = Get-TomlString -Text $packageText -Section "package" -Key "repository"
$repositoryInherited = [regex]::IsMatch($packageText, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
$licenseInherited = [regex]::IsMatch($packageText, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
if ($packageName -cne "objc2-app-kit" -or $packageVersion -cne $expectedVersion -or
    $packageLicense -cne $expectedLicense -or $packageRepository -cne "https://github.com/madsmtm/objc2" -or
    $repositoryInherited -or $licenseInherited) {
    throw "Pinned objc2-app-kit 0.2.2 manifest must declare exact identity, MIT and repository directly without workspace inheritance."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "framework-crates/objc2-app-kit/Cargo.toml"
    SourceUrl = $packageResult.RawUrl
    EvidenceType = "PACKAGE_MANIFEST"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = 'license = "MIT"'
    RepositoryDeclaration = $packageRepository
    LicenseEvidenceKind = "PACKAGE_EXPLICIT_MIT_AND_REPOSITORY"
    ExpectedGitBlobSha1 = $packageResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $packageResult.ActualGitBlobSha1
    SizeBytes = $packageResult.SizeBytes
    Sha256 = $packageResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/package-source/objc2-app-kit-0.2.2/Cargo.toml"
})

$workspaceManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "workspace-source/Cargo.toml"
$workspaceResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "Cargo.toml" -Destination $workspaceManifestPath
$workspaceText = Get-Content -LiteralPath $workspaceManifestPath -Raw
$workspaceMembers = [regex]::IsMatch($workspaceText, '(?m)"framework-crates/\*"(?:\s*,|\s*$)')
$workspacePackageSection = Get-TomlSection -Text $workspaceText -Section "workspace.package"
if (-not $workspaceMembers -or -not [string]::IsNullOrWhiteSpace($workspacePackageSection)) {
    throw "Pinned objc2-app-kit 0.2.2 workspace must include framework-crates/* and must not supply inherited workspace package metadata."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "Cargo.toml"
    SourceUrl = $workspaceResult.RawUrl
    EvidenceType = "WORKSPACE_MEMBERSHIP"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "No workspace.package.license field"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "WORKSPACE_MEMBERSHIP_ONLY_NO_LICENSE_INHERITANCE"
    ExpectedGitBlobSha1 = $workspaceResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $workspaceResult.ActualGitBlobSha1
    SizeBytes = $workspaceResult.SizeBytes
    Sha256 = $workspaceResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/workspace-source/Cargo.toml"
})

$licenseDestination = Join-Path (Join-Path $sourceRoot $safeGroup) "license-scope/LICENSE.txt"
$licenseResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "LICENSE.txt" -Destination $licenseDestination
$licenseText = Get-Content -LiteralPath $licenseDestination -Raw
if ($licenseText -notmatch '(?m)^MIT License\s*$' -or
    $licenseText -notmatch '(?is)Permission is hereby granted, free of charge' -or
    $licenseText -notmatch '(?is)copyright notice and this permission notice shall be included') {
    throw "Pinned objc2-app-kit 0.2.2 LICENSE.txt does not contain the expected MIT grant and conditions."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "LICENSE.txt"
    SourceUrl = $licenseResult.RawUrl
    EvidenceType = "LICENSE_SCOPE_SOURCE"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "MIT License text"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "VERSIONED_ROOT_MIT_LICENSE_TEXT"
    ExpectedGitBlobSha1 = $licenseResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $licenseResult.ActualGitBlobSha1
    SizeBytes = $licenseResult.SizeBytes
    Sha256 = $licenseResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/license-scope/LICENSE.txt"
})

if ($records.Count -ne 3 -or
    @($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "WORKSPACE_MEMBERSHIP").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "LICENSE_SCOPE_SOURCE").Count -ne 1) {
    throw "Expected one package manifest, one workspace membership manifest and one license scope source."
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$recordsPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-summary.md"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{
        RelativePath = $relative
        SizeBytes = [int64]$file.Length
        Sha256 = Get-Sha256 -Path $file.FullName
    })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
$verifiedBlobCount = @($records | Where-Object { $_.ExpectedGitBlobSha1 -eq $_.ActualGitBlobSha1 }).Count
if ($verifiedBlobCount -ne 3) { throw "One or more objc2-app-kit 0.2.2 source files failed Git blob identity verification." }
$summary = @(
    "# P0.40 objc2-app-kit 0.2.2 Pinned Source Evidence",
    "",
    "- Package manifests: 1",
    "- Workspace membership manifests: 1",
    "- License scope sources: 1",
    "- Archive-derived immutable commit: $vcsCommit",
    "- Source path in repository: $vcsPath",
    "- Package license declaration: MIT (explicit in the package manifest)",
    "- Package repository declaration: $packageRepository (explicit in the package manifest)",
    "- Workspace package license inheritance: none",
    "- Verified Git blob SHA-1 identities: $verifiedBlobCount",
    "- SHA-256/size manifest entries: $($manifestRows.Count)",
    "",
    "The version-pinned LICENSE.txt contains the MIT grant and conditions. This source capture does not establish the full scope of generated/native materials or approve redistribution. The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8
Write-Host "[PASS] Captured objc2-app-kit 0.2.2 package manifest at the archive-derived immutable commit."
Write-Host "[PASS] Verified package MIT and repository metadata are direct, not workspace-inherited."
Write-Host "[PASS] Verified workspace membership and absence of inherited package license metadata."
Write-Host "[PASS] Captured version-pinned LICENSE.txt with MIT grant and conditions."
Write-Host "[PASS] Verified all three source files against Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
) { throw "Git object lookup requires an immutable commit SHA." }
    if ([string]::IsNullOrWhiteSpace($script:GitObjectCommit)) {
        New-Item -ItemType Directory -Path $script:GitObjectDirectory -Force | Out-Null
        & git -C $script:GitObjectDirectory init --quiet
        if ($LASTEXITCODE -ne 0) { throw "Could not initialize temporary Git object store." }
        & git -C $script:GitObjectDirectory fetch --quiet --no-tags --depth=1 "https://github.com/$Repository.git" $Commit
        if ($LASTEXITCODE -ne 0) { throw "Could not fetch pinned Git commit $Commit from $Repository using Git transport." }
        $script:GitObjectCommit = $Commit
    }
    elseif ($script:GitObjectCommit -cne $Commit) {
        throw "One exporter invocation cannot mix upstream Git commits."
    }
    $objectSpec = "{0}:{1}" -f $Commit, $Path
    $blob = (& git -C $script:GitObjectDirectory rev-parse --verify $objectSpec 2>$null | Out-String).Trim().ToLowerInvariant()
    if ($LASTEXITCODE -ne 0 -or $blob -notmatch '^[0-9a-f]{40}
    param([string]$Repository, [string]$Commit, [string]$Path, [string]$Destination)
    if ($Repository -cne $expectedRepository) { throw "Unexpected objc2 upstream repository: '$Repository'." }
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Source commit is not an immutable 40-character SHA: '$Commit'." }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Cannot fetch an empty upstream source path." }
    $encodedPath = (($Path -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    $rawUrl = "https://raw.githubusercontent.com/$Repository/$Commit/$encodedPath"
    $expectedBlob = Get-PinnedGitBlobSha1 -Repository $Repository -Commit $Commit -Path $Path
    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null
    Invoke-WebRequest -Uri $rawUrl -OutFile $Destination -UseBasicParsing
    $actualBlob = Get-GitBlobSha1 -Path $Destination
    if ($actualBlob -cne $expectedBlob) {
        throw "Pinned Git blob mismatch for $Repository/$Path at commit $Commit. Expected $expectedBlob, found $actualBlob."
    }
    return [pscustomobject]@{
        ExpectedGitBlobSha1 = $expectedBlob
        ActualGitBlobSha1 = $actualBlob
        SizeBytes = [int64](Get-Item -LiteralPath $Destination).Length
        Sha256 = Get-Sha256 -Path $Destination
        RawUrl = $rawUrl
    }
}

$archives = @(Import-Csv -LiteralPath $archiveCsv)
if ($archives.Count -ne 1) { throw "Expected exactly one unique objc2-app-kit 0.2.2 archive row; found $($archives.Count)." }
$archive = $archives[0]
if ($archive.Package -cne "objc2-app-kit" -or $archive.Version -cne $expectedVersion -or
    $archive.Projects -cne "slint-tokio" -or $archive.ProjectLockfileCount -ne "1" -or
    $archive.CargoLockChecksumSha256 -cne $expectedChecksum -or $archive.ArchiveSha256 -cne $expectedChecksum -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.ExpectedLicenseExpression -cne $expectedLicense -or $archive.NormalizedManifestLicense -cne $expectedLicense -or
    $archive.SourceRepository -cne $expectedRepository -or $archive.VcsCommit -cne $expectedCommit -or
    $archive.VcsPathInRepository -cne $expectedPath -or $archive.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED") {
    throw "objc2-app-kit archive row does not match the exact 0.2.2 Slint-only P0.17 scope."
}

$packageKey = "objc2-app-kit-$expectedVersion"
$vcsFile = Join-Path $ArchiveEvidenceDirectory ("package-evidence/" + $packageKey + "/vcs-provenance/cargo-vcs-info.json")
if (-not (Test-Path -LiteralPath $vcsFile -PathType Leaf)) { throw "Captured Cargo VCS provenance is missing for $packageKey." }
$vcs = Get-Content -LiteralPath $vcsFile -Raw | ConvertFrom-Json
$vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
$vcsPath = Assert-SafeSourcePath -Path ([string]$vcs.path_in_vcs)
if ($vcsCommit -cne $expectedCommit -or $vcsPath -cne $expectedPath -or
    $vcsCommit -cne [string]$archive.VcsCommit.ToLowerInvariant() -or $vcsPath -cne [string]$archive.VcsPathInRepository) {
    throw "objc2-app-kit 0.2.2 archive VCS provenance does not match the pinned release commit/path. Commit '$vcsCommit', path '$vcsPath'."
}

$sourceRoot = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-source-evidence"
$safeGroup = "objc2-app-kit-madsmtm-objc2-$vcsCommit"
$records = New-Object System.Collections.Generic.List[object]

$packageManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "package-source/objc2-app-kit-0.2.2/Cargo.toml"
$packageResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "framework-crates/objc2-app-kit/Cargo.toml" -Destination $packageManifestPath
$packageText = Get-Content -LiteralPath $packageManifestPath -Raw
$packageName = Get-TomlString -Text $packageText -Section "package" -Key "name"
$packageVersion = Get-TomlString -Text $packageText -Section "package" -Key "version"
$packageLicense = Get-TomlString -Text $packageText -Section "package" -Key "license"
$packageRepository = Get-TomlString -Text $packageText -Section "package" -Key "repository"
$repositoryInherited = [regex]::IsMatch($packageText, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
$licenseInherited = [regex]::IsMatch($packageText, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
if ($packageName -cne "objc2-app-kit" -or $packageVersion -cne $expectedVersion -or
    $packageLicense -cne $expectedLicense -or $packageRepository -cne "https://github.com/madsmtm/objc2" -or
    $repositoryInherited -or $licenseInherited) {
    throw "Pinned objc2-app-kit 0.2.2 manifest must declare exact identity, MIT and repository directly without workspace inheritance."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "framework-crates/objc2-app-kit/Cargo.toml"
    SourceUrl = $packageResult.RawUrl
    EvidenceType = "PACKAGE_MANIFEST"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = 'license = "MIT"'
    RepositoryDeclaration = $packageRepository
    LicenseEvidenceKind = "PACKAGE_EXPLICIT_MIT_AND_REPOSITORY"
    ExpectedGitBlobSha1 = $packageResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $packageResult.ActualGitBlobSha1
    SizeBytes = $packageResult.SizeBytes
    Sha256 = $packageResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/package-source/objc2-app-kit-0.2.2/Cargo.toml"
})

$workspaceManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "workspace-source/Cargo.toml"
$workspaceResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "Cargo.toml" -Destination $workspaceManifestPath
$workspaceText = Get-Content -LiteralPath $workspaceManifestPath -Raw
$workspaceMembers = [regex]::IsMatch($workspaceText, '(?m)"framework-crates/\*"(?:\s*,|\s*$)')
$workspacePackageSection = Get-TomlSection -Text $workspaceText -Section "workspace.package"
if (-not $workspaceMembers -or -not [string]::IsNullOrWhiteSpace($workspacePackageSection)) {
    throw "Pinned objc2-app-kit 0.2.2 workspace must include framework-crates/* and must not supply inherited workspace package metadata."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "Cargo.toml"
    SourceUrl = $workspaceResult.RawUrl
    EvidenceType = "WORKSPACE_MEMBERSHIP"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "No workspace.package.license field"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "WORKSPACE_MEMBERSHIP_ONLY_NO_LICENSE_INHERITANCE"
    ExpectedGitBlobSha1 = $workspaceResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $workspaceResult.ActualGitBlobSha1
    SizeBytes = $workspaceResult.SizeBytes
    Sha256 = $workspaceResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/workspace-source/Cargo.toml"
})

$licenseDestination = Join-Path (Join-Path $sourceRoot $safeGroup) "license-scope/LICENSE.txt"
$licenseResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "LICENSE.txt" -Destination $licenseDestination
$licenseText = Get-Content -LiteralPath $licenseDestination -Raw
if ($licenseText -notmatch '(?m)^MIT License\s*$' -or
    $licenseText -notmatch '(?is)Permission is hereby granted, free of charge' -or
    $licenseText -notmatch '(?is)copyright notice and this permission notice shall be included') {
    throw "Pinned objc2-app-kit 0.2.2 LICENSE.txt does not contain the expected MIT grant and conditions."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "LICENSE.txt"
    SourceUrl = $licenseResult.RawUrl
    EvidenceType = "LICENSE_SCOPE_SOURCE"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "MIT License text"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "VERSIONED_ROOT_MIT_LICENSE_TEXT"
    ExpectedGitBlobSha1 = $licenseResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $licenseResult.ActualGitBlobSha1
    SizeBytes = $licenseResult.SizeBytes
    Sha256 = $licenseResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/license-scope/LICENSE.txt"
})

if ($records.Count -ne 3 -or
    @($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "WORKSPACE_MEMBERSHIP").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "LICENSE_SCOPE_SOURCE").Count -ne 1) {
    throw "Expected one package manifest, one workspace membership manifest and one license scope source."
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$recordsPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-summary.md"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{
        RelativePath = $relative
        SizeBytes = [int64]$file.Length
        Sha256 = Get-Sha256 -Path $file.FullName
    })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
$verifiedBlobCount = @($records | Where-Object { $_.ExpectedGitBlobSha1 -eq $_.ActualGitBlobSha1 }).Count
if ($verifiedBlobCount -ne 3) { throw "One or more objc2-app-kit 0.2.2 source files failed Git blob identity verification." }
$summary = @(
    "# P0.40 objc2-app-kit 0.2.2 Pinned Source Evidence",
    "",
    "- Package manifests: 1",
    "- Workspace membership manifests: 1",
    "- License scope sources: 1",
    "- Archive-derived immutable commit: $vcsCommit",
    "- Source path in repository: $vcsPath",
    "- Package license declaration: MIT (explicit in the package manifest)",
    "- Package repository declaration: $packageRepository (explicit in the package manifest)",
    "- Workspace package license inheritance: none",
    "- Verified Git blob SHA-1 identities: $verifiedBlobCount",
    "- SHA-256/size manifest entries: $($manifestRows.Count)",
    "",
    "The version-pinned LICENSE.txt contains the MIT grant and conditions. This source capture does not establish the full scope of generated/native materials or approve redistribution. The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8
Write-Host "[PASS] Captured objc2-app-kit 0.2.2 package manifest at the archive-derived immutable commit."
Write-Host "[PASS] Verified package MIT and repository metadata are direct, not workspace-inherited."
Write-Host "[PASS] Verified workspace membership and absence of inherited package license metadata."
Write-Host "[PASS] Captured version-pinned LICENSE.txt with MIT grant and conditions."
Write-Host "[PASS] Verified all three source files against Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
) {
        throw "Pinned Git tree has no regular blob for $Repository/$Path at $Commit."
    }
    return $blob
}

function Get-SourceFile {
    param([string]$Repository, [string]$Commit, [string]$Path, [string]$Destination)
    if ($Repository -cne $expectedRepository) { throw "Unexpected objc2 upstream repository: '$Repository'." }
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Source commit is not an immutable 40-character SHA: '$Commit'." }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Cannot fetch an empty upstream source path." }
    $encodedPath = (($Path -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    $rawUrl = "https://raw.githubusercontent.com/$Repository/$Commit/$encodedPath"
    $expectedBlob = Get-PinnedGitBlobSha1 -Repository $Repository -Commit $Commit -Path $Path
    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null
    Invoke-WebRequest -Uri $rawUrl -OutFile $Destination -UseBasicParsing
    $actualBlob = Get-GitBlobSha1 -Path $Destination
    if ($actualBlob -cne $expectedBlob) {
        throw "Pinned Git blob mismatch for $Repository/$Path at commit $Commit. Expected $expectedBlob, found $actualBlob."
    }
    return [pscustomobject]@{
        ExpectedGitBlobSha1 = $expectedBlob
        ActualGitBlobSha1 = $actualBlob
        SizeBytes = [int64](Get-Item -LiteralPath $Destination).Length
        Sha256 = Get-Sha256 -Path $Destination
        RawUrl = $rawUrl
    }
}

$archives = @(Import-Csv -LiteralPath $archiveCsv)
if ($archives.Count -ne 1) { throw "Expected exactly one unique objc2-app-kit 0.2.2 archive row; found $($archives.Count)." }
$archive = $archives[0]
if ($archive.Package -cne "objc2-app-kit" -or $archive.Version -cne $expectedVersion -or
    $archive.Projects -cne "slint-tokio" -or $archive.ProjectLockfileCount -ne "1" -or
    $archive.CargoLockChecksumSha256 -cne $expectedChecksum -or $archive.ArchiveSha256 -cne $expectedChecksum -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.ExpectedLicenseExpression -cne $expectedLicense -or $archive.NormalizedManifestLicense -cne $expectedLicense -or
    $archive.SourceRepository -cne $expectedRepository -or $archive.VcsCommit -cne $expectedCommit -or
    $archive.VcsPathInRepository -cne $expectedPath -or $archive.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED") {
    throw "objc2-app-kit archive row does not match the exact 0.2.2 Slint-only P0.17 scope."
}

$packageKey = "objc2-app-kit-$expectedVersion"
$vcsFile = Join-Path $ArchiveEvidenceDirectory ("package-evidence/" + $packageKey + "/vcs-provenance/cargo-vcs-info.json")
if (-not (Test-Path -LiteralPath $vcsFile -PathType Leaf)) { throw "Captured Cargo VCS provenance is missing for $packageKey." }
$vcs = Get-Content -LiteralPath $vcsFile -Raw | ConvertFrom-Json
$vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
$vcsPath = Assert-SafeSourcePath -Path ([string]$vcs.path_in_vcs)
if ($vcsCommit -cne $expectedCommit -or $vcsPath -cne $expectedPath -or
    $vcsCommit -cne [string]$archive.VcsCommit.ToLowerInvariant() -or $vcsPath -cne [string]$archive.VcsPathInRepository) {
    throw "objc2-app-kit 0.2.2 archive VCS provenance does not match the pinned release commit/path. Commit '$vcsCommit', path '$vcsPath'."
}

$sourceRoot = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-source-evidence"
$safeGroup = "objc2-app-kit-madsmtm-objc2-$vcsCommit"
$records = New-Object System.Collections.Generic.List[object]

$packageManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "package-source/objc2-app-kit-0.2.2/Cargo.toml"
$packageResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "framework-crates/objc2-app-kit/Cargo.toml" -Destination $packageManifestPath
$packageText = Get-Content -LiteralPath $packageManifestPath -Raw
$packageName = Get-TomlString -Text $packageText -Section "package" -Key "name"
$packageVersion = Get-TomlString -Text $packageText -Section "package" -Key "version"
$packageLicense = Get-TomlString -Text $packageText -Section "package" -Key "license"
$packageRepository = Get-TomlString -Text $packageText -Section "package" -Key "repository"
$repositoryInherited = [regex]::IsMatch($packageText, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
$licenseInherited = [regex]::IsMatch($packageText, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
if ($packageName -cne "objc2-app-kit" -or $packageVersion -cne $expectedVersion -or
    $packageLicense -cne $expectedLicense -or $packageRepository -cne "https://github.com/madsmtm/objc2" -or
    $repositoryInherited -or $licenseInherited) {
    throw "Pinned objc2-app-kit 0.2.2 manifest must declare exact identity, MIT and repository directly without workspace inheritance."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "framework-crates/objc2-app-kit/Cargo.toml"
    SourceUrl = $packageResult.RawUrl
    EvidenceType = "PACKAGE_MANIFEST"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = 'license = "MIT"'
    RepositoryDeclaration = $packageRepository
    LicenseEvidenceKind = "PACKAGE_EXPLICIT_MIT_AND_REPOSITORY"
    ExpectedGitBlobSha1 = $packageResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $packageResult.ActualGitBlobSha1
    SizeBytes = $packageResult.SizeBytes
    Sha256 = $packageResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/package-source/objc2-app-kit-0.2.2/Cargo.toml"
})

$workspaceManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "workspace-source/Cargo.toml"
$workspaceResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "Cargo.toml" -Destination $workspaceManifestPath
$workspaceText = Get-Content -LiteralPath $workspaceManifestPath -Raw
$workspaceMembers = [regex]::IsMatch($workspaceText, '(?m)"framework-crates/\*"(?:\s*,|\s*$)')
$workspacePackageSection = Get-TomlSection -Text $workspaceText -Section "workspace.package"
if (-not $workspaceMembers -or -not [string]::IsNullOrWhiteSpace($workspacePackageSection)) {
    throw "Pinned objc2-app-kit 0.2.2 workspace must include framework-crates/* and must not supply inherited workspace package metadata."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "Cargo.toml"
    SourceUrl = $workspaceResult.RawUrl
    EvidenceType = "WORKSPACE_MEMBERSHIP"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "No workspace.package.license field"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "WORKSPACE_MEMBERSHIP_ONLY_NO_LICENSE_INHERITANCE"
    ExpectedGitBlobSha1 = $workspaceResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $workspaceResult.ActualGitBlobSha1
    SizeBytes = $workspaceResult.SizeBytes
    Sha256 = $workspaceResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/workspace-source/Cargo.toml"
})

$licenseDestination = Join-Path (Join-Path $sourceRoot $safeGroup) "license-scope/LICENSE.txt"
$licenseResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "LICENSE.txt" -Destination $licenseDestination
$licenseText = Get-Content -LiteralPath $licenseDestination -Raw
if ($licenseText -notmatch '(?m)^MIT License\s*$' -or
    $licenseText -notmatch '(?is)Permission is hereby granted, free of charge' -or
    $licenseText -notmatch '(?is)copyright notice and this permission notice shall be included') {
    throw "Pinned objc2-app-kit 0.2.2 LICENSE.txt does not contain the expected MIT grant and conditions."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2-app-kit"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "LICENSE.txt"
    SourceUrl = $licenseResult.RawUrl
    EvidenceType = "LICENSE_SCOPE_SOURCE"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "MIT License text"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "VERSIONED_ROOT_MIT_LICENSE_TEXT"
    ExpectedGitBlobSha1 = $licenseResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $licenseResult.ActualGitBlobSha1
    SizeBytes = $licenseResult.SizeBytes
    Sha256 = $licenseResult.Sha256
    RelativePath = "objc2-app-kit-0.2.2-source-evidence/$safeGroup/license-scope/LICENSE.txt"
})

if ($records.Count -ne 3 -or
    @($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "WORKSPACE_MEMBERSHIP").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "LICENSE_SCOPE_SOURCE").Count -ne 1) {
    throw "Expected one package manifest, one workspace membership manifest and one license scope source."
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$recordsPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "objc2-app-kit-0.2.2-upstream-source-summary.md"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{
        RelativePath = $relative
        SizeBytes = [int64]$file.Length
        Sha256 = Get-Sha256 -Path $file.FullName
    })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
$verifiedBlobCount = @($records | Where-Object { $_.ExpectedGitBlobSha1 -eq $_.ActualGitBlobSha1 }).Count
if ($verifiedBlobCount -ne 3) { throw "One or more objc2-app-kit 0.2.2 source files failed Git blob identity verification." }
$summary = @(
    "# P0.40 objc2-app-kit 0.2.2 Pinned Source Evidence",
    "",
    "- Package manifests: 1",
    "- Workspace membership manifests: 1",
    "- License scope sources: 1",
    "- Archive-derived immutable commit: $vcsCommit",
    "- Source path in repository: $vcsPath",
    "- Package license declaration: MIT (explicit in the package manifest)",
    "- Package repository declaration: $packageRepository (explicit in the package manifest)",
    "- Workspace package license inheritance: none",
    "- Verified Git blob SHA-1 identities: $verifiedBlobCount",
    "- SHA-256/size manifest entries: $($manifestRows.Count)",
    "",
    "The version-pinned LICENSE.txt contains the MIT grant and conditions. This source capture does not establish the full scope of generated/native materials or approve redistribution. The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8
Write-Host "[PASS] Captured objc2-app-kit 0.2.2 package manifest at the archive-derived immutable commit."
Write-Host "[PASS] Verified package MIT and repository metadata are direct, not workspace-inherited."
Write-Host "[PASS] Verified workspace membership and absence of inherited package license metadata."
Write-Host "[PASS] Captured version-pinned LICENSE.txt with MIT grant and conditions."
Write-Host "[PASS] Verified all three source files against Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] The P0.17 slint-tokio objc2-app-kit 0.2.2 record remains OPEN."
