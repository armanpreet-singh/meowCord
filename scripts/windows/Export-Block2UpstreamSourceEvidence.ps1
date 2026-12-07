[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {
    $ArchiveEvidenceDirectory = Join-Path $RepoRoot "artifacts\block2-crate-archive-evidence"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-block2-source-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "block2-crate-archives.csv"
if (-not (Test-Path -LiteralPath $archiveCsv -PathType Leaf)) { throw "block2 archive evidence CSV not found: $archiveCsv" }

$expectedLicense = "MIT"

function Get-Sha256 {
    param([string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-GitBlobSha1 {
    param([string]$Path)
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $prefix = [System.Text.Encoding]::UTF8.GetBytes(("blob {0}" -f $bytes.Length) + [char]0)
    $payload = New-Object byte[] ($prefix.Length + $bytes.Length)
    [System.Buffer]::BlockCopy($prefix, 0, $payload, 0, $prefix.Length)
    [System.Buffer]::BlockCopy($bytes, 0, $payload, $prefix.Length, $bytes.Length)
    $sha = [System.Security.Cryptography.SHA1]::Create()
    try { return ([System.BitConverter]::ToString($sha.ComputeHash($payload))).Replace("-", "").ToLowerInvariant() }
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
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":") -or $normalized -match '[\x00-\x1f]') {
        throw "Unsafe upstream source path: '$Path'."
    }
    return $normalized.Trim("/")
}
function Join-SourcePath {
    param([string]$BasePath, [string]$Leaf)
    $base = Assert-SafeSourcePath -Path $BasePath
    if ([string]::IsNullOrWhiteSpace($base)) { return $Leaf }
    return "$base/$Leaf"
}
function Assert-Block2LicenseEvidence {
    param([string]$Text, [string]$Version)
    if ($Version -eq "0.5.1") {
        if ($Text -notmatch '(?i)MIT License') {
            throw "Pinned block2 0.5.1 LICENSE.txt does not contain the MIT license text."
        }
        return "PACKAGE_MIT_LICENSE_TEXT"
    }
    if ($Version -eq "0.6.2") {
        if ($Text -notmatch '(?is)crates.{0,180}block2.{0,180}MIT license') {
            throw "Pinned objc2 LICENSE.md does not explicitly identify block2 as MIT-licensed."
        }
        if ($Text -notmatch '(?i)Apple SDKs' -or $Text -notmatch '(?i)Xcode license') {
            throw "Pinned objc2 LICENSE.md is missing the Apple SDK-derived licensing caveat."
        }
        return "BLOCK2_MIT_APPLE_SDK_SCOPE"
    }
    throw "Unsupported block2 license evidence version: '$Version'."
}
function Get-SourceFile {
    param(
        [string]$Repository,
        [string]$Commit,
        [string]$Path,
        [string]$Destination
    )
    if ($Repository -cne "madsmtm/objc2") { throw "Unexpected block2 repository: '$Repository'." }
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Source commit is not an immutable 40-character SHA: '$Commit'." }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) { throw "Cannot fetch an empty source path." }
    $encodedPath = (($Path -split "/") | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    $apiUrl = "https://api.github.com/repos/$Repository/contents/$($encodedPath)?ref=$($Commit)"
    $headers = @{ "User-Agent"="meowCord-dependency-license-audit"; "Accept"="application/vnd.github+json" }
    $api = Invoke-RestMethod -Uri $apiUrl -Headers $headers -Method Get
    $expectedBlob = [string]$api.sha
    if ($expectedBlob -notmatch '^[0-9a-fA-F]{40}$') { throw "GitHub Contents API returned no valid blob SHA for $Repository/$Path at $Commit." }
    $rawUrl = "https://raw.githubusercontent.com/$Repository/$Commit/$encodedPath"
    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null
    Invoke-WebRequest -Uri $rawUrl -OutFile $Destination -UseBasicParsing
    $actualBlob = Get-GitBlobSha1 -Path $Destination
    if ($actualBlob -cne $expectedBlob.ToLowerInvariant()) {
        throw "Pinned Git blob mismatch for $Repository/$Path at ${Commit}: expected $expectedBlob, found $actualBlob."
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
if ($archives.Count -ne 2) { throw "Expected exactly two unique block2 archive rows; found $($archives.Count)." }
$sourceRoot = Join-Path $OutputDirectory "block2-source-evidence"
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null
$records = New-Object System.Collections.Generic.List[object]

foreach ($archive in $archives) {
    $packageKey = "$($archive.Package)-$($archive.Version)"
    $vcsFile = Join-Path $ArchiveEvidenceDirectory ("package-evidence/" + $packageKey + "/vcs-provenance/cargo-vcs-info.json")
    if (-not (Test-Path -LiteralPath $vcsFile -PathType Leaf)) { throw "Captured Cargo VCS provenance is missing for $packageKey." }
    $vcs = Get-Content -LiteralPath $vcsFile -Raw | ConvertFrom-Json
    $vcsCommit = [string]$vcs.git.sha1
    $vcsPath = Assert-SafeSourcePath -Path ([string]$vcs.path_in_vcs)
    if ($vcsCommit -notmatch '^[0-9a-fA-F]{40}$' -or $vcsCommit.ToLowerInvariant() -cne [string]$archive.VcsCommit -or $vcsPath -cne [string]$archive.VcsPathInRepository) {
        throw "Published archive VCS metadata does not match the captured block2 row for $packageKey."
    }

    $manifestSourcePath = Join-SourcePath -BasePath $vcsPath -Leaf "Cargo.toml"
    $safeGroup = "block2-block2-$vcsCommit"
    $manifestDestination = Join-Path (Join-Path $sourceRoot $safeGroup) ("package-source/" + $packageKey + "/Cargo.toml")
    $manifestResult = Get-SourceFile -Repository "madsmtm/objc2" -Commit $vcsCommit -Path $manifestSourcePath -Destination $manifestDestination
    $manifestText = Get-Content -LiteralPath $manifestDestination -Raw
    $manifestName = Get-TomlString -Text $manifestText -Section "package" -Key "name"
    $manifestVersion = Get-TomlString -Text $manifestText -Section "package" -Key "version"
    $manifestLicense = Get-TomlString -Text $manifestText -Section "package" -Key "license"
    $manifestRepository = Get-TomlString -Text $manifestText -Section "package" -Key "repository"
    $repositoryInherited = [regex]::IsMatch($manifestText, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
    $repositoryExplicit = $manifestRepository -match '^https://github\.com/madsmtm/objc2/?$'
    if ($manifestName -cne [string]$archive.Package -or $manifestVersion -cne [string]$archive.Version -or $manifestLicense -cne $expectedLicense -or (-not $repositoryExplicit -and -not $repositoryInherited)) {
        throw "Pinned block2 source manifest identity/license/repository-inheritance mismatch for $packageKey."
    }
    $repositoryResolutionStatus = if ($repositoryInherited) { "REPOSITORY_INHERITED_FROM_WORKSPACE" } else { "REPOSITORY_DECLARED_IN_PACKAGE" }
    $records.Add([pscustomobject]@{
        Projects = [string]$archive.Projects
        Package = [string]$archive.Package
        Version = [string]$archive.Version
        SourceRepository = "madsmtm/objc2"
        SourceCommit = $vcsCommit.ToLowerInvariant()
        SourcePath = $manifestSourcePath
        SourceUrl = $manifestResult.RawUrl
        EvidenceType = "PACKAGE_MANIFEST"
        ExpectedLicenseExpression = $expectedLicense
        DeclaredLicenseExpression = $manifestLicense
        RepositoryDeclaration = if ($repositoryInherited) { "workspace-inherited" } else { $manifestRepository }
        RepositoryResolutionStatus = $repositoryResolutionStatus
        WorkspaceRepository = ""
        LicenseEvidenceKind = ""
        ExpectedGitBlobSha1 = $manifestResult.ExpectedGitBlobSha1
        ActualGitBlobSha1 = $manifestResult.ActualGitBlobSha1
        SizeBytes = $manifestResult.SizeBytes
        Sha256 = $manifestResult.Sha256
        RelativePath = "block2-source-evidence/$safeGroup/package-source/$packageKey/Cargo.toml"
    })

    $workspaceManifestDestination = Join-Path (Join-Path $sourceRoot $safeGroup) ("workspace-source/" + $packageKey + "/Cargo.toml")
    $workspaceManifestResult = Get-SourceFile -Repository "madsmtm/objc2" -Commit $vcsCommit -Path "Cargo.toml" -Destination $workspaceManifestDestination
    $workspaceManifestText = Get-Content -LiteralPath $workspaceManifestDestination -Raw
    $workspaceRepository = Get-TomlString -Text $workspaceManifestText -Section "workspace.package" -Key "repository"
    $workspaceLicense = Get-TomlString -Text $workspaceManifestText -Section "workspace.package" -Key "license"
    if ($repositoryInherited -and $workspaceRepository -cne "https://github.com/madsmtm/objc2") {
        throw "Pinned objc2 workspace manifest repository metadata mismatch for inherited package $packageKey. Actual repository value: '$workspaceRepository'."
    }

    $repositoryResolutionStatus = if ($repositoryInherited) { "REPOSITORY_INHERITED_FROM_WORKSPACE" } else { "REPOSITORY_DECLARED_IN_PACKAGE" }
    $rootEvidenceType = if ($repositoryInherited) { "WORKSPACE_MANIFEST" } else { "SOURCE_ROOT_MANIFEST" }
    $rootExpectedMarker = if ($repositoryInherited) { "WORKSPACE_METADATA" } else { "ROOT_METADATA" }
    $records.Add([pscustomobject]@{
        Projects = [string]$archive.Projects
        Package = [string]$archive.Package
        Version = [string]$archive.Version
        SourceRepository = "madsmtm/objc2"
        SourceCommit = $vcsCommit.ToLowerInvariant()
        SourcePath = "Cargo.toml"
        SourceUrl = $workspaceManifestResult.RawUrl
        EvidenceType = $rootEvidenceType
        ExpectedLicenseExpression = $rootExpectedMarker
        DeclaredLicenseExpression = $workspaceLicense
        RepositoryDeclaration = ""
        WorkspaceRepository = $workspaceRepository
        RepositoryResolutionStatus = $repositoryResolutionStatus
        LicenseEvidenceKind = ""
        ExpectedGitBlobSha1 = $workspaceManifestResult.ExpectedGitBlobSha1
        ActualGitBlobSha1 = $workspaceManifestResult.ActualGitBlobSha1
        SizeBytes = $workspaceManifestResult.SizeBytes
        Sha256 = $workspaceManifestResult.Sha256
        RelativePath = "block2-source-evidence/$safeGroup/workspace-source/$packageKey/Cargo.toml"
    })

    $licenseSourcePath = if ([string]$archive.Version -eq "0.5.1") { "LICENSE.txt" } else { "LICENSE.md" }
    $licenseFileName = [System.IO.Path]::GetFileName($licenseSourcePath)
    $licenseDestination = Join-Path (Join-Path $sourceRoot $safeGroup) ("license-source/" + $packageKey + "/" + $licenseFileName)
    $licenseResult = Get-SourceFile -Repository "madsmtm/objc2" -Commit $vcsCommit -Path $licenseSourcePath -Destination $licenseDestination
    $licenseText = Get-Content -LiteralPath $licenseDestination -Raw
    $licenseEvidenceKind = Assert-Block2LicenseEvidence -Text $licenseText -Version ([string]$archive.Version)

    $records.Add([pscustomobject]@{
        Projects = [string]$archive.Projects
        Package = [string]$archive.Package
        Version = [string]$archive.Version
        SourceRepository = "madsmtm/objc2"
        SourceCommit = $vcsCommit.ToLowerInvariant()
        SourcePath = $licenseSourcePath
        SourceUrl = $licenseResult.RawUrl
        EvidenceType = "LICENSE_SCOPE_SOURCE"
        LicenseEvidenceKind = $licenseEvidenceKind
        ExpectedLicenseExpression = $expectedLicense
        DeclaredLicenseExpression = $expectedLicense
        RepositoryDeclaration = ""
        WorkspaceRepository = ""
        RepositoryResolutionStatus = ""
        ExpectedGitBlobSha1 = $licenseResult.ExpectedGitBlobSha1
        ActualGitBlobSha1 = $licenseResult.ActualGitBlobSha1
        SizeBytes = $licenseResult.SizeBytes
        Sha256 = $licenseResult.Sha256
        RelativePath = "block2-source-evidence/$safeGroup/license-source/$packageKey/$licenseFileName"
    })
}

if (@($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 2 -or
    @($records | Where-Object EvidenceType -in @("WORKSPACE_MANIFEST", "SOURCE_ROOT_MANIFEST")).Count -ne 2 -or
    @($records | Where-Object EvidenceType -eq "WORKSPACE_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "SOURCE_ROOT_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "LICENSE_SCOPE_SOURCE").Count -ne 2) {
    throw "Expected two package manifests, one inherited workspace manifest, one explicit-repository source-root manifest and two version-specific license sources."
}
$recordsPath = Join-Path $OutputDirectory "block2-upstream-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "block2-upstream-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "block2-upstream-source-summary.md"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8

$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath=$relative; SizeBytes=[int64]$file.Length; Sha256=Get-Sha256 -Path $file.FullName })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8

$verifiedBlobCount = @($records | Where-Object { $_.ExpectedGitBlobSha1 -eq $_.ActualGitBlobSha1 }).Count
if ($verifiedBlobCount -ne $records.Count) { throw "One or more block2 source files failed Git blob identity verification." }
$summary = @(
    "# P0.36 block2 Pinned Source Evidence",
    "",
    "- Unique package/version manifests: $(@($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count)",
    "- Archive-derived workspace manifests resolving inherited repository metadata: $(@($records | Where-Object EvidenceType -eq "WORKSPACE_MANIFEST").Count)",
    "- Archive-derived source-root manifests for explicit package repository declarations: $(@($records | Where-Object EvidenceType -eq "SOURCE_ROOT_MANIFEST").Count)",
    "- Version-pinned, version-specific MIT license evidence files: $(@($records | Where-Object EvidenceType -eq "LICENSE_SCOPE_SOURCE").Count)",
    "- Verified Git blob SHA-1 identities: $verifiedBlobCount",
    "- SHA-256/size manifest entries: $($manifestRows.Count)",
    "",
    "The exact SPDX expression remains MIT. block2 0.5.1 has version-pinned LICENSE.txt MIT text; block2 0.6.2 has LICENSE.md, which explicitly classifies block2 as MIT and retains the Apple SDK/Xcode licensing caveat. No distribution approval is inferred; all three P0.17 project/package rows remain OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8

Write-Host "[PASS] Captured two exact block2 package manifests from archive-derived immutable commits."
Write-Host "[PASS] Captured both archive-derived root manifests and verified the 0.6.2 workspace-inherited repository URL."
Write-Host "[PASS] Captured 0.5.1 LICENSE.txt MIT text and 0.6.2 LICENSE.md MIT/Apple SDK scope evidence."
Write-Host "[PASS] Verified all six source files against Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] All three P0.17 block2 records remain OPEN."
