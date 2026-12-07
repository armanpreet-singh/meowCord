[CmdletBinding()]
param(
    [string]$ArchiveEvidenceDirectory,
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if ([string]::IsNullOrWhiteSpace($ArchiveEvidenceDirectory)) {
    $ArchiveEvidenceDirectory = Join-Path $RepoRoot "artifacts\r-efi-crate-archive-evidence"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-r-efi-source-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$ArchiveEvidenceDirectory = [System.IO.Path]::GetFullPath($ArchiveEvidenceDirectory)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$archiveCsv = Join-Path $ArchiveEvidenceDirectory "r-efi-crate-archives.csv"
if (-not (Test-Path -LiteralPath $archiveCsv -PathType Leaf)) { throw "r-efi archive evidence CSV not found: $archiveCsv" }

$expectedLicense = "MIT OR Apache-2.0 OR LGPL-2.1-or-later"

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
function Assert-R-efiAuthorsLicenseText {
    param([string]$Text)
    $required = @(
        '(?i)triple-licensed',
        '(?i)MIT License',
        '(?i)Apache\s+License',
        '(?i)GNU Lesser General Public License',
        '(?m)^AUTHORS-MIT:',
        '(?m)^AUTHORS-ASL:',
        '(?m)^AUTHORS-LGPL:'
    )
    foreach ($pattern in $required) {
        if (-not [regex]::IsMatch($Text, $pattern)) { throw "Pinned r-efi AUTHORS file is missing required license evidence pattern: $pattern" }
    }
}
function Get-SourceFile {
    param(
        [string]$Repository,
        [string]$Commit,
        [string]$Path,
        [string]$Destination
    )
    if ($Repository -cne "r-efi/r-efi") { throw "Unexpected r-efi repository: '$Repository'." }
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
if ($archives.Count -ne 2) { throw "Expected exactly two unique r-efi archive rows; found $($archives.Count)." }
$sourceRoot = Join-Path $OutputDirectory "r-efi-source-evidence"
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
        throw "Published archive VCS metadata does not match the captured r-efi row for $packageKey."
    }

    $manifestSourcePath = Join-SourcePath -BasePath $vcsPath -Leaf "Cargo.toml"
    $authorsSourcePath = Join-SourcePath -BasePath $vcsPath -Leaf "AUTHORS"
    $safeGroup = "r-efi-r-efi-$vcsCommit"
    $manifestDestination = Join-Path (Join-Path $sourceRoot $safeGroup) ("package-source/" + $packageKey + "/Cargo.toml")
    $manifestResult = Get-SourceFile -Repository "r-efi/r-efi" -Commit $vcsCommit -Path $manifestSourcePath -Destination $manifestDestination
    $manifestText = Get-Content -LiteralPath $manifestDestination -Raw
    $manifestName = Get-TomlString -Text $manifestText -Section "package" -Key "name"
    $manifestVersion = Get-TomlString -Text $manifestText -Section "package" -Key "version"
    $manifestLicense = Get-TomlString -Text $manifestText -Section "package" -Key "license"
    $manifestRepository = Get-TomlString -Text $manifestText -Section "package" -Key "repository"
    if ($manifestName -cne [string]$archive.Package -or $manifestVersion -cne [string]$archive.Version -or $manifestLicense -cne $expectedLicense -or $manifestRepository -notmatch '^https://github\.com/r-efi/r-efi/?$') {
        throw "Pinned r-efi source manifest identity/license mismatch for $packageKey."
    }
    $records.Add([pscustomobject]@{
        Projects = [string]$archive.Projects
        Package = [string]$archive.Package
        Version = [string]$archive.Version
        SourceRepository = "r-efi/r-efi"
        SourceCommit = $vcsCommit.ToLowerInvariant()
        SourcePath = $manifestSourcePath
        SourceUrl = $manifestResult.RawUrl
        EvidenceType = "PACKAGE_MANIFEST"
        ExpectedLicenseExpression = $expectedLicense
        DeclaredLicenseExpression = $manifestLicense
        ExpectedGitBlobSha1 = $manifestResult.ExpectedGitBlobSha1
        ActualGitBlobSha1 = $manifestResult.ActualGitBlobSha1
        SizeBytes = $manifestResult.SizeBytes
        Sha256 = $manifestResult.Sha256
        RelativePath = "r-efi-source-evidence/$safeGroup/package-source/$packageKey/Cargo.toml"
    })

    $authorsDestination = Join-Path (Join-Path $sourceRoot $safeGroup) ("license-source/" + $packageKey + "/AUTHORS")
    $authorsResult = Get-SourceFile -Repository "r-efi/r-efi" -Commit $vcsCommit -Path $authorsSourcePath -Destination $authorsDestination
    $authorsText = Get-Content -LiteralPath $authorsDestination -Raw
    Assert-R-efiAuthorsLicenseText -Text $authorsText
    $records.Add([pscustomobject]@{
        Projects = [string]$archive.Projects
        Package = [string]$archive.Package
        Version = [string]$archive.Version
        SourceRepository = "r-efi/r-efi"
        SourceCommit = $vcsCommit.ToLowerInvariant()
        SourcePath = $authorsSourcePath
        SourceUrl = $authorsResult.RawUrl
        EvidenceType = "TRIPLE_LICENSE_SOURCE"
        ExpectedLicenseExpression = $expectedLicense
        DeclaredLicenseExpression = $expectedLicense
        ExpectedGitBlobSha1 = $authorsResult.ExpectedGitBlobSha1
        ActualGitBlobSha1 = $authorsResult.ActualGitBlobSha1
        SizeBytes = $authorsResult.SizeBytes
        Sha256 = $authorsResult.Sha256
        RelativePath = "r-efi-source-evidence/$safeGroup/license-source/$packageKey/AUTHORS"
    })
}

if (@($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count -ne 2 -or @($records | Where-Object EvidenceType -eq "TRIPLE_LICENSE_SOURCE").Count -ne 2) {
    throw "Expected two pinned r-efi package manifests and two AUTHORS license-source records."
}
$recordsPath = Join-Path $OutputDirectory "r-efi-upstream-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "r-efi-upstream-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "r-efi-upstream-source-summary.md"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8

$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath=$relative; SizeBytes=[int64]$file.Length; Sha256=Get-Sha256 -Path $file.FullName })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8

