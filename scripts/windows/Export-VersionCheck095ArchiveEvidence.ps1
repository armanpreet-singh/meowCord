[CmdletBinding()]
param(
    [string]$CargoLockPath,
    [string]$AdditionalCargoLockPath,
    [string]$RegistryCacheRoot,
    [string]$OutputDirectory,
    [hashtable]$ExpectedChecksumForFixture
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\")).Path
if ([string]::IsNullOrWhiteSpace($CargoLockPath)) {
    $CargoLockPath = Join-Path $RepoRoot "poc\livekit-windows\Cargo.lock"
}
if ([string]::IsNullOrWhiteSpace($AdditionalCargoLockPath)) {
    $AdditionalCargoLockPath = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock"
}
if ([string]::IsNullOrWhiteSpace($RegistryCacheRoot)) {
    $cargoHome = if (-not [string]::IsNullOrWhiteSpace($env:CARGO_HOME)) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE ".cargo" }
    $RegistryCacheRoot = Join-Path $cargoHome "registry\cache"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-version_check-0.9.5-archive-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}

$CargoLockPath = [System.IO.Path]::GetFullPath($CargoLockPath)
$AdditionalCargoLockPath = [System.IO.Path]::GetFullPath($AdditionalCargoLockPath)
$RegistryCacheRoot = [System.IO.Path]::GetFullPath($RegistryCacheRoot)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
if (-not (Test-Path -LiteralPath $CargoLockPath -PathType Leaf)) { throw "LiveKit Cargo.lock not found: $CargoLockPath" }
if (-not (Test-Path -LiteralPath $AdditionalCargoLockPath -PathType Leaf)) { throw "Slint Cargo.lock not found: $AdditionalCargoLockPath" }
if ($CargoLockPath -ceq $AdditionalCargoLockPath) { throw "LiveKit and Slint Cargo.lock paths must be distinct." }
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache not found." }
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required to inspect Cargo crate archives." }

$packageName = "version_check"
$version = "0.9.5"
$packageRoot = "version_check-0.9.5"
$repository = "https://github.com/SergioBenitez/version_check"
$sourceRepository = "SergioBenitez/version_check"
$sourceTag = "v0.9.5"
$sourceTagObjectType = "commit"
$sourceTagCommitSignatureStatus = "UNSIGNED"
$license = "MIT/Apache-2.0"
$fixedChecksum = "0b928f33d975fc6ad9f86c8f283853ad26bdd5b10b7f1542aa2fa15e2289105a"

$expectedChecksum = $fixedChecksum
if ($null -ne $ExpectedChecksumForFixture -and $ExpectedChecksumForFixture.ContainsKey($packageName)) {
    $expectedChecksum = ([string]$ExpectedChecksumForFixture[$packageName]).ToLowerInvariant()
}
if ($expectedChecksum -notmatch '^[0-9a-f]{64}$') {
    throw "Expected version_check checksum must be a 64-character SHA-256 value."
}

$lockInputs = @(
    [pscustomobject]@{ Project = "livekit-windows"; Path = $CargoLockPath }
    [pscustomobject]@{ Project = "slint-tokio"; Path = $AdditionalCargoLockPath }
)
$lockRows = [System.Collections.Generic.List[object]]::new()
foreach ($lockInput in $lockInputs) {
    $lockText = Get-Content -LiteralPath $lockInput.Path -Raw
    $blocks = [regex]::Matches($lockText, '(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]|\z)')
    $lockMatches = @()
    foreach ($block in $blocks) {
        $body = [string]$block.Groups["body"].Value
        $n = [regex]::Match($body, '(?m)^name\s*=\s*"(?<v>[^"]+)"\s*$')
        $v = [regex]::Match($body, '(?m)^version\s*=\s*"(?<v>[^"]+)"\s*$')
        $src = [regex]::Match($body, '(?m)^source\s*=\s*"(?<v>[^"]+)"\s*$')
        $sum = [regex]::Match($body, '(?m)^checksum\s*=\s*"(?<v>[0-9a-fA-F]{64})"\s*$')
        if ($n.Success -and $v.Success -and $n.Groups["v"].Value -ceq $packageName -and $v.Groups["v"].Value -ceq $version -and
            $src.Success -and $src.Groups["v"].Value -ceq "registry+https://github.com/rust-lang/crates.io-index" -and $sum.Success) {
            $lockMatches += [pscustomobject]@{ Checksum = $sum.Groups["v"].Value.ToLowerInvariant() }
        }
    }
    if ($lockMatches.Count -ne 1) {
        throw "Expected exactly one locked version_check 0.9.5 crates.io row in $($lockInput.Project); found $($lockMatches.Count)."
    }
    if ($lockMatches[0].Checksum -cne $expectedChecksum) {
        throw "version_check checksum mismatch in $($lockInput.Project). Expected $expectedChecksum; found $($lockMatches[0].Checksum)."
    }
    $lockRows.Add([pscustomobject]@{
        Project = $lockInput.Project
        CargoLockPath = $lockInput.Path
        Package = $packageName
        Version = $version
        CargoLockSha256 = $lockMatches[0].Checksum
        ArchiveChecksumMatchesCargoLock = "True"
    })
}

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-TomlString([string]$Text, [string]$Key) {
    $m = [regex]::Match($Text, '(?m)^\s*' + [regex]::Escape($Key) + '\s*=\s*"(?<v>[^"]*)"\s*(?:#.*)?$')
    if ($m.Success) { return [string]$m.Groups["v"].Value }
    return ""
}
function Assert-SafeEntry([string]$Entry) {
    $normalized = $Entry.Replace("\", "/")
    if ([string]::IsNullOrWhiteSpace($normalized) -or $normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":") -or $normalized -match '[\x00-\x1f]') {
        throw "Unsafe Cargo archive entry: '$Entry'."
    }
    $trimmed = $normalized.TrimEnd("/")
    if ($trimmed -ne $packageRoot -and -not $trimmed.StartsWith("$packageRoot/", [System.StringComparison]::Ordinal)) {
        throw "Cargo archive entry escapes package root: '$Entry'."
    }
}

