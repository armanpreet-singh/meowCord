[CmdletBinding()]
param(
    [string]$CargoLockPath,
    [string]$RegistryCacheRoot,
    [string]$OutputDirectory,
    [hashtable]$ExpectedChecksumsForFixture
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\")).Path
if ([string]::IsNullOrWhiteSpace($CargoLockPath)) {
    $CargoLockPath = Join-Path $RepoRoot "poc\livekit-windows\Cargo.lock"
}
if ([string]::IsNullOrWhiteSpace($RegistryCacheRoot)) {
    $cargoHome = if (-not [string]::IsNullOrWhiteSpace($env:CARGO_HOME)) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE ".cargo" }
    $RegistryCacheRoot = Join-Path $cargoHome "registry\cache"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-from-variants-1.0.2-archive-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$CargoLockPath = [System.IO.Path]::GetFullPath($CargoLockPath)
$RegistryCacheRoot = [System.IO.Path]::GetFullPath($RegistryCacheRoot)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

if (-not (Test-Path -LiteralPath $CargoLockPath -PathType Leaf)) { throw "LiveKit Cargo.lock not found: $CargoLockPath" }
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache not found: $RegistryCacheRoot" }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required to inspect Cargo .crate archives." }

$expected = @(
    [pscustomobject]@{
        Project = "livekit-windows"; Name = "from_variants"; Version = "1.0.2"
        Checksum = "4e859c8f2057687618905dbe99fc76e836e0a69738865ef90e46fc214a41bbf2"
        License = "MIT/Apache-2.0"; Repository = "https://github.com/TedDriggs/from_variants"
        PackageRoot = "from_variants-1.0.2"
    },
    [pscustomobject]@{
        Project = "livekit-windows"; Name = "from_variants_impl"; Version = "1.0.2"
        Checksum = "55a5e644a80e6d96b2b4910fa7993301d7b7926c045b475b62202b20a36ce69e"
        License = "MIT/Apache-2.0"; Repository = "https://github.com/TedDriggs/from_variants"
        PackageRoot = "from_variants_impl-1.0.2"
    }
)

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-TomlString([string]$Text, [string]$Key) {
    $pattern = '(?m)^\s*' + [regex]::Escape($Key) + '\s*=\s*"(?<value>[^"]*)"\s*(?:#.*)?$'
    $match = [regex]::Match($Text, $pattern)
    if ($match.Success) { return [string]$match.Groups["value"].Value }
    return ""
}
function Get-LockRows([string]$Path) {
    $text = Get-Content -LiteralPath $Path -Raw
    $blocks = [regex]::Matches($text, '(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]|\z)')
    $rows = [System.Collections.Generic.List[object]]::new()
    foreach ($block in $blocks) {
        $body = [string]$block.Groups["body"].Value
        $n = [regex]::Match($body, '(?m)^name\s*=\s*"(?<v>[^"]+)"\s*$')
        $v = [regex]::Match($body, '(?m)^version\s*=\s*"(?<v>[^"]+)"\s*$')
        $src = [regex]::Match($body, '(?m)^source\s*=\s*"(?<v>[^"]+)"\s*$')
        $sum = [regex]::Match($body, '(?m)^checksum\s*=\s*"(?<v>[0-9a-fA-F]{64})"\s*$')
        if ($n.Success -and $v.Success) {
            $rows.Add([pscustomobject]@{
                Name = [string]$n.Groups["v"].Value
                Version = [string]$v.Groups["v"].Value
                Source = if ($src.Success) { [string]$src.Groups["v"].Value } else { "" }
                Checksum = if ($sum.Success) { [string]$sum.Groups["v"].Value.ToLowerInvariant() } else { "" }
            })
        }
    }
    return $rows.ToArray()
}
function Assert-SafeArchiveEntry([string]$Entry, [string]$Root) {
    $normalized = $Entry.Replace("\", "/")
    if ([string]::IsNullOrWhiteSpace($normalized) -or $normalized.StartsWith("/") -or
        $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or
        $normalized.Contains(":") -or $normalized -match '[\x00-\x1f]') {
        throw "Unsafe path in Cargo archive: '$Entry'."
    }
    $trimmed = $normalized.TrimEnd("/")
    if ($trimmed -ne $Root -and -not $trimmed.StartsWith("$Root/", [System.StringComparison]::Ordinal)) {
        throw "Cargo archive entry escapes package root '$Root': '$Entry'."
    }
}
function Add-FileRecord([System.Collections.Generic.List[object]]$Rows, [string]$Package, [string]$Version, [string]$RelativePath, [string]$Role, [string]$Path) {
    $item = Get-Item -LiteralPath $Path
    $Rows.Add([pscustomobject]@{
        Project = "livekit-windows"; Package = $Package; Version = $Version
        RelativePath = $RelativePath; Role = $Role
        SizeBytes = [int64]$item.Length; Sha256 = Get-Sha256 $Path
    })
}

$lockRows = @(Get-LockRows -Path $CargoLockPath)
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$allArchiveRows = [System.Collections.Generic.List[object]]::new()
$allFileRows = [System.Collections.Generic.List[object]]::new()

foreach ($package in $expected) {
    $lockMatches = @($lockRows | Where-Object {
        $_.Name -ceq $package.Name -and $_.Version -ceq $package.Version -and
        $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
    })
    if ($lockMatches.Count -ne 1) { throw "Expected exactly one crates.io lock row for $($package.Name) $($package.Version); found $($lockMatches.Count)." }
    $expectedChecksum = $package.Checksum
    if ($null -ne $ExpectedChecksumsForFixture -and $ExpectedChecksumsForFixture.ContainsKey($package.Name)) {
        $expectedChecksum = ([string]$ExpectedChecksumsForFixture[$package.Name]).ToLowerInvariant()
    }
    if ($expectedChecksum -notmatch '^[0-9a-f]{64}$' -or $lockMatches[0].Checksum -cne $expectedChecksum) {
        throw "Cargo.lock SHA-256 mismatch for $($package.Name). Expected $expectedChecksum, found $($lockMatches[0].Checksum)."
    }

    $archiveName = "$($package.Name)-$($package.Version).crate"
    $cached = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
    if ($cached.Count -eq 0) { throw "Missing Cargo registry archive $archiveName. Run cargo fetch --locked first." }
    $archiveFile = $null
    foreach ($candidate in $cached) {
        if ((Get-Sha256 $candidate.FullName) -ceq $expectedChecksum) { $archiveFile = $candidate; break }
    }
    if ($null -eq $archiveFile) { throw "No cached $archiveName matches Cargo.lock SHA-256 $expectedChecksum." }

    $packageOutput = Join-Path $OutputDirectory $package.Name
    $archiveOutput = Join-Path $packageOutput "crate-archives"
    $treeRoot = Join-Path $packageOutput "package-tree"
    New-Item -ItemType Directory -Path $archiveOutput -Force | Out-Null
    New-Item -ItemType Directory -Path $treeRoot -Force | Out-Null
    $savedArchive = Join-Path $archiveOutput $archiveName
    Copy-Item -LiteralPath $archiveFile.FullName -Destination $savedArchive -Force

    $listing = @(& $tarCommand.Source -tzf $savedArchive 2>&1 | ForEach-Object { $_.ToString() })
    if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list $archiveName archive entries." }
    $duplicates = @($listing | Group-Object { $_.Replace("\", "/").TrimEnd("/") } | Where-Object Count -gt 1)
    if ($duplicates.Count -gt 0) { throw "$archiveName contains duplicate archive member paths." }
    foreach ($entry in $listing) { Assert-SafeArchiveEntry -Entry ([string]$entry) -Root $package.PackageRoot }
    $verbose = @(& $tarCommand.Source -tvzf $savedArchive 2>&1 | ForEach-Object { $_.ToString() })
    if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect $archiveName archive entry types." }
    foreach ($entry in $verbose) {
        if ($entry.Length -gt 0 -and $entry[0] -notin @("-", "d")) {
            throw "Non-regular archive member in $archiveName archive: $entry"
        }
    }
    & $tarCommand.Source -xzf $savedArchive -C $treeRoot | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not extract $archiveName." }

    $packageDirectory = Join-Path $treeRoot $package.PackageRoot
    if (-not (Test-Path -LiteralPath $packageDirectory -PathType Container)) { throw "Expected package root '$($package.PackageRoot)' is missing." }
    if (@(Get-ChildItem -LiteralPath $packageDirectory -Force -Recurse | Where-Object {
        ($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0
    }).Count -gt 0) { throw "$archiveName contains extracted reparse-point entries." }

    $manifestPath = Join-Path $packageDirectory "Cargo.toml"
    $originalManifestPath = Join-Path $packageDirectory "Cargo.toml.orig"
    $vcsPath = Join-Path $packageDirectory ".cargo_vcs_info.json"
    foreach ($required in @($manifestPath, $originalManifestPath, $vcsPath)) {
        if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required published package file is missing: $required" }
    }
    $manifestText = Get-Content -LiteralPath $manifestPath -Raw
    $packageName = Get-TomlString $manifestText "name"
    $version = Get-TomlString $manifestText "version"
    $license = Get-TomlString $manifestText "license"
    $repository = Get-TomlString $manifestText "repository"
    if ($packageName -cne $package.Name -or $version -cne $package.Version) {
        throw "Published normalized Cargo.toml identity mismatch for $($package.Name)."
    }
    if ($license -cne $package.License) {
        throw "Published Cargo license value changed for $($package.Name). Expected exact legacy value '$($package.License)', found '$license'."
    }
    if ($repository -cne $package.Repository) {
        throw "Published Cargo repository metadata mismatch for $($package.Name). Expected '$($package.Repository)', found '$repository'."
    }
    $vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
    if ([string]$vcs.git.sha1 -notmatch '^[0-9a-fA-F]{40}$') { throw "Published Cargo VCS commit is missing/invalid for $($package.Name)." }
    $vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
    $pathInVcs = ""
    if ($null -ne $vcs.path_in_vcs) { $pathInVcs = [string]$vcs.path_in_vcs }
    $normalizedPath = $pathInVcs.Replace("\", "/").Trim("/")
    if ($normalizedPath -match '(^|/)\.\.?(/|$)' -or $normalizedPath.StartsWith("/") -or $normalizedPath.Contains(":")) {
        throw "Unsafe Cargo VCS package path for $($package.Name): '$pathInVcs'."
    }

    $candidateCount = 0
    $packageFiles = [System.Collections.Generic.List[object]]::new()
    foreach ($file in @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force)) {
        $relative = $file.FullName.Substring($packageDirectory.Length).TrimStart([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar).Replace("\", "/")
        $leaf = [System.IO.Path]::GetFileName($relative)
        $role = "PUBLISHED_SOURCE_OR_PACKAGE_CONTEXT"
        if ($relative -in @("Cargo.toml", "Cargo.lock", ".cargo_vcs_info.json")) {
            $role = "GENERATED_CARGO_PACKAGE_METADATA"
        }
        elseif ($relative -ceq "Cargo.toml.orig") {
            $role = "ORIGINAL_PUBLISHED_MANIFEST"
        }
        if ($leaf -match '^(?i:LICENSE|COPYING|NOTICE|COPYRIGHT|AUTHORS)([-_.].*)?$') { $candidateCount++ }
        $record = [pscustomobject]@{
            Project = "livekit-windows"; Package = $package.Name; Version = $package.Version
            RelativePath = $relative; Role = $role
            SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName
        }
        $packageFiles.Add($record)
        $allFileRows.Add($record)
    }
    if ($packageFiles.Count -eq 0) { throw "No package members were extracted for $($package.Name)." }
    $packageFiles | Export-Csv -LiteralPath (Join-Path $packageOutput "package-files.csv") -NoTypeInformation -Encoding UTF8

    $archiveRow = [pscustomobject]@{
        Project = $package.Project
        Package = $package.Name
        Version = $package.Version
        RegistryArchive = $archiveName
        CargoLockSha256 = $lockMatches[0].Checksum
        ArchiveSha256 = Get-Sha256 $savedArchive
        ArchiveSizeBytes = [int64](Get-Item -LiteralPath $savedArchive).Length
        ArchiveChecksumMatchesCargoLock = "True"
        LicenseExpressionOriginal = $license
        LicenseExpressionInterpretation = "UNRESOLVED_LEGACY_SLASH"
        Repository = $repository
        VcsCommit = $vcsCommit
        VcsPathInRepository = $normalizedPath
        VcsDirty = if ($null -ne $vcs.git.PSObject.Properties["dirty"]) { [string]$vcs.git.dirty } else { "UNRECORDED" }
        ArchiveMemberCount = $packageFiles.Count
        LicenseNoticeCandidateCount = $candidateCount
        NativeBuildSignal = "False"
    }
    $archiveRow | Export-Csv -LiteralPath (Join-Path $packageOutput "crate-archive.csv") -NoTypeInformation -Encoding UTF8
    $allArchiveRows.Add($archiveRow)

    $summary = @(
        "# $($package.Name) $($package.Version) Crate Archive Evidence", "",
        "- Project: livekit-windows",
        "- Cargo.lock SHA-256: $($lockMatches[0].Checksum)",
        "- Published archive SHA-256: $($archiveRow.ArchiveSha256)",
        "- Archive size: $($archiveRow.ArchiveSizeBytes) bytes",
        "- Published manifest license value preserved verbatim: $license",
        "- License expression interpretation: unresolved legacy slash syntax",
        "- Cargo VCS commit: $vcsCommit",
        "- Cargo VCS package path: $normalizedPath",
        "- Published archive members: $($packageFiles.Count)",
        "- Package-local license/notice filename candidates observed: $candidateCount",
        "- Source and licensing conclusion: pending pinned source crosswalk and human review."
    )
    Set-Content -LiteralPath (Join-Path $packageOutput "crate-archive-summary.md") -Value $summary -Encoding UTF8
}

$allArchiveRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "from-variants-crate-archives.csv") -NoTypeInformation -Encoding UTF8
$allFileRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "from-variants-package-files.csv") -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Both from_variants 1.0.2 registry archives match their exact LiveKit Cargo.lock checksums."
Write-Host "[PASS] Original MIT/Apache slash expressions were retained without SPDX normalization."