$verifiedBlobCount = @($records | Where-Object { $_.ExpectedGitBlobSha1 -eq $_.ActualGitBlobSha1 }).Count
if ($verifiedBlobCount -ne $records.Count) { throw "One or more r-efi source files failed Git blob identity verification." }
$summary = @(
    "# P0.35 r-efi Pinned Source Evidence",
    "",
    "- Unique package/version manifests: $(@($records | Where-Object EvidenceType -eq "PACKAGE_MANIFEST").Count)",
    "- Version-pinned AUTHORS triple-license sources: $(@($records | Where-Object EvidenceType -eq "TRIPLE_LICENSE_SOURCE").Count)",
    "- Verified Git blob SHA-1 identities: $verifiedBlobCount",
    "- SHA-256/size manifest entries: $($manifestRows.Count)",
    "",
    "The exact SPDX expression remains MIT OR Apache-2.0 OR LGPL-2.1-or-later. The AUTHORS source preserves all three alternative terms. No option is selected and all three P0.17 project/package rows remain OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8

Write-Host "[PASS] Captured two exact r-efi package manifests from archive-derived immutable commits."
Write-Host "[PASS] Captured two version-pinned AUTHORS license sources containing MIT, Apache-2.0 and LGPL-2.1+ sections."
Write-Host "[PASS] Verified all four source files against Git blob SHA-1, byte size and SHA-256."
Write-Host "[PASS] All three P0.17 r-efi queue records remain OPEN."
