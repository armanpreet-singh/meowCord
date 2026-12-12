[CmdletBinding()]
param(
    [string]$LiveKitCargoLockPath,
    [string]$SlintCargoLockPath,
    [string]$RegistryCacheRoot,
    [string]$OutputDirectory
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if ([string]::IsNullOrWhiteSpace($LiveKitCargoLockPath)) { $LiveKitCargoLockPath = Join-Path $RepoRoot "poc\livekit-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($SlintCargoLockPath)) { $SlintCargoLockPath = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($RegistryCacheRoot)) {
    $cargoHome = if (-not [string]::IsNullOrWhiteSpace($env:CARGO_HOME)) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE ".cargo" }
    $RegistryCacheRoot = Join-Path $cargoHome "registry\cache"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-rspolib-012-crate-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$LiveKitCargoLockPath = [System.IO.Path]::GetFullPath($LiveKitCargoLockPath)
$SlintCargoLockPath = [System.IO.Path]::GetFullPath($SlintCargoLockPath)
$RegistryCacheRoot = [System.IO.Path]::GetFullPath($RegistryCacheRoot)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
foreach ($path in @($LiveKitCargoLockPath, $SlintCargoLockPath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Cargo.lock not found: $path" }
}
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache not found: $RegistryCacheRoot" }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required to inspect the published rspolib .crate archive." }

$expected = [pscustomobject]@{
    Project = "slint-tokio"
    Name = "rspolib"
    Version = "0.1.2"
    Checksum = "4fda9a7796aff63a7b1b39ccc93fffaaf65e20042984b4843041a49ca4677535"
    License = "MIT"
    RepositoryUrl = "https://github.com/mondeja/rspolib"
    SourceRepository = "mondeja/rspolib"
    PackageRoot = "rspolib-0.1.2"
}
function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-LockRows([string]$Path, [string]$Project) {
    $text = Get-Content -LiteralPath $Path -Raw
    $blocks = [regex]::Matches($text, '(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]\s*|\z)')
    $rows = [System.Collections.Generic.List[object]]::new()
    foreach ($block in $blocks) {
        $body = [string]$block.Groups["body"].Value
        $n = [regex]::Match($body, '(?m)^name\s*=\s*"(?<v>[^"]+)"\s*$')
        $v = [regex]::Match($body, '(?m)^version\s*=\s*"(?<v>[^"]+)"\s*$')
        $source = [regex]::Match($body, '(?m)^source\s*=\s*"(?<v>[^"]+)"\s*$')
        $checksum = [regex]::Match($body, '(?m)^checksum\s*=\s*"(?<v>[0-9a-fA-F]{64})"\s*$')
        if ($n.Success -and $v.Success) {
            $rows.Add([pscustomobject]@{
                Project = $Project
                Name = $n.Groups["v"].Value
                Version = $v.Groups["v"].Value
                Source = if ($source.Success) { $source.Groups["v"].Value } else { "" }
                Checksum = if ($checksum.Success) { $checksum.Groups["v"].Value.ToLowerInvariant() } else { "" }
            })
        }
    }
    return $rows.ToArray()
}
function Get-TomlString([string]$Text, [string]$Key) {
    $pattern = "(?m)^\s*$([regex]::Escape($Key))\s*=\s*""(?<v>[^""]*)""\s*(?:#.*)?$"
    $match = [regex]::Match($Text, $pattern)
    if ($match.Success) { return [string]$match.Groups["v"].Value }
    return ""
}
function Assert-SafeEntry([string]$Entry, [string]$Root) {
    $path = $Entry.Replace("\", "/")
    if ($path.StartsWith("/") -or $path -match '^[A-Za-z]:' -or $path -match '(^|/)\.\.?(/|$)' -or $path.Contains(":")) {
        throw "Unsafe path in Cargo archive: $Entry"
    }
    if ($path.TrimEnd("/") -ne $Root -and -not $path.StartsWith("$Root/", [System.StringComparison]::Ordinal)) {
        throw "Cargo archive entry is outside expected package root: $Entry"
    }
}
function Add-FileRecord([System.Collections.Generic.List[object]]$Rows, [string]$Type, [string]$Relative, [string]$Path) {
    $item = Get-Item -LiteralPath $Path
    $Rows.Add([pscustomobject]@{
        Project = $expected.Project
        Package = $expected.Name
        Version = $expected.Version
        EvidenceType = $Type
        RelativePath = $Relative
        SizeBytes = [int64]$item.Length
        Sha256 = Get-Sha256 $Path
    })
}

$allLocks = @(
    Get-LockRows -Path $LiveKitCargoLockPath -Project "livekit-windows"
    Get-LockRows -Path $SlintCargoLockPath -Project "slint-tokio"
)
$lockMatches = @($allLocks | Where-Object {
    $_.Name -ceq $expected.Name -and $_.Version -ceq $expected.Version -and
    $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
})
if ($lockMatches.Count -ne 1 -or $lockMatches[0].Project -cne "slint-tokio" -or $lockMatches[0].Checksum -cne $expected.Checksum) {
    throw "Expected one unique Slint rspolib 0.1.2 row with checksum $($expected.Checksum)."
}
if (@($allLocks | Where-Object { $_.Project -eq "livekit-windows" -and $_.Name -ceq "rspolib" -and $_.Version -ceq "0.1.2" }).Count -ne 0) {
    throw "rspolib 0.1.2 unexpectedly appears in the LiveKit lockfile."
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveName = "rspolib-0.1.2.crate"
$cached = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
if ($cached.Count -eq 0) { throw "Missing Cargo archive $archiveName. Run cargo fetch --locked first." }
$archive = $null
foreach ($candidate in $cached) {
    if ((Get-Sha256 $candidate.FullName) -ceq $expected.Checksum) { $archive = $candidate; break }
}
if ($null -eq $archive) { throw "No cached rspolib 0.1.2 archive matches the Slint Cargo.lock checksum." }

$listing = @(& $tarCommand.Source -tzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list rspolib 0.1.2 archive entries." }
foreach ($entry in $listing) { Assert-SafeEntry -Entry ([string]$entry) -Root $expected.PackageRoot }
$verbose = @(& $tarCommand.Source -tvzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect rspolib archive entry types." }
foreach ($entry in $verbose) {
    if ($entry.Length -gt 0 -and $entry[0] -notin @("-", "d")) {
        throw "Non-regular archive member in rspolib 0.1.2: $entry"
    }
}

$treeRoot = Join-Path $OutputDirectory "package-tree"
New-Item -ItemType Directory -Path $treeRoot -Force | Out-Null
& $tarCommand.Source -xzf $archive.FullName -C $treeRoot | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Could not extract rspolib 0.1.2 archive." }
$packageDirectory = Join-Path $treeRoot $expected.PackageRoot
if (-not (Test-Path -LiteralPath $packageDirectory -PathType Container)) { throw "Expected archive package root $($expected.PackageRoot) is missing." }
if (@(Get-ChildItem -LiteralPath $packageDirectory -Force -Recurse | Where-Object { ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0 }).Count -gt 0) {
    throw "Extracted rspolib archive contains a reparse-point entry."
}

$manifestPath = Join-Path $packageDirectory "Cargo.toml"
$originalManifestPath = Join-Path $packageDirectory "Cargo.toml.orig"
$vcsPath = Join-Path $packageDirectory ".cargo_vcs_info.json"
$buildPath = Join-Path $packageDirectory "build.rs"
$libPath = Join-Path (Join-Path $packageDirectory "src") "lib.rs"
foreach ($required in @($manifestPath, $originalManifestPath, $vcsPath, $buildPath, $libPath)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required published rspolib package file is missing: $required"
    }
}
$manifest = Get-Content -LiteralPath $manifestPath -Raw
$originalManifest = Get-Content -LiteralPath $originalManifestPath -Raw
foreach ($candidateManifest in @($manifest, $originalManifest)) {
    if ((Get-TomlString $candidateManifest "name") -cne "rspolib" -or
        (Get-TomlString $candidateManifest "version") -cne "0.1.2" -or
        (Get-TomlString $candidateManifest "license") -cne "MIT" -or
        (Get-TomlString $candidateManifest "repository") -cne $expected.RepositoryUrl) {
        throw "Published rspolib manifest identity, version, MIT declaration or repository mismatch."
    }
}
$licenseFileDeclared = Get-TomlString $originalManifest "license-file"
$readmePath = Get-TomlString $originalManifest "readme"
if ([string]::IsNullOrWhiteSpace($readmePath)) { throw "Published Cargo.toml.orig does not identify its original README input." }

$vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
$commit = ([string]$vcs.git.sha1).ToLowerInvariant()
if ($commit -notmatch '^[0-9a-f]{40}$') { throw "Published rspolib Cargo VCS commit is missing or malformed." }
$vcsPathProperty = $vcs.PSObject.Properties["path_in_vcs"]
$vcsPathValue = if ($null -ne $vcsPathProperty) { ([string]$vcsPathProperty.Value).Trim().Trim("/") } else { "" }
if ($null -eq $vcsPathProperty -or [string]::IsNullOrWhiteSpace($vcsPathValue)) {
    throw "Published rspolib Cargo VCS metadata does not record a workspace package path; do not infer it from the default branch."
}
if ($vcsPathValue.StartsWith("/") -or $vcsPathValue -match '(^|/)\.\.?(/|$)' -or $vcsPathValue.Contains(":")) {
    throw "Published rspolib path_in_vcs is not a safe relative repository path: $vcsPathValue"
}
$pathStatus = "PRESENT"

$buildText = Get-Content -LiteralPath $buildPath -Raw
$requiredBuildSignals = @("OUT_DIR", "poparser-transitions.rs", "cargo:rerun-if-changed=build.rs")
foreach ($signal in $requiredBuildSignals) {
    if (-not $buildText.Contains($signal)) { throw "rspolib build.rs no longer contains expected pure-Rust code-generation signal: $signal" }
}
$nativeBuildPatterns = @('pkg_config::', 'cc::Build', 'bindgen', 'cargo:rustc-link', 'rustc-link-lib')
$nativeBuildMatches = @($nativeBuildPatterns | Where-Object { $buildText -match $_ })
if ($nativeBuildMatches.Count -gt 0) { throw "rspolib build.rs now contains an unclassified native build/link signal: $($nativeBuildMatches -join ', ')." }
$buildClassification = "PURE_RUST_CODE_GENERATION"
$nativeLinkSignal = "False"

$archiveCopy = Join-Path (Join-Path $OutputDirectory "crate-archives") $archiveName
New-Item -ItemType Directory -Path (Split-Path -Parent $archiveCopy) -Force | Out-Null
Copy-Item -LiteralPath $archive.FullName -Destination $archiveCopy -Force
$vcsCopy = Join-Path (Join-Path $OutputDirectory "vcs-provenance") "rspolib-0.1.2-cargo-vcs-info.json"
New-Item -ItemType Directory -Path (Split-Path -Parent $vcsCopy) -Force | Out-Null
Copy-Item -LiteralPath $vcsPath -Destination $vcsCopy -Force

$candidatePattern = '^(?i:LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE|AUTHORS?)(?:[-_.](?i:MIT|APACHE|BSD|GPL(?:V?2|V?3)?|LGPL(?:V?2|V?3)?|MPL|LESSER|LIB|THIRD[-_]PARTY|3RD[-_]PARTY|SPDX|TXT|MD|RST|HTML))?(?i:\.(?:txt|md|rst|html|spdx))?$'
$candidates = @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force | Where-Object { $_.Name -match $candidatePattern } | Sort-Object FullName)
$candidatePaths = @($candidates | ForEach-Object {
    $_.FullName.Substring($packageDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
})
$packageFiles = [System.Collections.Generic.List[object]]::new()
$evidenceFiles = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($packageDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $role = if ($relative -eq "Cargo.toml") { "CARGO_MANIFEST_NORMALIZED" } elseif ($relative -eq "Cargo.toml.orig") { "CARGO_MANIFEST_ORIGINAL" } elseif ($relative -eq ".cargo_vcs_info.json") { "CARGO_VCS_METADATA" } else { "UPSTREAM_SOURCE_FILE" }
    $item = Get-Item -LiteralPath $file.FullName
    $packageFiles.Add([pscustomobject]@{
        Project = $expected.Project; Package = $expected.Name; Version = $expected.Version
        ArchiveRelativePath = $relative; UpstreamRepository = $expected.SourceRepository
        UpstreamCommit = $commit; UpstreamPackagePath = $vcsPathValue
        Role = $role; SizeBytes = [int64]$item.Length; Sha256 = Get-Sha256 $file.FullName
    })
}
foreach ($candidate in $candidates) {
    $relative = $candidate.FullName.Substring($packageDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    Add-FileRecord $evidenceFiles "LICENSE_OR_NOTICE_FILE" "package-tree/$($expected.PackageRoot)/$relative" $candidate.FullName
}
Add-FileRecord $evidenceFiles "PUBLISHED_CRATE_ARCHIVE" "crate-archives/$archiveName" $archiveCopy
Add-FileRecord $evidenceFiles "PUBLISHED_PACKAGE_MANIFEST" "package-tree/$($expected.PackageRoot)/Cargo.toml" $manifestPath
Add-FileRecord $evidenceFiles "PUBLISHED_ORIGINAL_CARGO_MANIFEST" "package-tree/$($expected.PackageRoot)/Cargo.toml.orig" $originalManifestPath
Add-FileRecord $evidenceFiles "PUBLISHED_CARGO_VCS_PROVENANCE" "vcs-provenance/rspolib-0.1.2-cargo-vcs-info.json" $vcsCopy
Add-FileRecord $evidenceFiles "PUBLISHED_BUILD_SCRIPT" "package-tree/$($expected.PackageRoot)/build.rs" $buildPath
Add-FileRecord $evidenceFiles "PUBLISHED_LIBRARY_SOURCE" "package-tree/$($expected.PackageRoot)/src/lib.rs" $libPath

$archiveRow = [pscustomobject]@{
    Project = $expected.Project; Package = $expected.Name; Version = $expected.Version
    CargoLockChecksumSha256 = $expected.Checksum; ArchiveSha256 = Get-Sha256 $archive.FullName
    ArchiveSizeBytes = [int64](Get-Item -LiteralPath $archive.FullName).Length
    ArchiveChecksumMatchesCargoLock = "True"; ProjectLockfileCount = 1
    NormalizedManifestLicense = Get-TomlString $manifest "license"
    ExpectedLicenseExpression = $expected.License; RepositoryUrl = Get-TomlString $manifest "repository"
    SourceRepository = $expected.SourceRepository; VcsCommit = $commit
    VcsPathInRepository = $vcsPathValue; VcsPathMetadataStatus = $pathStatus
    ReadmePathInManifest = $readmePath; LicenseFileDeclared = $licenseFileDeclared
    CandidateLicenseNoticeFileCount = $candidates.Count; CandidatePaths = ($candidatePaths -join "; ")
    CustomBuildSignal = "YES"; BuildScriptPresent = "True"
    BuildScriptClassification = $buildClassification; NativeLinkSignalPresent = $nativeLinkSignal
    BuildScriptSha256 = Get-Sha256 $buildPath
    PackageFileCount = $packageFiles.Count; ArchiveEntryCount = $listing.Count
}
$crosswalkRow = [pscustomobject]@{
    Project = $expected.Project; Package = $expected.Name; Version = $expected.Version
    CargoLockChecksumSha256 = $expected.Checksum; LicenseExpression = $expected.License
    SourceRepository = $expected.SourceRepository; VcsCommit = $commit
    VcsPathInRepository = $vcsPathValue; VcsPathMetadataStatus = $pathStatus
    ReadmePathInManifest = $readmePath; LicenseFileDeclared = $licenseFileDeclared
    BuildScriptClassification = $buildClassification; NativeLinkSignalPresent = $nativeLinkSignal
}
$archiveRow | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rspolib-crate-archive.csv") -NoTypeInformation -Encoding UTF8
$crosswalkRow | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rspolib-project-lock-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$evidenceFiles | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rspolib-crate-evidence-files.csv") -NoTypeInformation -Encoding UTF8
$packageFiles | Export-Csv -LiteralPath (Join-Path $OutputDirectory "rspolib-package-files.csv") -NoTypeInformation -Encoding UTF8
$summary = @(
    "# P0.76 rspolib 0.1.2 Published Archive Evidence", "",
    "- One unique Slint Cargo.lock row matched the published crate SHA-256.",
    "- LiveKit Cargo.lock rows for rspolib 0.1.2: zero.",
    "- Published Cargo VCS commit and path_in_vcs are read from the exact archive, not guessed from master or a tag.",
    "- Normalized published manifest declares MIT and the expected mondeja/rspolib repository.",
    "- Published build.rs generates parser transition code in OUT_DIR; no pkg-config, cc, bindgen or rustc-link directive was found.",
    "- Package-local license/notice candidates: $($candidates.Count).",
    "- Exact Cargo VCS commit: $commit; package path: $vcsPathValue.",
    "",
    "The Cargo build-script signal is recorded separately from native linking. The P0.17 row remains OPEN; no legal clearance is inferred."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "rspolib-crate-archive-summary.md") -Value $summary -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "rspolib-crate-evidence-sha256.csv"
$manifestRows = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Exact rspolib 0.1.2 archive matches one Slint Cargo.lock checksum."
Write-Host "[PASS] Published Cargo VCS commit and package path are captured from .cargo_vcs_info.json."
Write-Host "[PASS] Published MIT manifest, README input, build script and package-local notice candidates are captured."
Write-Host "[PASS] Pure-Rust build-script code generation is distinguished from native linking."
Write-Host "[PASS] P0.17 rspolib review row remains OPEN; no legal conclusion is inferred."
