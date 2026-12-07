[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {
    $ArchiveEvidenceDirectory = Join-Path $RepoRoot "artifacts\dispatch2-crate-archive-evidence"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-dispatch2-source-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "dispatch2-crate-archives.csv"
if (-not (Test-Path -LiteralPath $archiveCsv -PathType Leaf)) {
    throw "dispatch2 archive evidence CSV not found: $archiveCsv"
}

$expectedRepository = "madsmtm/objc2"
$expectedLicense = "Zlib OR Apache-2.0 OR MIT"
$expectedVersion = "0.3.1"
$expectedCommit = "8852b424193ca41602281b3d7540d7c8ed51e49a"
$expectedPath = "crates/dispatch2"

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
    if ($match.Success) {
        return [string]$match.Groups["body"].Value
    }
    return ""
}

function Get-TomlString {
    param([string]$Text, [string]$Section, [string]$Key)
    $body = Get-TomlSection -Text $Text -Section $Section
    $escapedKey = [regex]::Escape($Key)
    $match = [regex]::Match($body, "(?m)^\s*$escapedKey\s*=\s*""(?<value>[^""]+)""\s*(?:#.*)?$")
    if ($match.Success) {
        return [string]$match.Groups["value"].Value
    }
    return ""
}

function Assert-SafeSourcePath {
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.Trim("/") -eq ".") {
        return ""
    }
    if ($normalized.StartsWith("/") -or
        $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or
        $normalized.Contains(":") -or
        $normalized -match '[\x00-\x1f]') {
        throw "Unsafe upstream source path: '$Path'."
    }
    return $normalized.Trim("/")
}

function Join-SourcePath {
    param([string]$BasePath, [string]$Leaf)
    $base = Assert-SafeSourcePath -Path $BasePath
    if ([string]::IsNullOrWhiteSpace($base)) {
        return $Leaf
    }
    return "$base/$Leaf"
}

function Assert-Dispatch2LicenseScope {
    param([string]$Text)
    if ($Text -notmatch '(?is)All other crates are.{0,220}Zlib.{0,120}Apache-2\.0.{0,120}MIT') {
        throw "Pinned objc2 LICENSE.md does not preserve the Zlib, Apache-2.0 and MIT alternative licensing statement for other crates."
    }
    if ($Text -notmatch '(?i)Apple SDKs' -or $Text -notmatch '(?i)Xcode license') {
        throw "Pinned objc2 LICENSE.md is missing the Apple SDK-derived/Xcode licensing caveat."
    }
}

function Get-SourceFile {
    param(
        [string]$Repository,
        [string]$Commit,
        [string]$Path,
        [string]$Destination
    )

    if ($Repository -cne $expectedRepository) {
        throw "Unexpected dispatch2 upstream repository: '$Repository'."
    }
    if ($Commit -notmatch '^[0-9a-f]{40}$') {
        throw "Source commit is not an immutable 40-character SHA: '$Commit'."
    }
    $Path = Assert-SafeSourcePath -Path $Path
    if ([string]::IsNullOrWhiteSpace($Path)) {
        throw "Cannot fetch an empty upstream source path."
    }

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
        throw "Pinned Git blob mismatch for $Repository/$Path at commit $($Commit): expected $expectedBlob, found $actualBlob."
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
if ($archives.Count -ne 1) {
    throw "Expected exactly one unique dispatch2 archive row; found $($archives.Count)."
}
$archive = $archives[0]
if ($archive.Package -cne "dispatch2" -or $archive.Version -cne $expectedVersion -or
    $archive.Projects -cne "livekit-windows;slint-tokio" -or $archive.ProjectLockfileCount -ne "2" -or
    $archive.CargoLockChecksumSha256 -cne "1e0e367e4e7da84520dedcac1901e4da967309406d1e51017ae1abfb97adbd38" -or
    $archive.ExpectedLicenseExpression -cne $expectedLicense -or $archive.SourceRepository -cne $expectedRepository) {
    throw "dispatch2 archive record does not match the expected 0.3.1 two-project P0.17 scope."
}

$packageKey = "dispatch2-$expectedVersion"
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
    throw "dispatch2 0.3.1 archive VCS provenance did not match the version-pinned source commit/path. Commit '$vcsCommit', path '$vcsPath'."
}

$sourceRoot = Join-Path $OutputDirectory "dispatch2-source-evidence"
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null
$safeGroup = "dispatch2-madsmtm-objc2-$vcsCommit"
$records = New-Object System.Collections.Generic.List[object]

$manifestSourcePath = Join-SourcePath -BasePath $vcsPath -Leaf "Cargo.toml"
$manifestDestination = Join-Path (Join-Path $sourceRoot $safeGroup) "package-source/dispatch2-0.3.1/Cargo.toml"
$manifestResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path $manifestSourcePath -Destination $manifestDestination
$manifestText = Get-Content -LiteralPath $manifestDestination -Raw
$manifestName = Get-TomlString -Text $manifestText -Section "package" -Key "name"
$manifestVersion = Get-TomlString -Text $manifestText -Section "package" -Key "version"
$manifestLicense = Get-TomlString -Text $manifestText -Section "package" -Key "license"
$manifestRepository = Get-TomlString -Text $manifestText -Section "package" -Key "repository"
$licenseInherited = [regex]::IsMatch($manifestText, '(?m)^\s*license\.workspace\s*=\s*true\s*(?:#.*)?$')
$repositoryInherited = [regex]::IsMatch($manifestText, '(?m)^\s*repository\.workspace\s*=\s*true\s*(?:#.*)?$')
if ($manifestName -cne "dispatch2" -or $manifestVersion -cne $expectedVersion -or
    -not $licenseInherited -or -not $repositoryInherited -or $manifestLicense -or $manifestRepository) {
    throw "Pinned dispatch2 0.3.1 source manifest identity or workspace-inherited metadata mismatch."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "dispatch2"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = $manifestSourcePath
    SourceUrl = $manifestResult.RawUrl
    EvidenceType = "PACKAGE_MANIFEST"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = "license.workspace = true"
    RepositoryDeclaration = "repository.workspace = true"
    LicenseEvidenceKind = ""
    ExpectedGitBlobSha1 = $manifestResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $manifestResult.ActualGitBlobSha1
    SizeBytes = $manifestResult.SizeBytes
    Sha256 = $manifestResult.Sha256
    RelativePath = "dispatch2-source-evidence/$safeGroup/package-source/dispatch2-0.3.1/Cargo.toml"
})

