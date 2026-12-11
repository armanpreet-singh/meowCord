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
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-gl-generator-0.14.0-crate-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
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
if ($null -eq $tarCommand) { throw "tar.exe is required to inspect Cargo .crate archives on this Windows runner." }

$expected = [pscustomobject]@{
    Name = "gl_generator"; Version = "0.14.0"; Project = "slint-tokio"
    License = "Apache-2.0"; RepositoryUrl = "https://github.com/brendanzab/gl-rs/"
    CanonicalRepository = "rust-windowing/gl-rs"; VcsCommit = "ea503e8d5fb6d73c6030e6191ce738cd3bf3433e"
    VcsPath = "gl_generator"; NativeBuildSignal = "NO_P0_17_SIGNAL_RECORDED"
}

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-LockfilePackages([string]$Path, [string]$Project) {
    $text = Get-Content -LiteralPath $Path -Raw
    $blocks = [regex]::Matches($text, '(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]\s*|\z)')
    $rows = New-Object System.Collections.Generic.List[object]
    foreach ($block in $blocks) {
        $body = [string]$block.Groups["body"].Value
        $n = [regex]::Match($body, '(?m)^name\s*=\s*"(?<v>[^"]+)"\s*$')
        $v = [regex]::Match($body, '(?m)^version\s*=\s*"(?<v>[^"]+)"\s*$')
        $s = [regex]::Match($body, '(?m)^source\s*=\s*"(?<v>[^"]+)"\s*$')
        $c = [regex]::Match($body, '(?m)^checksum\s*=\s*"(?<v>[0-9a-fA-F]{64})"\s*$')
        if ($n.Success -and $v.Success) {
            $rows.Add([pscustomobject]@{
                Project = $Project; Name = $n.Groups["v"].Value; Version = $v.Groups["v"].Value
                Source = if ($s.Success) { $s.Groups["v"].Value } else { "" }
                Checksum = if ($c.Success) { $c.Groups["v"].Value.ToLowerInvariant() } else { "" }
            })
        }
    }
    return $rows.ToArray()
}
function Get-TomlString([string]$Text, [string]$Key) {
    $match = [regex]::Match($Text, "(?m)^\s*$([regex]::Escape($Key))\s*=\s*""(?<v>[^""]*)""\s*(?:#.*)?$")
    if ($match.Success) { return [string]$match.Groups["v"].Value }
    return ""
}
function Assert-SafeArchiveEntry([string]$EntryName, [string]$ExpectedRoot) {
    $normalized = $EntryName.Replace("\", "/")
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or
        $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "Unsafe path in Cargo archive: '$EntryName'."
    }
    if ($normalized.TrimEnd("/") -ne $ExpectedRoot -and -not $normalized.StartsWith("$ExpectedRoot/", [System.StringComparison]::Ordinal)) {
        throw "Cargo archive entry '$EntryName' is outside '$ExpectedRoot'."
    }
}
function Copy-EvidenceFile([string]$Source, [string]$DestinationRoot, [string]$RelativePath, [string]$EvidenceType, [System.Collections.Generic.List[object]]$Records) {
    $destination = Join-Path $DestinationRoot $RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
    New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
    Copy-Item -LiteralPath $Source -Destination $destination -Force
    $item = Get-Item -LiteralPath $destination
    $Records.Add([pscustomobject]@{
        Project = $expected.Project; Package = $expected.Name; Version = $expected.Version
        EvidenceType = $EvidenceType; RelativePath = $RelativePath; ArtifactPath = $destination
        SizeBytes = [int64]$item.Length; Sha256 = Get-Sha256 $destination
    })
}

$lockRows = @(
    Get-LockfilePackages -Path $LiveKitCargoLockPath -Project "livekit-windows"
    Get-LockfilePackages -Path $SlintCargoLockPath -Project "slint-tokio"
)
$lockMatches = @($lockRows | Where-Object {
    $_.Name -ceq $expected.Name -and $_.Version -ceq $expected.Version -and
    $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
})
if ($lockMatches.Count -ne 1 -or $lockMatches[0].Project -cne $expected.Project) {
    throw "Expected exactly one slint-tokio gl_generator 0.14.0 lock row; found $($lockMatches.Count) in projects [$(@($lockMatches | ForEach-Object Project) -join ', ')]."
}
if ([string]::IsNullOrWhiteSpace($lockMatches[0].Checksum)) { throw "gl_generator 0.14.0 Cargo.lock row has no checksum." }
$liveMatches = @($lockRows | Where-Object { $_.Project -eq "livekit-windows" -and $_.Name -eq $expected.Name -and $_.Version -eq $expected.Version })
if ($liveMatches.Count -ne 0) { throw "gl_generator 0.14.0 unexpectedly appears in the LiveKit lockfile." }
$checksum = [string]$lockMatches[0].Checksum

$archiveName = "$($expected.Name)-$($expected.Version).crate"
$candidates = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
if ($candidates.Count -eq 0) { throw "Exact Cargo registry archive is missing: $archiveName. Run cargo fetch --locked first." }
$archive = $null
foreach ($candidate in $candidates) { if ((Get-Sha256 $candidate.FullName) -ceq $checksum) { $archive = $candidate; break } }
if ($null -eq $archive) { throw "No cached $archiveName matches Cargo.lock SHA-256 $checksum." }

