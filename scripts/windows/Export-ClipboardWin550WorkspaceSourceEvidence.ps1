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
    $ArchiveEvidenceDirectory = Join-Path $RepoRoot "artifacts\clipboard-win-5.5.0-crate-archive-evidence"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-clipboard-win-5.5.0-source-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

$expectedRepository = "DoumanAsh/clipboard-win"
$expectedCommit = "a71229f8eab05000491982a0e6b4b3e66b3e0c6c"
$expectedPackageBlob = "1838018b0357334a15971f3754f7209bc4beab23"
$expectedLicenseBlob = "36b7cd93cdfbac762f5be4c6ce276df2ea6305c2"
$expectedReadmeBlob = "5d455b43274b7acaeb825ce599a75deb10c320cb"
$expectedChecksum = "9b76efc7832e7f5d7c01ab24ca5cd8041a47dd58e2f6054bfb53a815a2b4bf6f"
$expectedVersion = "5.5.0"
$expectedLicense = "BSL-1.0"

function Get-Sha256 {
    param([Parameter(Mandatory = $true)][string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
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
    $match = [regex]::Match($body, "(?m)^\s*$escapedKey\s*=\s*""(?<value>[^""]*)""\s*(?:#.*)?$")
    if ($match.Success) { return [string]$match.Groups["value"].Value }
    return ""
}
function Get-TomlArray {
    param([string]$Text, [string]$Section, [string]$Key)
    $body = Get-TomlSection -Text $Text -Section $Section
    $escapedKey = [regex]::Escape($Key)
    $match = [regex]::Match($body, "(?ms)^\s*$escapedKey\s*=\s*\[(?<value>.*?)\]")
    if (-not $match.Success) { return @() }
    return @([regex]::Matches($match.Groups["value"].Value, '"([^"]+)"') | ForEach-Object { $_.Groups[1].Value })
}
function Assert-SafeRelativePath {
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ([string]::IsNullOrWhiteSpace($normalized) -or $normalized.StartsWith("/") -or
        $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or
        $normalized.Contains(":") -or $normalized -match '[\x00-\x1f]') {
        throw "Unsafe pinned source path '$Path'."
    }
    return $normalized
}
function Get-SourceFile {
    param([string]$Repository, [string]$Commit, [string]$Path, [string]$Destination)
    if ($Repository -cne $expectedRepository -or $Commit -cne $expectedCommit) {
        throw "Unexpected clipboard-win upstream repository or release commit."
    }
    if ($Commit -notmatch '^[0-9a-f]{40}$') { throw "Clipboard-win source commit is not an immutable 40-character SHA." }
    $Path = Assert-SafeRelativePath -Path $Path
    return Get-PinnedGitSourceFile -Repository $Repository -Commit $Commit -Path $Path -Destination $Destination
}

$archiveCsv = Join-Path $ArchiveEvidenceDirectory "clipboard-win-5.5.0-crate-archives.csv"
if (-not (Test-Path -LiteralPath $archiveCsv -PathType Leaf)) { throw "Clipboard-win archive evidence CSV is missing: $archiveCsv" }
$archives = @(Import-Csv -LiteralPath $archiveCsv)
if ($archives.Count -ne 1) { throw "Expected exactly one clipboard-win 5.5.0 archive row; found $($archives.Count)." }
$archive = $archives[0]
if ($archive.Package -cne "clipboard-win" -or $archive.Version -cne $expectedVersion -or
    $archive.Projects -cne "slint-tokio" -or $archive.ProjectLockfileCount -ne "1" -or
    $archive.CargoLockChecksumSha256 -cne $expectedChecksum -or $archive.ArchiveSha256 -cne $expectedChecksum -or
    $archive.ArchiveChecksumMatchesCargoLock -cne "True" -or
    $archive.NormalizedManifestLicense -cne $expectedLicense -or $archive.ExpectedLicenseExpression -cne $expectedLicense -or
    $archive.SourceRepository -cne $expectedRepository -or $archive.VcsCommit -cne $expectedCommit -or
    $archive.VcsPathInRepository -cne "" -or $archive.NativeBuildSignal -cne "NO_P0_17_SIGNAL_RECORDED" -or
    $archive.CandidateLicenseNoticeFileCount -ne "0") {
    throw "Clipboard-win 5.5.0 archive row does not match the single Slint P0.17 record, pinned source, BSL-1.0 or zero-candidate scope."
}
$vcsPath = Join-Path $ArchiveEvidenceDirectory "package-evidence/clipboard-win-5.5.0/vcs-provenance/cargo-vcs-info.json"
if (-not (Test-Path -LiteralPath $vcsPath -PathType Leaf)) { throw "Clipboard-win Cargo VCS provenance is missing." }
$vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
if (([string]$vcs.git.sha1).ToLowerInvariant() -cne $expectedCommit -or
    -not [string]::IsNullOrEmpty([string]$vcs.path_in_vcs)) {
    throw "Clipboard-win Cargo VCS metadata must identify the pinned repository-root release commit."
}

$sourceRoot = Join-Path $OutputDirectory "clipboard-win-5.5.0-source-evidence"
$group = "clipboard-win-DoumanAsh-clipboard-win-$expectedCommit"
$records = New-Object System.Collections.Generic.List[object]

$manifestPath = Join-Path (Join-Path $sourceRoot $group) "package-source/Cargo.toml"
$manifestResult = Get-SourceFile -Repository $expectedRepository -Commit $expectedCommit -Path "Cargo.toml" -Destination $manifestPath
if ($manifestResult.ExpectedGitBlobSha1 -cne $expectedPackageBlob) { throw "Clipboard-win package manifest Git blob changed." }
$manifestText = Get-Content -LiteralPath $manifestPath -Raw
$name = Get-TomlString -Text $manifestText -Section "package" -Key "name"
$version = Get-TomlString -Text $manifestText -Section "package" -Key "version"
$license = Get-TomlString -Text $manifestText -Section "package" -Key "license"
$repository = Get-TomlString -Text $manifestText -Section "package" -Key "repository"
$include = @(Get-TomlArray -Text $manifestText -Section "package" -Key "include")
$expectedInclude = @("**/*.rs", "Cargo.toml", "README.md")
if ($name -cne "clipboard-win" -or $version -cne $expectedVersion -or $license -cne $expectedLicense -or
    $repository -cne "https://github.com/DoumanAsh/clipboard-win" -or
    ($include -join ";") -cne ($expectedInclude -join ";") -or $include -contains "LICENSE" -or
    $include -contains "LICENSE*") {
    throw "Pinned clipboard-win Cargo.toml must declare BSL-1.0 directly and exclude repository LICENSE from the package include allowlist."
}
$records.Add([pscustomobject]@{
    Project = "slint-tokio"; Package = "clipboard-win"; Version = $expectedVersion
    SourceRepository = $expectedRepository; SourceCommit = $expectedCommit; SourcePath = "Cargo.toml"
    SourceUrl = $manifestResult.RawUrl; EvidenceType = "PACKAGE_MANIFEST"
    DeclaredLicenseExpression = $license; ExpectedLicenseExpression = $expectedLicense
    RepositoryDeclaration = $repository; IncludeAllowlist = ($include -join ";")
    LicenseFileIncludedByPackage = "False"; PackageArchiveDisposition = ""; ExpectedGitBlobSha1 = $manifestResult.ExpectedGitBlobSha1
    ActualGitBlobSha1 = $manifestResult.ActualGitBlobSha1; SizeBytes = $manifestResult.SizeBytes
    Sha256 = $manifestResult.Sha256; RelativePath = "clipboard-win-5.5.0-source-evidence/$group/package-source/Cargo.toml"
})

$licensePath = Join-Path (Join-Path $sourceRoot $group) "repository-license/LICENSE"
$licenseResult = Get-SourceFile -Repository $expectedRepository -Commit $expectedCommit -Path "LICENSE" -Destination $licensePath
if ($licenseResult.ExpectedGitBlobSha1 -cne $expectedLicenseBlob) { throw "Pinned repository BSL-1.0 LICENSE Git blob changed." }
$licenseText = Get-Content -LiteralPath $licensePath -Raw
if ($licenseText -notmatch '(?is)^Boost Software License\s*-\s*Version 1\.0') { throw "Pinned repository LICENSE does not contain Boost Software License 1.0 text." }
$records.Add([pscustomobject]@{
    Project = "slint-tokio"; Package = "clipboard-win"; Version = $expectedVersion
    SourceRepository = $expectedRepository; SourceCommit = $expectedCommit; SourcePath = "LICENSE"
    SourceUrl = $licenseResult.RawUrl; EvidenceType = "REPOSITORY_LICENSE_SOURCE"
    DeclaredLicenseExpression = "BSL-1.0"; ExpectedLicenseExpression = $expectedLicense
    PackageArchiveDisposition = "LICENSE_EXCLUDED_BY_CARGO_INCLUDE_ALLOWLIST"
    ExpectedGitBlobSha1 = $licenseResult.ExpectedGitBlobSha1; ActualGitBlobSha1 = $licenseResult.ActualGitBlobSha1
    SizeBytes = $licenseResult.SizeBytes; Sha256 = $licenseResult.Sha256
    RelativePath = "clipboard-win-5.5.0-source-evidence/$group/repository-license/LICENSE"
})

$readmePath = Join-Path (Join-Path $sourceRoot $group) "readme/README.md"
$readmeResult = Get-SourceFile -Repository $expectedRepository -Commit $expectedCommit -Path "README.md" -Destination $readmePath
if ($readmeResult.ExpectedGitBlobSha1 -cne $expectedReadmeBlob) { throw "Pinned clipboard-win README Git blob changed." }
$records.Add([pscustomobject]@{
    Project = "slint-tokio"; Package = "clipboard-win"; Version = $expectedVersion
    SourceRepository = $expectedRepository; SourceCommit = $expectedCommit; SourcePath = "README.md"
    SourceUrl = $readmeResult.RawUrl; EvidenceType = "README_CONTEXT"
    DeclaredLicenseExpression = ""; ExpectedLicenseExpression = $expectedLicense
    ExpectedGitBlobSha1 = $readmeResult.ExpectedGitBlobSha1; ActualGitBlobSha1 = $readmeResult.ActualGitBlobSha1
    SizeBytes = $readmeResult.SizeBytes; Sha256 = $readmeResult.Sha256
    RelativePath = "clipboard-win-5.5.0-source-evidence/$group/readme/README.md"
})

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$recordsPath = Join-Path $OutputDirectory "clipboard-win-5.5.0-source-evidence.csv"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "clipboard-win-5.5.0-source-sha256.csv"
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $sourceRoot -File -Recurse | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 -Path $file.FullName })
}
$manifestRows.Add([pscustomobject]@{ RelativePath = "clipboard-win-5.5.0-source-evidence.csv"; SizeBytes = [int64](Get-Item -LiteralPath $recordsPath).Length; Sha256 = Get-Sha256 -Path $recordsPath })
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Verified clipboard-win 5.5.0 package manifest, BSL-1.0 repository license and README against pinned Git blobs."
Write-Host "[PASS] Verified the root LICENSE exists upstream but is excluded by the published package include allowlist."