$workspaceDestination = Join-Path (Join-Path $sourceRoot $safeGroup) "workspace-source/Cargo.toml"
$workspaceResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "Cargo.toml" -Destination $workspaceDestination
$workspaceText = Get-Content -LiteralPath $workspaceDestination -Raw
$workspaceRepository = Get-TomlString -Text $workspaceText -Section "workspace.package" -Key "repository"
$workspaceLicense = Get-TomlString -Text $workspaceText -Section "workspace.package" -Key "license"
if ($workspaceRepository -cne "https://github.com/madsmtm/objc2" -or $workspaceLicense -cne $expectedLicense) {
    throw "Pinned objc2 workspace repository/license metadata does not resolve the dispatch2 0.3.1 package declaration."
}
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "dispatch2"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "Cargo.toml"
    SourceUrl = $workspaceResult.RawUrl
    EvidenceType = "WORKSPACE_MANIFEST"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = $workspaceLicense
    RepositoryDeclaration = $workspaceRepository
    LicenseEvidenceKind = ""
    ExpectedGitBlobSha1 = $workspaceResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $workspaceResult.ActualGitBlobSha1
    SizeBytes = $workspaceResult.SizeBytes
    Sha256 = $workspaceResult.Sha256
    RelativePath = "dispatch2-source-evidence/$safeGroup/workspace-source/Cargo.toml"
})

$licenseDestination = Join-Path (Join-Path $sourceRoot $safeGroup) "license-source/LICENSE.md"
$licenseResult = Get-SourceFile -Repository $expectedRepository -Commit $vcsCommit -Path "LICENSE.md" -Destination $licenseDestination
$licenseText = Get-Content -LiteralPath $licenseDestination -Raw
Assert-Dispatch2LicenseScope -Text $licenseText
$records.Add([pscustomobject]@{
    Projects = [string]$archive.Projects
    Package = "dispatch2"
    Version = $expectedVersion
    SourceRepository = $expectedRepository
    SourceCommit = $vcsCommit
    SourcePath = "LICENSE.md"
    SourceUrl = $licenseResult.RawUrl
    EvidenceType = "LICENSE_SCOPE_SOURCE"
    ExpectedLicenseExpression = $expectedLicense
    DeclaredLicenseExpression = $expectedLicense
    LicenseEvidenceKind = "WORKSPACE_TRIPLE_OPTION_APPLE_SDK_SCOPE"
    ExpectedGitBlobSha1 = $licenseResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $licenseResult.ActualGitBlobSha1
    SizeBytes = $licenseResult.SizeBytes
    Sha256 = $licenseResult.Sha256
    RelativePath = "dispatch2-source-evidence/$safeGroup/license-source/LICENSE.md"
})

if ($records.Count -ne 3 -or @($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "WORKSPACE_MANIFEST").Count -ne 1 -or
    @($records | Where-Object EvidenceType -eq "LICENSE_SCOPE_SOURCE").Count -ne 1) {
    throw "Expected one dispatch2 package manifest, one workspace manifest and one license scope source."
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$recordsPath = Join-Path $OutputDirectory "dispatch2-upstream-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "dispatch2-upstream-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "dispatch2-upstream-source-summary.md"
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
if ($verifiedBlobCount -ne 3) {
    throw "One or more dispatch2 source files failed Git blob identity verification."
}

$summary = @(
    "# P0.37 dispatch2 0.3.1 Pinned Source Evidence",
    "",
    "- Package manifests: 1",
    "- Workspace manifests: 1",
    "- License scope sources: 1",
    "- Archive-derived immutable commit: $vcsCommit",
    "- Source path in repository: $vcsPath",
    "- Verified Git blob SHA-1 identities: $verifiedBlobCount",
    "- SHA-256/size manifest entries: $($manifestRows.Count)",
    "",
    "The exact SPDX expression is preserved as Zlib OR Apache-2.0 OR MIT. The pinned workspace LICENSE.md records the alternative license set for other framework crates and retains the Apple SDK/Xcode-derived material caveat. No license option is selected; both P0.17 dispatch2 records remain OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8

Write-Host "[PASS] Captured the dispatch2 0.3.1 package manifest at its archive-derived immutable commit."
Write-Host "[PASS] Resolved package repository and license metadata through the pinned workspace root manifest."
Write-Host "[PASS] Captured the pinned LICENSE.md with Zlib/Apache/MIT options and Apple SDK/Xcode caveat."
Write-Host "[PASS] Verified all three source files against Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] Both P0.17 dispatch2 records remain OPEN."