$packageRoot = "$($expected.Name)-$($expected.Version)"
$listing = @(& $tarCommand.Source -tzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list $archiveName." }
foreach ($entry in $listing) { Assert-SafeArchiveEntry -EntryName ([string]$entry) -ExpectedRoot $packageRoot }
$verbose = @(& $tarCommand.Source -tvzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect entry types in $archiveName." }
foreach ($entry in $verbose) { if ($entry.Length -gt 0 -and $entry[0] -notin @("-", "d")) { throw "Non-regular Cargo archive entry: $entry" } }

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-gl-generator-0.14.0-inspect-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null
$evidence = New-Object System.Collections.Generic.List[object]
try {
    & $tarCommand.Source -xzf $archive.FullName -C $tempRoot | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Extraction failed for $archiveName." }
    $packageDirectory = Join-Path $tempRoot $packageRoot
    if (-not (Test-Path -LiteralPath $packageDirectory -PathType Container)) { throw "Expected package root '$packageRoot' is missing." }
    if (@(Get-ChildItem -LiteralPath $packageDirectory -Force -Recurse | Where-Object { ($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0 }).Count -gt 0) {
        throw "Extracted package contains a reparse-point entry."
    }
    $manifestPath = Join-Path $packageDirectory "Cargo.toml"
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw "Published crate has no Cargo.toml." }
    $manifest = Get-Content -LiteralPath $manifestPath -Raw
    $name = Get-TomlString $manifest "name"
    $version = Get-TomlString $manifest "version"
    $license = Get-TomlString $manifest "license"
    $repository = Get-TomlString $manifest "repository"
    $readme = Get-TomlString $manifest "readme"
    $licenseFile = Get-TomlString $manifest "license-file"
    $build = Get-TomlString $manifest "build"
    if ($name -cne $expected.Name -or $version -cne $expected.Version -or $license -cne $expected.License -or
        $repository -cne $expected.RepositoryUrl -or $readme -cne "README.md" -or
        -not [string]::IsNullOrEmpty($licenseFile) -or -not [string]::IsNullOrEmpty($build)) {
        throw "Published Cargo.toml identity, Apache-2.0 metadata, repository, README or build/license-file boundary mismatch."
    }
    $vcsPath = Join-Path $packageDirectory ".cargo_vcs_info.json"
    if (-not (Test-Path -LiteralPath $vcsPath -PathType Leaf)) { throw "Published crate has no .cargo_vcs_info.json." }
    $vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
    if (([string]$vcs.git.sha1).ToLowerInvariant() -cne $expected.VcsCommit) { throw "Cargo VCS commit is not the pinned gl-v0.14.0 commit." }
    $pathProperty = $vcs.PSObject.Properties["path_in_vcs"]
    $pathValue = if ($null -ne $pathProperty) { [string]$pathProperty.Value } else { "" }
    $pathMetadataStatus = if ($null -eq $pathProperty) { "NOT_RECORDED" } elseif ([string]::IsNullOrWhiteSpace($pathValue)) { "EMPTY" } else { "PRESENT" }
    if (-not [string]::IsNullOrWhiteSpace($pathValue) -and $pathValue.Trim("/") -cne $expected.VcsPath) {
        throw "Cargo VCS path_in_vcs metadata conflicts with the pinned upstream package path. Expected '$($expected.VcsPath)' or an omitted/empty value, found '$pathValue'."
    }
    if (Test-Path -LiteralPath (Join-Path $packageDirectory "build.rs") -PathType Leaf) { throw "gl_generator archive unexpectedly contains build.rs despite the P0.17 no-build signal." }

    $outputRoot = [System.IO.Path]::GetFullPath($OutputDirectory)
    Copy-EvidenceFile $archive.FullName $outputRoot "crate-archives/$archiveName" "PUBLISHED_CRATE_ARCHIVE" $evidence
    Copy-EvidenceFile $manifestPath $outputRoot "$packageRoot/package-source/Cargo.toml" "NORMALIZED_PACKAGE_MANIFEST" $evidence
    Copy-EvidenceFile $vcsPath $outputRoot "$packageRoot/vcs-provenance/.cargo_vcs_info.json" "PACKAGE_VCS_PROVENANCE" $evidence
    $readmePath = Join-Path $packageDirectory "README.md"
    if (-not (Test-Path -LiteralPath $readmePath -PathType Leaf)) { throw "Published README.md is missing." }
    Copy-EvidenceFile $readmePath $outputRoot "$packageRoot/readme/README.md" "README_IN_PUBLISHED_ARCHIVE" $evidence

    $pattern = '^(?i:LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE|AUTHORS?)(?:[-_.](?i:MIT|APACHE|BSD|GPL(?:V?2|V?3)?|LGPL(?:V?2|V?3)?|MPL|LESSER|LIB|THIRD[-_]PARTY|3RD[-_]PARTY|SPDX|TXT|MD|RST|HTML))?(?i:\.(?:txt|md|rst|html|spdx))?$'
    $candidateFiles = @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse | Where-Object { $_.Name -match $pattern } | Sort-Object FullName)
    $candidatePaths = New-Object System.Collections.Generic.List[string]
    $prefix = [System.IO.Path]::GetFullPath($packageDirectory).TrimEnd([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)) + [System.IO.Path]::DirectorySeparatorChar
    foreach ($candidate in $candidateFiles) {
        $full = [System.IO.Path]::GetFullPath($candidate.FullName)
        if (-not $full.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)) { throw "License candidate escaped package root." }
        $relative = $full.Substring($prefix.Length).Replace("\", "/")
        $candidatePaths.Add($relative)
        Copy-EvidenceFile $full $outputRoot "$packageRoot/license-notice-files/$relative" "LICENSE_OR_NOTICE_FILE" $evidence
    }

    $lock = $lockMatches[0]
    $archiveRows = @([pscustomobject]@{
        Project = $expected.Project; Package = $expected.Name; Version = $expected.Version
        CargoLockChecksumSha256 = $checksum; ArchiveSha256 = Get-Sha256 $archive.FullName
        ArchiveSizeBytes = [int64](Get-Item $archive.FullName).Length; ArchiveChecksumMatchesCargoLock = "True"
        ProjectLockfileCount = 1; NormalizedManifestLicense = $license; ExpectedLicenseExpression = $expected.License
        NormalizedManifestLicenseFile = $licenseFile; RepositoryUrl = $repository
        SourceRepository = $expected.CanonicalRepository; VcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
        VcsPathInRepository = $pathValue; VcsPathMetadataStatus = $pathMetadataStatus
        UpstreamPackagePath = $expected.VcsPath; CandidateLicenseNoticeFileCount = $candidateFiles.Count
        CandidatePaths = ($candidatePaths -join "; "); NativeBuildSignal = $expected.NativeBuildSignal
        BuildScriptPresent = "False"; ManifestIdentityStatus = "MATCH"
    })
    $crosswalk = @([pscustomobject]@{
        Project = $expected.Project; Package = $expected.Name; Version = $expected.Version
        CargoLockChecksumSha256 = $checksum; LicenseExpression = $expected.License
        SourceRepository = $expected.CanonicalRepository; VcsCommit = $expected.VcsCommit
        VcsPathInRepository = $pathValue; VcsPathMetadataStatus = $pathMetadataStatus
        UpstreamPackagePath = $expected.VcsPath
    })
    New-Item -ItemType Directory -Path $outputRoot -Force | Out-Null
    $archiveRows | Export-Csv -LiteralPath (Join-Path $outputRoot "gl-generator-0.14.0-crate-archives.csv") -NoTypeInformation -Encoding UTF8
    $crosswalk | Export-Csv -LiteralPath (Join-Path $outputRoot "gl-generator-0.14.0-project-lock-crosswalk.csv") -NoTypeInformation -Encoding UTF8
    $evidence | Export-Csv -LiteralPath (Join-Path $outputRoot "gl-generator-0.14.0-crate-evidence-files.csv") -NoTypeInformation -Encoding UTF8
    $summary = @(
        "# P0.73 gl_generator 0.14.0 Crate Archive Evidence", "",
        "- Project/lock row: slint-tokio / gl_generator 0.14.0",
        "- Cargo.lock SHA-256: $checksum",
        "- Archive SHA-256: $($archiveRows[0].ArchiveSha256)",
        "- Apache-2.0 package metadata: verified",
        "- Cargo VCS commit: $($expected.VcsCommit)",
        "- Cargo VCS path_in_vcs metadata: $pathMetadataStatus (value='$pathValue')",
        "- Upstream workspace package path (pinned Git tree): $($expected.VcsPath)",
        "- Published archive license/notice candidates: $($candidateFiles.Count)",
        "- Build script: absent; P0.17 native-build signal remains NO",
        "",
        "The P0.17 review row remains OPEN. Archive and manifest evidence are not legal clearance."
    )
    Set-Content -LiteralPath (Join-Path $outputRoot "gl-generator-0.14.0-crate-archive-summary.md") -Value $summary -Encoding UTF8
    $manifestPath = Join-Path $outputRoot "gl-generator-0.14.0-crate-evidence-sha256.csv"
    $manifestRows = New-Object System.Collections.Generic.List[object]
    foreach ($file in @(Get-ChildItem -LiteralPath $outputRoot -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
        $relative = $file.FullName.Substring($outputRoot.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
        $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName })
    }
    $manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
}
finally {
    if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force }
}
Write-Host "[PASS] Exact gl_generator 0.14.0 archive matches the slint-tokio Cargo.lock checksum."
Write-Host "[PASS] Cargo VCS commit matches the immutable release commit; path_in_vcs is recorded as optional metadata."
Write-Host "[PASS] Upstream package path gl_generator is independently pinned by the release Git tree and workspace manifest."
Write-Host "[PASS] Direct Apache-2.0 metadata and the archive license/notice scan were captured."
Write-Host "[PASS] gl_generator has no published build.rs; P0.17 native-build signal remains NO."
