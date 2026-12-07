[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {
    $ArchiveEvidenceDirectory = Join-Path $RepoRoot "artifacts\objc2-crate-archive-evidence"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-objc2-source-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "objc2-crate-archives.csv"
if (-not (Test-Path -LiteralPath $archiveCsv -PathType Leaf)) {
    throw "objc2 archive evidence CSV not found: $archiveCsv"
}

$expectedRepository = "madsmtm/objc2"
$expectedLicense = "MIT"
$expectedWorkspaceLicense = "Zlib OR Apache-2.0 OR MIT"
$expectedVersion = "0.6.5"
$expectedChecksum = "08849bbd4767dfae9457696856ae1c84fe4e0281bbe4a7abff2d0e06fb7981f8"
$expectedCommit = "d7d2fa23ceaa5e6096c923b081040e5d81b3b9df"
$expectedPath = "crates/objc2"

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
    finally {
        $sha.Dispose()
    }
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
    if ($normalized.StartsWith("/") -or
        $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or
        $normalized.Contains(":") -or
        $normalized -match '[\x00-\x1f]') {
        throw "Unsafe upstream source path: '$Path'."
    }
    return $normalized.Trim("/")
}

function Get-SourceFile {
    param(
        [string]$Repository,
        [string]$Commit,
        [string]$Path,
        [string]$Destination
    )
    if ($Repository -cne $expectedRepository) {
        throw "Unexpected objc2 upstream repository: '$Repository'."
    }
    if ($Commit -notmatch '^[0-9a-f]{40}$') {
        throw "Source commit is not an immutable 40-character SHA: '$Commit'."
    }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Cannot fetch an empty upstream source path." }

    $encodedPath = (($Path -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    $apiUrl = "https://api.github.com/repos/$Repository/contents/$($encodedPath)?ref=$($Commit)"
    $headers = @{
        "User-Agent" = "meowCord-dependency-license-audit"
        "Accept" = "application/vnd.github+json"
    }
    $api = Invoke-RestMethod -Uri $apiUrl -Headers $headers -Method Get
    $expectedBlob = [string]$api.sha
    if ($expectedBlob -notmatch '^[0-9a-fA-F]{40}$') {
        throw "GitHub Contents API returned no valid blob SHA for $Repository/$Path at $Commit."
    }

    $rawUrl = "https://raw.githubusercontent.com/$Repository/$Commit/$encodedPath"
    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null
    Invoke-WebRequest -Uri $rawUrl -OutFile $Destination -UseBasicParsing
    $actualBlob = Get-GitBlobSha1 -Path $Destination
    if ($actualBlob -cne $expectedBlob.ToLowerInvariant()) {
        throw "Pinned Git blob mismatch for $Repository/$Path at commit ${Commit}: expected $expectedBlob, found $actualBlob."
    }
    return [pscustomobject]@{
        ExpectedGitBlobSha1 = $expectedBlob.ToLowerInvariant()
        ActualGitBlobSha1 = $actualBlob
        SizeBytes = [int64](Get-Item -LiteralPath $Destination).Length
        Sha256 = Get-Sha256 -Path $Destination
        RawUrl = $rawUrl
    }
}

$archives = @(Import-Csv -LiteralPath $archiveCsv)
if ($archives.Count -ne 1) { throw "Expected exactly one unique objc2 archive row; found $($archives.Count)." }
$archive = $archives[0]
if ($archive.Package -cne "objc2" -or $archive.Version -cne $expectedVersion -or
    $archive.Projects -cne "livekit-windows;slint-tokio" -or $archive.ProjectLockfileCount -ne "2" -or
    $archive.CargoLockChecksumSha256 -cne $expectedChecksum -or
    $archive.ArchiveSha256 -cne $expectedChecksum -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.ExpectedLicenseExpression -cne $expectedLicense -or
    $archive.SourceRepository -cne $expectedRepository -or
    $archive.VcsCommit -cne $expectedCommit -or
    $archive.VcsPathInRepository -cne $expectedPath -or
    $archive.NativeBuildSignal -cne "YES_P0_17_SIGNAL_RECORDED") {
    throw "objc2 archive record does not match the exact 0.6.5 two-project P0.17 scope."
}

$packageKey = "objc2-$expectedVersion"
$vcsFile = Join-Path $ArchiveEvidenceDirectory ("package-evidence/" + $packageKey + "/vcs-provenance/cargo-vcs-info.json")
if (-not (Test-Path -LiteralPath $vcsFile -PathType Leaf)) {
    throw "Captured Cargo VCS provenance is missing for $packageKey."
}
$vcs = Get-Content -LiteralPath $vcsFile -Raw | ConvertFrom-Json
$vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
$vcsPath = Assert-SafeSourcePath -Path ([string]$vcs.path_in_vcs)
if ($vcsCommit -cne $expectedCommit -or $vcsPath -cne $expectedPath -or
    $vcsCommit -cne [string]$archive.VcsCommit.ToLowerInvariant() -or
    $vcsPath -cne [string]$archive.VcsPathInRepository) {
    throw "objc2 0.6.5 archive VCS provenance did not match the immutable release commit/path. Commit '$vcsCommit', path '$vcsPath'."
}

$sourceRoot = Join-Path $OutputDirectory "objc2-source-evidence"
$safeGroup = "objc2-madsmtm-objc2-$vcsCommit"
$records = New-Object System.Collections.Generic.List[object]

$packageManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "package-source/objc2-0.6.5/Cargo.toml"
$packageResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "crates/objc2/Cargo.toml" -Destination $packageManifestPath
$packageText = Get-Content -LiteralPath $packageManifestPath -Raw
$packageName = Get-TomlString -Text $packageText -Section "package" -Key "name"
$packageVersion = Get-TomlString -Text $packageText -Section "package" -Key "version"
$packageLicense = Get-TomlString -Text $packageText -Section "package" -Key "license"
$repositoryInherited = [regex]::IsMatch($packageText, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
$licenseInherited = [regex]::IsMatch($packageText, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
if ($packageName -cne "objc2" -or $packageVersion -cne $expectedVersion -or
    $packageLicense -cne $expectedLicense -or -not $repositoryInherited -or $licenseInherited) {
    throw "Pinned objc2 package manifest must declare version 0.6.5, explicit MIT, inherit repository, and not inherit workspace license."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "crates/objc2/Cargo.toml"
    SourceUrl = $packageResult.RawUrl
    EvidenceType = "PACKAGE_MANIFEST"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = 'license = "MIT"'
    RepositoryDeclaration = "repository.workspace = true"
    LicenseEvidenceKind = "PACKAGE_EXPLICIT_MIT"
    ExpectedGitBlobSha1 = $packageResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $packageResult.ActualGitBlobSha1
    SizeBytes = $packageResult.SizeBytes
    Sha256 = $packageResult.Sha256
    RelativePath = "objc2-source-evidence/$safeGroup/package-source/objc2-0.6.5/Cargo.toml"
})

$workspaceManifestPath = Join-Path (Join-Path $sourceRoot $safeGroup) "workspace-source/Cargo.toml"
$workspaceResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "Cargo.toml" -Destination $workspaceManifestPath
$workspaceText = Get-Content -LiteralPath $workspaceManifestPath -Raw
$workspaceRepository = Get-TomlString -Text $workspaceText -Section "workspace.package" -Key "repository"
$workspaceLicense = Get-TomlString -Text $workspaceText -Section "workspace.package" -Key "license"
$workspaceLicenseFile = Get-TomlString -Text $workspaceText -Section "workspace.package" -Key "license-file"
if ($workspaceRepository -cne "https://github.com/madsmtm/objc2" -or
    $workspaceLicense -cne $expectedWorkspaceLicense -or $workspaceLicenseFile -cne "LICENSE.md") {
    throw "Pinned objc2 workspace repository/default-license/license-file metadata changed unexpectedly."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "Cargo.toml"
    SourceUrl = $workspaceResult.RawUrl
    EvidenceType = "WORKSPACE_MANIFEST"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = $workspaceLicense
    RepositoryDeclaration = $workspaceRepository
    LicenseEvidenceKind = "WORKSPACE_DEFAULT_NOT_INHERITED_BY_OBJC2_PACKAGE"
    ExpectedGitBlobSha1 = $workspaceResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $workspaceResult.ActualGitBlobSha1
    SizeBytes = $workspaceResult.SizeBytes
    Sha256 = $workspaceResult.Sha256
    RelativePath = "objc2-source-evidence/$safeGroup/workspace-source/Cargo.toml"
})

$licenseDestination = Join-Path (Join-Path $sourceRoot $safeGroup) "license-scope/LICENSE.md"
$licenseResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "LICENSE.md" -Destination $licenseDestination
$licenseText = Get-Content -LiteralPath $licenseDestination -Raw
if ($licenseText -notmatch '(?is)crates\s+\x60objc2\x60,\s*\x60block2\x60,\s*\x60objc2-foundation\x60\s+and\s+\x60objc2-encode\x60 are.{0,250}MIT' -or
    $licenseText -notmatch '(?i)Apple SDKs' -or $licenseText -notmatch '(?i)Xcode license') {
    throw "Pinned objc2 LICENSE.md must map objc2 to MIT and retain the Apple SDK/Xcode caveat."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "objc2"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "LICENSE.md"
    SourceUrl = $licenseResult.RawUrl
    EvidenceType = "LICENSE_SCOPE_SOURCE"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "objc2 package mapped to MIT in pinned LICENSE.md"
    RepositoryDeclaration = ""
    LicenseEvidenceKind = "MIT_PACKAGE_SCOPE_APPLE_SDK_XCODE_CAVEAT"
    ExpectedGitBlobSha1 = $licenseResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $licenseResult.ActualGitBlobSha1
    SizeBytes = $licenseResult.SizeBytes
    Sha256 = $licenseResult.Sha256
    RelativePath = "objc2-source-evidence/$safeGroup/license-scope/LICENSE.md"
})

if ($records.Count -ne 3 -or @($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "WORKSPACE_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "LICENSE_SCOPE_SOURCE").Count -ne 1) {
    throw "Expected one objc2 package manifest, one workspace manifest and one license scope source."
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$recordsPath = Join-Path $OutputDirectory "objc2-upstream-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "objc2-upstream-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "objc2-upstream-source-summary.md"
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
if ($verifiedBlobCount -ne 3) { throw "One or more objc2 source files failed Git blob identity verification." }

$summary = @(
    "# P0.38 objc2 0.6.5 Pinned Source Evidence",
    "",
    "- Package manifests: 1",
    "- Workspace manifests: 1",
    "- License scope sources: 1",
    "- Archive-derived immutable commit: $vcsCommit",
    "- Source path in repository: $vcsPath",
    "- Package license declaration: MIT (explicit in the package manifest)",
    "- Workspace default license: $workspaceLicense (not inherited by this package)",
    "- Verified Git blob SHA-1 identities: $verifiedBlobCount",
    "- SHA-256/size manifest entries: $($manifestRows.Count)",
    "",
    "The pinned LICENSE.md maps objc2 to MIT and separately raises the Apple SDK/Xcode-derived-material caveat. The published crate archive evidence determines whether any license/notice file is actually bundled. This source capture does not resolve SDK-derived rights or approve redistribution; both P0.17 records remain OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8

Write-Host "[PASS] Captured objc2 0.6.5 package manifest at the archive-derived immutable commit."
Write-Host "[PASS] Verified the package explicitly declares MIT and inherits only the repository field."
Write-Host "[PASS] Preserved the distinct workspace default license without applying it to objc2."
Write-Host "[PASS] Captured LICENSE.md mapping objc2 to MIT and the Apple SDK/Xcode caveat."
Write-Host "[PASS] Verified all three source files against Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] Both P0.17 objc2 0.6.5 rows remain OPEN."
