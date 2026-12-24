[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputDirectory,[string]$ExpectedChecksumForFixture)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\")).Path
if ([string]::IsNullOrWhiteSpace($CargoLockPath)) { $CargoLockPath = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($RegistryCacheRoot)) {
    $cargoHome = if (-not [string]::IsNullOrWhiteSpace($env:CARGO_HOME)) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE ".cargo" }
    $RegistryCacheRoot = Join-Path $cargoHome "registry\cache"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) { $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-filetime-0.2.30-archive-" + (Get-Date -Format "yyyyMMdd-HHmmss")) }
$CargoLockPath = [System.IO.Path]::GetFullPath($CargoLockPath)
$RegistryCacheRoot = [System.IO.Path]::GetFullPath($RegistryCacheRoot)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
if (-not (Test-Path -LiteralPath $CargoLockPath -PathType Leaf)) { throw "Slint/Tokio Cargo.lock not found." }
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache not found." }
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required to inspect Cargo crate archives." }

$packageName = "filetime"
$version = "0.2.30"
$packageRoot = "filetime-0.2.30"
$repository = "https://github.com/alexcrichton/filetime"
$sourceRepository = "alexcrichton/filetime"
$license = "MIT/Apache-2.0"
$fixedChecksum = "e1255e7a9f1902190d4c10a75f2f7f495d3d3ce13e9ba26e6c48683a0f4dbed7"
$sourceCommit = "13bf4e976d2488444a9c0245fe05bf177126cb28"
$expectedChecksum = $fixedChecksum
if (-not [string]::IsNullOrWhiteSpace($ExpectedChecksumForFixture)) { $expectedChecksum = $ExpectedChecksumForFixture.ToLowerInvariant() }
if ($expectedChecksum -notmatch '^[0-9a-f]{64}$') { throw "Expected filetime checksum must be a 64-character SHA-256 value." }

$lockText = Get-Content -LiteralPath $CargoLockPath -Raw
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
if ($lockMatches.Count -ne 1) { throw "Expected exactly one locked filetime 0.2.30 crates.io row; found $($lockMatches.Count)." }
if ($lockMatches[0].Checksum -cne $expectedChecksum) { throw "filetime checksum mismatch. Expected $expectedChecksum; found $($lockMatches[0].Checksum)." }

function Get-Sha256([string]$Path) { return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function Get-TomlString([string]$Text,[string]$Key) {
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
    if ($trimmed -ne $packageRoot -and -not $trimmed.StartsWith("$packageRoot/",[System.StringComparison]::Ordinal)) {
        throw "Cargo archive entry escapes package root: '$Entry'."
    }
}
$archiveName = "$packageName-$version.crate"
$cached = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse -ErrorAction Stop)
if ($cached.Count -eq 0) { throw "Missing $archiveName. Run cargo fetch --locked first." }
$sourceArchive = $null
foreach ($file in $cached) { if ((Get-Sha256 $file.FullName) -ceq $expectedChecksum) { $sourceArchive = $file; break } }
if ($null -eq $sourceArchive) { throw "No cached filetime archive matches Cargo.lock checksum." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveDirectory = Join-Path $OutputDirectory "crate-archives"
$treeRoot = Join-Path $OutputDirectory "package-tree"
$licenseRoot = Join-Path $OutputDirectory "license-files"
$contextRoot = Join-Path $OutputDirectory "build-script"
New-Item -ItemType Directory -Path $archiveDirectory,$treeRoot,$licenseRoot,$contextRoot -Force | Out-Null
$savedArchive = Join-Path $archiveDirectory $archiveName
Copy-Item -LiteralPath $sourceArchive.FullName -Destination $savedArchive -Force
$listing = @(& $tar.Source -tzf $savedArchive 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list filetime archive." }
$duplicates = @($listing | Group-Object { $_.Replace("\","/").TrimEnd("/") } | Where-Object Count -gt 1)
if ($duplicates.Count -gt 0) { throw "filetime archive contains duplicate member paths." }
foreach ($entry in $listing) { Assert-SafeEntry ([string]$entry) }
$verbose = @(& $tar.Source -tvzf $savedArchive 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect filetime archive member types." }
foreach ($entry in $verbose) { if ($entry.Length -gt 0 -and $entry[0] -notin @("-","d")) { throw "Non-regular filetime archive member: $entry" } }
& $tar.Source -xzf $savedArchive -C $treeRoot | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Could not extract filetime archive." }
$packageDirectory = Join-Path $treeRoot $packageRoot
if (-not (Test-Path -LiteralPath $packageDirectory -PathType Container)) { throw "Expected filetime package root is missing." }
if (@(Get-ChildItem -LiteralPath $packageDirectory -Force -Recurse | Where-Object { ($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0 }).Count -gt 0) {
    throw "filetime archive contains reparse-point entries."
}
foreach ($required in @("Cargo.toml","Cargo.toml.orig",".cargo_vcs_info.json","README.md","build.rs","LICENSE-APACHE","LICENSE-MIT")) {
    if (-not (Test-Path -LiteralPath (Join-Path $packageDirectory $required) -PathType Leaf)) { throw "Required filetime package file missing: $required" }
}
$manifestText = Get-Content -LiteralPath (Join-Path $packageDirectory "Cargo.toml") -Raw
if ((Get-TomlString $manifestText "name") -cne $packageName -or (Get-TomlString $manifestText "version") -cne $version -or
    (Get-TomlString $manifestText "license") -cne $license -or (Get-TomlString $manifestText "repository") -cne $repository) {
    throw "Published filetime Cargo.toml package identity, repository or raw license metadata mismatch."
}
$originalManifestText = Get-Content -LiteralPath (Join-Path $packageDirectory "Cargo.toml.orig") -Raw
if ((Get-TomlString $originalManifestText "name") -cne $packageName -or (Get-TomlString $originalManifestText "version") -cne $version -or
    (Get-TomlString $originalManifestText "license") -cne $license -or (Get-TomlString $originalManifestText "repository") -cne $repository) {
    throw "Published filetime Cargo.toml.orig package identity, repository or raw license metadata mismatch."
}
$vcs = Get-Content -LiteralPath (Join-Path $packageDirectory ".cargo_vcs_info.json") -Raw | ConvertFrom-Json
if ([string]$vcs.git.sha1 -cne $sourceCommit) { throw "Published filetime Cargo VCS commit does not match the pinned 0.2.30 release tag." }
$packagePath = ""
if ($null -ne $vcs.PSObject.Properties["path_in_vcs"]) { $packagePath = [string]$vcs.PSObject.Properties["path_in_vcs"].Value }
if ($packagePath -cne "") { throw "filetime package is expected at upstream repository root; found path_in_vcs '$packagePath'." }

$buildScriptPath = Join-Path $packageDirectory "build.rs"
$buildScriptText = Get-Content -LiteralPath $buildScriptPath -Raw
if ($buildScriptText -notmatch 'rustc_minor_version' -or $buildScriptText -notmatch 'arg\("--version"\)' -or
    $buildScriptText -notmatch 'cargo:rustc-cfg=rust_199') { throw "filetime build.rs does not match the pinned Rust-version cfg probe." }
if ($buildScriptText -match 'cargo:rustc-link-(lib|search)|cc::Build|cmake::Config') {
    throw "filetime build.rs contains an unexpected native-link or native-build directive."
}
Copy-Item -LiteralPath $buildScriptPath -Destination (Join-Path $contextRoot "build.rs") -Force

$rows = [System.Collections.Generic.List[object]]::new()
$candidatePaths = [System.Collections.Generic.List[string]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force)) {
    $relative = $file.FullName.Substring($packageDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $role = "PUBLISHED_SOURCE_OR_PACKAGE_CONTEXT"
    if ($relative -in @("Cargo.toml","Cargo.lock",".cargo_vcs_info.json")) { $role = "GENERATED_CARGO_PACKAGE_METADATA" }
    elseif ($relative -ceq "Cargo.toml.orig") { $role = "ORIGINAL_PUBLISHED_MANIFEST" }
    elseif ($relative -ceq "build.rs") { $role = "CUSTOM_BUILD_SCRIPT_SOURCE" }
    if ($relative -in @("LICENSE-APACHE","LICENSE-MIT")) {
        $role = "PACKAGE_LICENSE_TEXT"
        $candidatePaths.Add($relative)
        Copy-Item -LiteralPath $file.FullName -Destination (Join-Path $licenseRoot $relative) -Force
    }
    $rows.Add([pscustomobject]@{ Package=$packageName; Version=$version; RelativePath=$relative; Role=$role; SizeBytes=[int64]$file.Length; Sha256=(Get-Sha256 $file.FullName) })
}
$candidateSet = @($candidatePaths | Sort-Object)
if ($candidateSet.Count -ne 2 -or ($candidateSet -join ";") -cne "LICENSE-APACHE;LICENSE-MIT") { throw "Expected exactly LICENSE-APACHE and LICENSE-MIT candidates; found: $($candidateSet -join ', ')." }
$buildRows = @($rows | Where-Object { $_.RelativePath -ceq "build.rs" -and $_.Role -ceq "CUSTOM_BUILD_SCRIPT_SOURCE" })
if ($buildRows.Count -ne 1) { throw "Expected exactly one published filetime build.rs source file." }

$lockRow = [pscustomobject]@{ Project="slint-tokio"; CargoLockPath=$CargoLockPath; Package=$packageName; Version=$version; CargoLockSha256=$lockMatches[0].Checksum; ArchiveChecksumMatchesCargoLock="True" }
$lockRow | Export-Csv -LiteralPath (Join-Path $OutputDirectory "filetime-lock-verification.csv") -NoTypeInformation -Encoding UTF8
$rows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "filetime-package-files.csv") -NoTypeInformation -Encoding UTF8
$archiveRow = [pscustomobject]@{
    Project="slint-tokio"; Package=$packageName; Version=$version; RegistryArchive=$archiveName
    CargoLockSha256=$expectedChecksum; ArchiveSha256=(Get-Sha256 $savedArchive); ArchiveSizeBytes=[int64](Get-Item -LiteralPath $savedArchive).Length
    ArchiveChecksumMatchesCargoLock="True"; VerifiedCargoLockProjects="slint-tokio"
    LicenseExpressionOriginal=$license; LicenseExpressionInterpretation="UNRESOLVED_LEGACY_SLASH"
    Repository=$repository; SourceRepository=$sourceRepository; CargoVcsMetadataPresent="True"
    VcsCommit=[string]$vcs.git.sha1; VcsPathInRepository=$packagePath; ArchiveMemberCount=$rows.Count
    LicenseNoticeCandidateCount=$candidateSet.Count; LicenseNoticeCandidatePaths=($candidateSet -join ";")
    BuildScriptPresent="True"; BuildScriptSha256=$buildRows[0].Sha256
    BuildScriptRustcVersionProbe="True"; BuildScriptCfgDirective="cargo:rustc-cfg=rust_199"
    BuildScriptNativeLinkDirectiveObserved="False"
}
$archiveRow | Export-Csv -LiteralPath (Join-Path $OutputDirectory "filetime-crate-archive.csv") -NoTypeInformation -Encoding UTF8
$buildAnalysis = [pscustomobject]@{
    Package=$packageName; Version=$version; SourceFile="build.rs"; SourceSha256=$buildRows[0].Sha256
    RustcVersionProbe="True"; EmitsCfgRust199="True"; CargoLinkLibDirective="False"; CargoLinkSearchDirective="False"
    CcBuildUsage="False"; CmakeUsage="False"; Conclusion="NO_NATIVE_LINK_DIRECTIVE_OBSERVED_IN_FILETIME_BUILD_RS"
    Boundary="Static build-script inspection only; not a complete transitive native-link or final-binary audit."
}
$buildAnalysis | Export-Csv -LiteralPath (Join-Path $OutputDirectory "filetime-build-script-analysis.csv") -NoTypeInformation -Encoding UTF8
$summary = @(
    "# filetime 0.2.30 Archive Evidence","",
    "- Exact crates.io archive SHA-256: $($archiveRow.ArchiveSha256)",
    "- Archive size: $($archiveRow.ArchiveSizeBytes) bytes",
    "- Slint/Tokio Cargo.lock checksum matches the exact published archive.",
    "- Original Cargo license value: $license",
    "- Interpretation: unresolved legacy slash; no SPDX operator inferred",
    "- Upstream repository: $repository",
    "- Cargo VCS commit: $($archiveRow.VcsCommit)",
    "- Cargo VCS package path: repository root",
    "- Archive members: $($rows.Count)",
    "- Package-local license candidates: LICENSE-APACHE;LICENSE-MIT",
    "- Published build.rs captured and classified as custom-build source.",
    "- build.rs probes rustc version and emits rust_199 cfg; no native link directive was observed in this file."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "filetime-crate-archive-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] Exact filetime 0.2.30 archive matches the Slint/Tokio Cargo.lock checksum and package metadata."
Write-Host "[PASS] Cargo VCS metadata matches the pinned 0.2.30 release commit; both package-local license candidates were captured."
Write-Host "[PASS] build.rs Rust-version cfg probe verified; no native link directive was observed in build.rs."
