[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputDirectory,[hashtable]$ExpectedChecksumForFixture)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$RepoRoot=(Resolve-Path (Join-Path $PSScriptRoot "..\..\")).Path
if ([string]::IsNullOrWhiteSpace($CargoLockPath)) { $CargoLockPath=Join-Path $RepoRoot "poc\livekit-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($RegistryCacheRoot)) {
    $cargoHome=if (-not [string]::IsNullOrWhiteSpace($env:CARGO_HOME)) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE ".cargo" }
    $RegistryCacheRoot=Join-Path $cargoHome "registry\cache"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) { $OutputDirectory=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-serde_urlencoded-0.7.1-archive-"+(Get-Date -Format "yyyyMMdd-HHmmss")) }
$CargoLockPath=[System.IO.Path]::GetFullPath($CargoLockPath)
$RegistryCacheRoot=[System.IO.Path]::GetFullPath($RegistryCacheRoot)
$OutputDirectory=[System.IO.Path]::GetFullPath($OutputDirectory)
if (-not (Test-Path -LiteralPath $CargoLockPath -PathType Leaf)) { throw "LiveKit Cargo.lock not found: $CargoLockPath" }
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache not found: $RegistryCacheRoot" }
$tar=Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required to inspect Cargo crate archives." }

$packageName="serde_urlencoded"
$version="0.7.1"
$packageRoot="serde_urlencoded-0.7.1"
$repository="https://github.com/nox/serde_urlencoded"
$license="MIT/Apache-2.0"
$fixedChecksum="d3491c14715ca2294c4d6a88f15e84739788c1d030eed8c110436aafdaa2f3fd"
$expectedChecksum=$fixedChecksum
if ($null -ne $ExpectedChecksumForFixture -and $ExpectedChecksumForFixture.ContainsKey($packageName)) {
    $expectedChecksum=([string]$ExpectedChecksumForFixture[$packageName]).ToLowerInvariant()
}
if ($expectedChecksum -notmatch '^[0-9a-f]{64}$') { throw "Expected serde_urlencoded checksum must be a 64-character SHA-256 value." }

function Get-Sha256([string]$Path) { return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function Get-TomlString([string]$Text,[string]$Key) {
    $m=[regex]::Match($Text,'(?m)^\s*'+[regex]::Escape($Key)+'\s*=\s*"(?<v>[^"]*)"\s*(?:#.*)?$')
    if ($m.Success) { return [string]$m.Groups["v"].Value }
    return ""
}
function Assert-SafeEntry([string]$Entry) {
    $normalized=$Entry.Replace("\","/")
    if ([string]::IsNullOrWhiteSpace($normalized) -or $normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":") -or $normalized -match '[\x00-\x1f]') {
        throw "Unsafe Cargo archive entry: '$Entry'."
    }
    $trimmed=$normalized.TrimEnd("/")
    if ($trimmed -ne $packageRoot -and -not $trimmed.StartsWith("$packageRoot/",[System.StringComparison]::Ordinal)) {
        throw "Cargo archive entry escapes package root: '$Entry'."
    }
}

$lockText=Get-Content -LiteralPath $CargoLockPath -Raw
$blocks=[regex]::Matches($lockText,'(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]|\z)')
$lockMatches=@()
foreach ($block in $blocks) {
    $body=[string]$block.Groups["body"].Value
    $n=[regex]::Match($body,'(?m)^name\s*=\s*"(?<v>[^"]+)"\s*$')
    $v=[regex]::Match($body,'(?m)^version\s*=\s*"(?<v>[^"]+)"\s*$')
    $src=[regex]::Match($body,'(?m)^source\s*=\s*"(?<v>[^"]+)"\s*$')
    $sum=[regex]::Match($body,'(?m)^checksum\s*=\s*"(?<v>[0-9a-fA-F]{64})"\s*$')
    if ($n.Success -and $v.Success -and $n.Groups["v"].Value -ceq $packageName -and $v.Groups["v"].Value -ceq $version -and
        $src.Success -and $src.Groups["v"].Value -ceq "registry+https://github.com/rust-lang/crates.io-index" -and $sum.Success) {
        $lockMatches += [pscustomobject]@{Checksum=$sum.Groups["v"].Value.ToLowerInvariant()}
    }
}
if ($lockMatches.Count -ne 1) { throw "Expected exactly one locked serde_urlencoded 0.7.1 crates.io row in LiveKit; found $($lockMatches.Count)." }
if ($lockMatches[0].Checksum -cne $expectedChecksum) { throw "serde_urlencoded Cargo.lock checksum mismatch. Expected $expectedChecksum; found $($lockMatches[0].Checksum)." }

$archiveName="$packageName-$version.crate"
$cached=@(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
if ($cached.Count -eq 0) { throw "Missing $archiveName. Run cargo fetch --locked first." }
$sourceArchive=$null
foreach ($file in $cached) { if ((Get-Sha256 $file.FullName) -ceq $expectedChecksum) { $sourceArchive=$file; break } }
if ($null -eq $sourceArchive) { throw "No cached serde_urlencoded archive matches the LiveKit Cargo.lock checksum." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveDirectory=Join-Path $OutputDirectory "crate-archives"
$treeRoot=Join-Path $OutputDirectory "package-tree"
$licenseRoot=Join-Path $OutputDirectory "license-files"
New-Item -ItemType Directory -Path $archiveDirectory,$treeRoot,$licenseRoot -Force | Out-Null
$savedArchive=Join-Path $archiveDirectory $archiveName
Copy-Item -LiteralPath $sourceArchive.FullName -Destination $savedArchive -Force
$listing=@(& $tar.Source -tzf $savedArchive 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list serde_urlencoded archive." }
$duplicates=@($listing | Group-Object { $_.Replace("\","/").TrimEnd("/") } | Where-Object Count -gt 1)
if ($duplicates.Count -gt 0) { throw "serde_urlencoded archive contains duplicate member paths." }
foreach ($entry in $listing) { Assert-SafeEntry ([string]$entry) }
$verbose=@(& $tar.Source -tvzf $savedArchive 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect serde_urlencoded archive member types." }
foreach ($entry in $verbose) { if ($entry.Length -gt 0 -and $entry[0] -notin @("-","d")) { throw "Non-regular serde_urlencoded archive member: $entry" } }
& $tar.Source -xzf $savedArchive -C $treeRoot | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Could not extract serde_urlencoded archive." }
$packageDirectory=Join-Path $treeRoot $packageRoot
if (-not (Test-Path -LiteralPath $packageDirectory -PathType Container)) { throw "Expected serde_urlencoded package root is missing." }
if (@(Get-ChildItem -LiteralPath $packageDirectory -Force -Recurse | Where-Object { ($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0 }).Count -gt 0) { throw "serde_urlencoded archive contains reparse-point entries." }
foreach ($required in @("Cargo.toml","Cargo.toml.orig",".cargo_vcs_info.json")) {
    if (-not (Test-Path -LiteralPath (Join-Path $packageDirectory $required) -PathType Leaf)) { throw "Required serde_urlencoded package file missing: $required" }
}

$manifestText=Get-Content -LiteralPath (Join-Path $packageDirectory "Cargo.toml") -Raw
if ((Get-TomlString $manifestText "name") -cne $packageName -or (Get-TomlString $manifestText "version") -cne $version -or
    (Get-TomlString $manifestText "license") -cne $license -or (Get-TomlString $manifestText "repository") -cne $repository) {
    throw "Published serde_urlencoded Cargo.toml identity, repository or raw license metadata mismatch."
}
$originalManifestText=Get-Content -LiteralPath (Join-Path $packageDirectory "Cargo.toml.orig") -Raw
if ((Get-TomlString $originalManifestText "name") -cne $packageName -or (Get-TomlString $originalManifestText "version") -cne $version -or
    (Get-TomlString $originalManifestText "license") -cne $license -or (Get-TomlString $originalManifestText "repository") -cne $repository) {
    throw "Published serde_urlencoded Cargo.toml.orig identity, repository or raw license metadata mismatch."
}
$vcs=Get-Content -LiteralPath (Join-Path $packageDirectory ".cargo_vcs_info.json") -Raw | ConvertFrom-Json
if ([string]$vcs.git.sha1 -notmatch '^[0-9a-fA-F]{40}$') { throw "Published serde_urlencoded Cargo VCS commit is missing or invalid." }
$commit=([string]$vcs.git.sha1).ToLowerInvariant()
$packagePath=""
if ($null -ne $vcs.PSObject.Properties["path_in_vcs"]) { $packagePath=[string]$vcs.PSObject.Properties["path_in_vcs"].Value }
$packagePath=$packagePath.Replace("\","/").Trim("/")
if ($packagePath -match '(^|/)\.\.?(/|$)' -or $packagePath.StartsWith("/") -or $packagePath.Contains(":")) { throw "Unsafe serde_urlencoded Cargo VCS package path." }
$sourceRepository=([uri]$repository).AbsolutePath.Trim("/") -replace '\.git$',''
if ($sourceRepository -cne "nox/serde_urlencoded") { throw "Unexpected serde_urlencoded source repository slug: $sourceRepository" }

$rows=[System.Collections.Generic.List[object]]::new()
$candidatePaths=[System.Collections.Generic.List[string]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force | Sort-Object FullName)) {
    $relative=$file.FullName.Substring($packageDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $leaf=[System.IO.Path]::GetFileName($relative)
    $role="PUBLISHED_SOURCE_OR_PACKAGE_CONTEXT"
    if ($relative -in @("Cargo.toml","Cargo.lock",".cargo_vcs_info.json")) { $role="GENERATED_CARGO_PACKAGE_METADATA" }
    elseif ($relative -ceq "Cargo.toml.orig") { $role="ORIGINAL_PUBLISHED_MANIFEST" }
    if ($leaf -match '^(?i:LICENSE|COPYING|NOTICE|COPYRIGHT|AUTHORS|UNLICENSE)([-_.].*)?$') {
        $candidatePaths.Add($relative)
        $licensePath=Join-Path $licenseRoot ($relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar))
        New-Item -ItemType Directory -Path (Split-Path -Parent $licensePath) -Force | Out-Null
        Copy-Item -LiteralPath $file.FullName -Destination $licensePath -Force
    }
    $rows.Add([pscustomobject]@{Package=$packageName;Version=$version;RelativePath=$relative;Role=$role;SizeBytes=[int64]$file.Length;Sha256=(Get-Sha256 $file.FullName)})
}
$candidatePathSet=@($candidatePaths | Sort-Object -Unique)
if ($candidatePathSet.Count -ne 2 -or (($candidatePathSet -join ";") -cne "LICENSE-APACHE;LICENSE-MIT")) {
    throw "Expected exactly LICENSE-APACHE and LICENSE-MIT candidates; found: $($candidatePathSet -join ', ')."
}
$lockRows=@([pscustomobject]@{Project="livekit-windows";CargoLockPath=$CargoLockPath;Package=$packageName;Version=$version;CargoLockSha256=$lockMatches[0].Checksum;ArchiveChecksumMatchesCargoLock="True"})
$lockRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "serde_urlencoded-lock-verification.csv") -NoTypeInformation -Encoding UTF8
$rows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "serde_urlencoded-package-files.csv") -NoTypeInformation -Encoding UTF8
$archiveRow=[pscustomobject]@{
    Project="livekit-windows";Package=$packageName;Version=$version;RegistryArchive=$archiveName
    CargoLockSha256=$expectedChecksum;ArchiveSha256=(Get-Sha256 $savedArchive);ArchiveSizeBytes=[int64](Get-Item -LiteralPath $savedArchive).Length
    ArchiveChecksumMatchesCargoLock="True";VerifiedCargoLockProject="livekit-windows"
    LicenseExpressionOriginal=$license;LicenseExpressionInterpretation="UNRESOLVED_LEGACY_SLASH"
    Repository=$repository;SourceRepository=$sourceRepository;CargoVcsMetadataPresent="True"
    VcsCommit=$commit;VcsPathInRepository=$packagePath;SourceTag="NOT_ASSERTED";SourceTagSignatureStatus="NOT_ASSESSED"
    ArchiveMemberCount=$rows.Count;LicenseNoticeCandidateCount=$candidatePathSet.Count;LicenseNoticeCandidatePaths=($candidatePathSet -join ";")
    NativeBuildSignal="False"
}
$archiveRow | Export-Csv -LiteralPath (Join-Path $OutputDirectory "serde_urlencoded-crate-archive.csv") -NoTypeInformation -Encoding UTF8
$summary=@(
    "# serde_urlencoded 0.7.1 Archive Evidence","",
    "- Exact crates.io archive SHA-256: $($archiveRow.ArchiveSha256)",
    "- Archive size: $($archiveRow.ArchiveSizeBytes) bytes",
    "- The LiveKit Windows Cargo.lock checksum matches the exact archive.",
    "- Original Cargo license value: $license",
    "- Interpretation: unresolved legacy slash; no SPDX operator inferred.",
    "- Upstream repository: $repository",
    "- Cargo VCS metadata is present and pins commit $commit.",
    "- Cargo VCS package path: $packagePath",
    "- Upstream release tag/signature status is not asserted by this capture.",
    "- Archive members: $($rows.Count)",
    "- Package-local license/notice candidates: $($candidatePathSet.Count)",
    "- Candidate paths: $($candidatePathSet -join ';')"
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "serde_urlencoded-crate-archive-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] Exact serde_urlencoded 0.7.1 archive matches the LiveKit Cargo.lock checksum and published package metadata."
