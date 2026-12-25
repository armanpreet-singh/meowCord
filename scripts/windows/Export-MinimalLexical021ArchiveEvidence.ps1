[CmdletBinding()]
param(
    [string]$CargoLockPath,
    [string]$RegistryCacheRoot,
    [string]$OutputDirectory,
    [string]$ExpectedChecksumForFixture
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$packageName = "minimal-lexical"
$version = "0.2.1"
$packageRoot = "minimal-lexical-0.2.1"
$repository = "https://github.com/Alexhuszagh/minimal-lexical"
$sourceRepository = "Alexhuszagh/minimal-lexical"
$license = "MIT/Apache-2.0"
$fixedChecksum = "68354c5c6bd36d73ff3feceb05efa59b6acb7626617f4962be322a825e61f79a"
$sourceCommit = "e997c46656ebe83e696b866bd954da1fa3f64eef"
$expectedChecksum = $fixedChecksum
if (-not [string]::IsNullOrWhiteSpace($ExpectedChecksumForFixture)) {
    $expectedChecksum = $ExpectedChecksumForFixture.ToLowerInvariant()
}
if ($expectedChecksum -notmatch '^[0-9a-f]{64}$') {
    throw "Expected minimal-lexical checksum must be a 64-character SHA-256 value."
}

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\")).Path
if ([string]::IsNullOrWhiteSpace($CargoLockPath)) {
    $CargoLockPath = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock"
}
if ([string]::IsNullOrWhiteSpace($RegistryCacheRoot)) {
    $cargoHome = if (-not [string]::IsNullOrWhiteSpace($env:CARGO_HOME)) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE ".cargo" }
    $RegistryCacheRoot = Join-Path $cargoHome "registry\cache"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-minimal-lexical-0.2.1-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$CargoLockPath = [System.IO.Path]::GetFullPath($CargoLockPath)
$RegistryCacheRoot = [System.IO.Path]::GetFullPath($RegistryCacheRoot)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
if (-not (Test-Path -LiteralPath $CargoLockPath -PathType Leaf)) { throw "Slint/Tokio Cargo.lock not found." }
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache not found." }
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required to inspect Cargo crate archives." }

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-TomlString([string]$Text, [string]$Key) {
    $pattern = '(?m)^\s*' + [regex]::Escape($Key) + '\s*=\s*"(?<v>[^"]*)"\s*(?:#.*)?$'
    $match = [regex]::Match($Text, $pattern)
    if ($match.Success) { return [string]$match.Groups["v"].Value }
    return ""
}
function Assert-SafeEntry([string]$Entry) {
    $normalized = $Entry.Replace("\", "/")
    if ([string]::IsNullOrWhiteSpace($normalized) -or
        $normalized.StartsWith("/") -or
        $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or
        $normalized.Contains(":") -or
        $normalized -match '[\x00-\x1f]') {
        throw "Unsafe Cargo archive entry: '$Entry'."
    }
    $trimmed = $normalized.TrimEnd("/")
    if ($trimmed -cne $packageRoot -and
        -not $trimmed.StartsWith("$packageRoot/", [System.StringComparison]::Ordinal)) {
        throw "Cargo archive entry escapes package root: '$Entry'."
    }
}

$lockText = Get-Content -LiteralPath $CargoLockPath -Raw
$blocks = [regex]::Matches($lockText, '(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]|\z)')
$lockMatches = @()
foreach ($block in $blocks) {
    $body = [string]$block.Groups["body"].Value
    $nameMatch = [regex]::Match($body, '(?m)^name\s*=\s*"(?<v>[^"]+)"\s*$')
    $versionMatch = [regex]::Match($body, '(?m)^version\s*=\s*"(?<v>[^"]+)"\s*$')
    $sourceMatch = [regex]::Match($body, '(?m)^source\s*=\s*"(?<v>[^"]+)"\s*$')
    $checksumMatch = [regex]::Match($body, '(?m)^checksum\s*=\s*"(?<v>[0-9a-fA-F]{64})"\s*$')
    if ($nameMatch.Success -and $versionMatch.Success -and
        $nameMatch.Groups["v"].Value -ceq $packageName -and
        $versionMatch.Groups["v"].Value -ceq $version -and
        $sourceMatch.Success -and
        $sourceMatch.Groups["v"].Value -ceq "registry+https://github.com/rust-lang/crates.io-index" -and
        $checksumMatch.Success) {
        $lockMatches += [pscustomobject]@{ Checksum = $checksumMatch.Groups["v"].Value.ToLowerInvariant() }
    }
}
if ($lockMatches.Count -ne 1) {
    throw "Expected exactly one locked minimal-lexical 0.2.1 crates.io row; found $($lockMatches.Count)."
}
if ($lockMatches[0].Checksum -cne $expectedChecksum) {
    throw "minimal-lexical Cargo.lock checksum mismatch. Expected $expectedChecksum; found $($lockMatches[0].Checksum)."
}

$archiveName = "$packageName-$version.crate"
$cachedArchives = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
if ($cachedArchives.Count -eq 0) { throw "Missing $archiveName. Run cargo fetch --locked first." }
$sourceArchive = $null
foreach ($file in $cachedArchives) {
    if ((Get-Sha256 $file.FullName) -ceq $expectedChecksum) {
        $sourceArchive = $file
        break
    }
}
if ($null -eq $sourceArchive) { throw "No cached minimal-lexical archive matches Cargo.lock checksum." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveDirectory = Join-Path $OutputDirectory "crate-archives"
$treeRoot = Join-Path $OutputDirectory "package-tree"
$licenseRoot = Join-Path $OutputDirectory "license-files"
New-Item -ItemType Directory -Path $archiveDirectory,$treeRoot,$licenseRoot -Force | Out-Null
$savedArchive = Join-Path $archiveDirectory $archiveName
Copy-Item -LiteralPath $sourceArchive.FullName -Destination $savedArchive -Force

$listing = @(& $tar.Source -tzf $savedArchive 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list minimal-lexical archive." }
$duplicates = @($listing | Group-Object { $_.Replace("\", "/").TrimEnd("/") } | Where-Object Count -gt 1)
if ($duplicates.Count -gt 0) { throw "minimal-lexical archive contains duplicate member paths." }
foreach ($entry in $listing) { Assert-SafeEntry ([string]$entry) }

$verbose = @(& $tar.Source -tvzf $savedArchive 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect minimal-lexical archive member types." }
foreach ($entry in $verbose) {
    if ($entry.Length -gt 0 -and $entry[0] -notin @("-", "d")) {
        throw "Non-regular minimal-lexical archive member: $entry"
    }
}
& $tar.Source -xzf $savedArchive -C $treeRoot | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Could not extract minimal-lexical archive." }
$packageDirectory = Join-Path $treeRoot $packageRoot
if (-not (Test-Path -LiteralPath $packageDirectory -PathType Container)) { throw "Expected minimal-lexical package root is missing." }
$reparseEntries = @(Get-ChildItem -LiteralPath $packageDirectory -Force -Recurse | Where-Object {
    ($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0
})
if ($reparseEntries.Count -gt 0) { throw "minimal-lexical archive contains reparse-point entries." }

$manifestPath = Join-Path $packageDirectory "Cargo.toml"
if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw "Required minimal-lexical package Cargo.toml is missing." }
$manifestText = Get-Content -LiteralPath $manifestPath -Raw
if ((Get-TomlString $manifestText "name") -cne $packageName -or
    (Get-TomlString $manifestText "version") -cne $version -or
    (Get-TomlString $manifestText "license") -cne $license -or
    (Get-TomlString $manifestText "repository") -cne $repository) {
    throw "Published minimal-lexical Cargo.toml identity, repository or raw license metadata mismatch."
}
$originalManifestPath = Join-Path $packageDirectory "Cargo.toml.orig"
if (Test-Path -LiteralPath $originalManifestPath -PathType Leaf) {
    $originalManifestText = Get-Content -LiteralPath $originalManifestPath -Raw
    if ((Get-TomlString $originalManifestText "name") -cne $packageName -or
        (Get-TomlString $originalManifestText "version") -cne $version -or
        (Get-TomlString $originalManifestText "license") -cne $license -or
        (Get-TomlString $originalManifestText "repository") -cne $repository) {
        throw "Published minimal-lexical Cargo.toml.orig identity, repository or raw license metadata mismatch."
    }
}

$vcsPath = Join-Path $packageDirectory ".cargo_vcs_info.json"
$vcsMetadataPresent = Test-Path -LiteralPath $vcsPath -PathType Leaf
$vcsCommit = ""
$vcsPackagePath = ""
if ($vcsMetadataPresent) {
    $vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
    $vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
    if ($vcsCommit -cne $sourceCommit) {
        throw "Published minimal-lexical Cargo VCS commit does not match upstream tag v0.2.1 ($sourceCommit). Found '$vcsCommit'."
    }
    if ($null -ne $vcs.PSObject.Properties["path_in_vcs"]) {
        $vcsPackagePath = [string]$vcs.PSObject.Properties["path_in_vcs"].Value
    }
    $vcsPackagePath = $vcsPackagePath.Replace("\", "/").Trim("/")
    if ($vcsPackagePath -cne "") { throw "Expected minimal-lexical package at upstream repository root; found '$vcsPackagePath'." }
}

foreach ($required in @("LICENSE-APACHE","LICENSE-MIT","LICENSE.md","README.md","src/lib.rs")) {
    if (-not (Test-Path -LiteralPath (Join-Path $packageDirectory $required) -PathType Leaf)) {
        throw "Required published minimal-lexical file missing: $required"
    }
}
$licenseMd = Get-Content -LiteralPath (Join-Path $packageDirectory "LICENSE.md") -Raw
if ($licenseMd -notmatch 'src/bellerophon\.rs' -or
    $licenseMd -notmatch '3-clause BSD license' -or
    $licenseMd -notmatch 'The Go Authors' -or
    $licenseMd -notmatch 'extfloat\.go') {
    throw "Published LICENSE.md is missing the expected scoped Go-derived BSD 3-Clause notice."
}

$packageRows = [System.Collections.Generic.List[object]]::new()
$candidatePaths = [System.Collections.Generic.List[string]]::new()
$expectedCandidates = @("LICENSE-APACHE","LICENSE-MIT","LICENSE.md")
foreach ($file in @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force)) {
    $relative = $file.FullName.Substring($packageDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $leaf = [System.IO.Path]::GetFileName($relative)
    $role = "PUBLISHED_SOURCE_OR_PACKAGE_CONTEXT"
    if ($relative -in @("Cargo.lock",".cargo_vcs_info.json","Cargo.toml")) {
        $role = "GENERATED_CARGO_PACKAGE_METADATA"
    }
    elseif ($relative -ceq "Cargo.toml.orig") {
        $role = "ORIGINAL_PUBLISHED_MANIFEST"
    }
    if ($leaf -match '^(?i:LICENSE|COPYING|NOTICE|COPYRIGHT|AUTHORS)([-_.].*)?$') {
        $candidatePaths.Add($relative)
        $licensePath = Join-Path $licenseRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        New-Item -ItemType Directory -Path (Split-Path -Parent $licensePath) -Force | Out-Null
        Copy-Item -LiteralPath $file.FullName -Destination $licensePath -Force
        if ($leaf -ceq "LICENSE.md") { $role = "PACKAGE_LICENSE_AND_THIRD_PARTY_NOTICE_CONTEXT" }
        else { $role = "PACKAGE_LICENSE_TEXT_CANDIDATE" }
    }
    $packageRows.Add([pscustomobject]@{
        Package = $packageName
        Version = $version
        RelativePath = $relative
        Role = $role
        SizeBytes = [int64]$file.Length
        Sha256 = Get-Sha256 $file.FullName
    })
}
$candidateSet = @($candidatePaths | Sort-Object)
if ($candidateSet.Count -ne 3 -or ($candidateSet -join ";") -cne ($expectedCandidates -join ";")) {
    throw "Expected exactly LICENSE-APACHE, LICENSE-MIT and LICENSE.md candidates; found: $($candidateSet -join ', ')."
}
$packageRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "minimal-lexical-package-files.csv") -NoTypeInformation -Encoding UTF8

$lockRow = [pscustomobject]@{
    Project = "slint-tokio"
    CargoLockPath = $CargoLockPath
    Package = $packageName
    Version = $version
    CargoLockSha256 = $lockMatches[0].Checksum
    ArchiveChecksumMatchesCargoLock = "True"
}
$lockRow | Export-Csv -LiteralPath (Join-Path $OutputDirectory "minimal-lexical-lock-verification.csv") -NoTypeInformation -Encoding UTF8
$archiveRow = [pscustomobject]@{
    Project = "slint-tokio"
    Package = $packageName
    Version = $version
    RegistryArchive = $archiveName
    CargoLockSha256 = $expectedChecksum
    ArchiveSha256 = Get-Sha256 $savedArchive
    ArchiveSizeBytes = [int64](Get-Item -LiteralPath $savedArchive).Length
    ArchiveChecksumMatchesCargoLock = "True"
    LicenseExpressionOriginal = $license
    LicenseExpressionInterpretation = "UNRESOLVED_LEGACY_SLASH"
    Repository = $repository
    SourceRepository = $sourceRepository
    ReleaseTag = "v0.2.1"
    ReleaseTagCommit = $sourceCommit
    CargoVcsMetadataPresent = $vcsMetadataPresent.ToString()
    VcsCommit = $vcsCommit
    VcsPathInRepository = $vcsPackagePath
    ArchiveMemberCount = $packageRows.Count
    LicenseNoticeCandidateCount = $candidateSet.Count
    LicenseNoticeCandidatePaths = ($candidateSet -join ";")
    BuildScriptPresent = (Test-Path -LiteralPath (Join-Path $packageDirectory "build.rs") -PathType Leaf).ToString()
    LicenseMdIncludesThirdPartyBsd3Notice = "True"
    ThirdPartyComponentMentioned = "src/bellerophon.rs"
    ThirdPartyOrigin = "golang/go@b10849fbb97a2244c086991b4623ae9f32c212d0/src/strconv/extfloat.go"
    ThirdPartyLicenseNotice = "BSD 3-Clause text reproduced in LICENSE.md"
}
$archiveRow | Export-Csv -LiteralPath (Join-Path $OutputDirectory "minimal-lexical-crate-archive.csv") -NoTypeInformation -Encoding UTF8

$summary = @(
    "# minimal-lexical 0.2.1 Archive Evidence",
    "",
    "- Exact crates.io archive SHA-256: $($archiveRow.ArchiveSha256)",
    "- Archive size: $($archiveRow.ArchiveSizeBytes) bytes",
    "- Slint/Tokio Cargo.lock checksum: $expectedChecksum; archive match: True",
    "- Original Cargo license value: $license",
    "- Interpretation: unresolved legacy slash; no SPDX operator inferred",
    "- Upstream repository: $repository",
    "- Release tag: v0.2.1 at $sourceCommit",
    "- Cargo VCS metadata present: $vcsMetadataPresent; embedded commit: $vcsCommit",
    "- Archive member count: $($packageRows.Count)",
    "- Package-local candidate files: $($candidateSet -join ', ')",
    "- LICENSE.md includes a scoped BSD 3-Clause notice for src/bellerophon.rs / Go strconv extfloat.go.",
    "- That third-party notice is recorded separately and is not a package-wide license conclusion.",
    "- Build script present: $($archiveRow.BuildScriptPresent)"
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "minimal-lexical-crate-archive-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] Exact minimal-lexical 0.2.1 archive matches the Slint/Tokio Cargo.lock checksum."
Write-Host "[PASS] Published manifest and all three package-local license/context candidates were captured."
Write-Host "[PASS] LICENSE.md scoped Go-derived BSD 3-Clause notice was detected without changing the raw Cargo license expression."