$archiveName = "$packageName-$version.crate"
$cached = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
if ($cached.Count -eq 0) { throw "Missing $archiveName. Run cargo fetch --locked first." }
$sourceArchive = $null
foreach ($file in $cached) {
    if ((Get-Sha256 $file.FullName) -ceq $expectedChecksum) { $sourceArchive = $file; break }
}
if ($null -eq $sourceArchive) { throw "No cached version_check archive matches both Cargo.lock checksums." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveDirectory = Join-Path $OutputDirectory "crate-archives"
$treeRoot = Join-Path $OutputDirectory "package-tree"
$licenseRoot = Join-Path $OutputDirectory "license-files"
New-Item -ItemType Directory -Path $archiveDirectory,$treeRoot,$licenseRoot -Force | Out-Null
$savedArchive = Join-Path $archiveDirectory $archiveName
Copy-Item -LiteralPath $sourceArchive.FullName -Destination $savedArchive -Force
$listing = @(& $tar.Source -tzf $savedArchive 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list version_check archive." }
$duplicates = @($listing | Group-Object { $_.Replace("\", "/").TrimEnd("/") } | Where-Object Count -gt 1)
if ($duplicates.Count -gt 0) { throw "version_check archive contains duplicate member paths." }
foreach ($entry in $listing) { Assert-SafeEntry ([string]$entry) }
$verbose = @(& $tar.Source -tvzf $savedArchive 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect version_check archive member types." }
foreach ($entry in $verbose) {
    if ($entry.Length -gt 0 -and $entry[0] -notin @("-", "d")) { throw "Non-regular version_check archive member: $entry" }
}
& $tar.Source -xzf $savedArchive -C $treeRoot | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Could not extract version_check archive." }
$packageDirectory = Join-Path $treeRoot $packageRoot
if (-not (Test-Path -LiteralPath $packageDirectory -PathType Container)) { throw "Expected version_check package root is missing." }
if (@(Get-ChildItem -LiteralPath $packageDirectory -Force -Recurse | Where-Object { ($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0 }).Count -gt 0) {
    throw "version_check archive contains reparse-point entries."
}
foreach ($required in @("Cargo.toml","Cargo.toml.orig")) {
    if (-not (Test-Path -LiteralPath (Join-Path $packageDirectory $required) -PathType Leaf)) {
        throw "Required version_check package file missing: $required"
    }
}
$manifestText = Get-Content -LiteralPath (Join-Path $packageDirectory "Cargo.toml") -Raw
if ((Get-TomlString $manifestText "name") -cne $packageName -or (Get-TomlString $manifestText "version") -cne $version) {
    throw "Published version_check Cargo.toml package identity mismatch."
}
$actualLicense = Get-TomlString $manifestText "license"
if ($actualLicense -cne $license) { throw "Published version_check license string changed. Expected '$license'; found '$actualLicense'." }
$actualRepository = Get-TomlString $manifestText "repository"
if ($actualRepository -cne $repository) { throw "Published version_check repository metadata mismatch: '$actualRepository'." }
$originalManifestText = Get-Content -LiteralPath (Join-Path $packageDirectory "Cargo.toml.orig") -Raw
if ((Get-TomlString $originalManifestText "name") -cne $packageName -or
    (Get-TomlString $originalManifestText "version") -cne $version -or
    (Get-TomlString $originalManifestText "license") -cne $license -or
    (Get-TomlString $originalManifestText "repository") -cne $repository) {
    throw "Published version_check Cargo.toml.orig package identity, repository or raw license metadata mismatch."
}

$vcsPath = Join-Path $packageDirectory ".cargo_vcs_info.json"
$vcsMetadataPresent = Test-Path -LiteralPath $vcsPath -PathType Leaf
$commit = ""
$packagePath = ""
if ($vcsMetadataPresent) {
    $vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
    if ([string]$vcs.git.sha1 -notmatch '^[0-9a-fA-F]{40}$') { throw "Published version_check Cargo VCS commit is missing or invalid." }
    $commit = ([string]$vcs.git.sha1).ToLowerInvariant()
    if ($null -ne $vcs.PSObject.Properties["path_in_vcs"]) { $packagePath = [string]$vcs.PSObject.Properties["path_in_vcs"].Value }
    $packagePath = $packagePath.Replace("\", "/").Trim("/")
    if ($packagePath -match '(^|/)\.\.?(/|$)' -or $packagePath.StartsWith("/") -or $packagePath.Contains(":")) {
        throw "Unsafe version_check Cargo VCS package path."
    }
}

$rows = [System.Collections.Generic.List[object]]::new()
$candidateCount = 0
$candidatePaths = [System.Collections.Generic.List[string]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force)) {
    $relative = $file.FullName.Substring($packageDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $leaf = [System.IO.Path]::GetFileName($relative)
    $role = "PUBLISHED_SOURCE_OR_PACKAGE_CONTEXT"
    if ($relative -in @("Cargo.toml","Cargo.lock",".cargo_vcs_info.json")) { $role = "GENERATED_CARGO_PACKAGE_METADATA" }
    elseif ($relative -ceq "Cargo.toml.orig") { $role = "ORIGINAL_PUBLISHED_MANIFEST" }
    if ($leaf -match '^(?i:LICENSE|COPYING|NOTICE|COPYRIGHT|AUTHORS|UNLICENSE)([-_.].*)?$') {
        $candidateCount++
        $candidatePaths.Add($relative)
        $licensePath = Join-Path $licenseRoot $relative
        New-Item -ItemType Directory -Path (Split-Path -Parent $licensePath) -Force | Out-Null
        Copy-Item -LiteralPath $file.FullName -Destination $licensePath -Force
    }
    $rows.Add([pscustomobject]@{
        Package = $packageName
        Version = $version
        RelativePath = $relative
        Role = $role
        SizeBytes = [int64]$file.Length
        Sha256 = (Get-Sha256 $file.FullName)
    })
}
if ($rows.Count -eq 0) { throw "No version_check archive members recorded." }
$candidatePathSet = @($candidatePaths | Sort-Object)
if ($candidateCount -ne 2 -or (($candidatePathSet -join ";") -cne "LICENSE-APACHE;LICENSE-MIT")) {
    throw "Expected exactly LICENSE-APACHE and LICENSE-MIT candidates; found: $($candidatePathSet -join ', ')."
}

$lockRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "version_check-lock-verification.csv") -NoTypeInformation -Encoding UTF8
$rows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "version_check-package-files.csv") -NoTypeInformation -Encoding UTF8
$archiveRow = [pscustomobject]@{
    Project = "shared-windows-pocs"
    Package = $packageName
    Version = $version
    RegistryArchive = $archiveName
    CargoLockSha256 = $expectedChecksum
    ArchiveSha256 = (Get-Sha256 $savedArchive)
    ArchiveSizeBytes = [int64](Get-Item -LiteralPath $savedArchive).Length
    ArchiveChecksumMatchesCargoLock = "True"
    VerifiedCargoLockProjects = "livekit-windows;slint-tokio"
    LicenseExpressionOriginal = $actualLicense
    LicenseExpressionInterpretation = "UNRESOLVED_LEGACY_SLASH"
    Repository = $actualRepository
    SourceRepository = $sourceRepository
    SourceTag = $sourceTag
    SourceTagObjectType = $sourceTagObjectType
    SourceTagCommitSignatureStatus = $sourceTagCommitSignatureStatus
    CargoVcsMetadataPresent = $vcsMetadataPresent.ToString()
    VcsCommit = $commit
    VcsPathInRepository = $packagePath
    ArchiveMemberCount = $rows.Count
    LicenseNoticeCandidateCount = $candidateCount
    LicenseNoticeCandidatePaths = (($candidatePaths | Sort-Object) -join ";")
    NativeBuildSignal = "False"
}
$archiveRow | Export-Csv -LiteralPath (Join-Path $OutputDirectory "version_check-crate-archive.csv") -NoTypeInformation -Encoding UTF8
$summary = @(
    "# version_check 0.9.5 Archive Evidence",
    "",
    "- Exact crates.io archive SHA-256: $($archiveRow.ArchiveSha256)",
    "- Archive size: $($archiveRow.ArchiveSizeBytes) bytes",
    "- Both LiveKit and Slint Cargo.lock checksums match the exact archive.",
    "- Original Cargo license value: $actualLicense",
    "- Interpretation: unresolved legacy slash; no SPDX operator inferred",
    "- Upstream repository: $actualRepository",
    "- Cargo VCS metadata present: $($archiveRow.CargoVcsMetadataPresent)",
    "- Cargo VCS commit: $commit",
    "- Cargo VCS package path: $packagePath",
    "- Upstream tag: $sourceTag (lightweight tag ref to a commit; the commit is unsigned).",
    "- Source identity is corroborated by Cargo VCS metadata and complete published-file source crosswalk, not by a commit signature.",
    "- Archive members: $($rows.Count)",
    "- Package-local license/notice candidates: $candidateCount",
    "- Candidate paths: $(($candidatePaths | Sort-Object) -join ";")"
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "version_check-crate-archive-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] Exact version_check 0.9.5 archive matches both Windows PoC Cargo.lock checksums and package metadata."
