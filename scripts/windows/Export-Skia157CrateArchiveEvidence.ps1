[CmdletBinding()]
param(
    [string]$SlintCargoLockPath,
    [string]$RegistryCacheRoot,
    [string]$OutputDirectory,
    [hashtable]$ExpectedChecksumsForFixture
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\")).Path
if ([string]::IsNullOrWhiteSpace($SlintCargoLockPath)) { $SlintCargoLockPath = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($RegistryCacheRoot)) {
    $cargoHome = if (-not [string]::IsNullOrWhiteSpace($env:CARGO_HOME)) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE ".cargo" }
    $RegistryCacheRoot = Join-Path $cargoHome "registry\cache"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-skia-0.157.0-archive-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$SlintCargoLockPath = [System.IO.Path]::GetFullPath($SlintCargoLockPath)
$RegistryCacheRoot = [System.IO.Path]::GetFullPath($RegistryCacheRoot)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
if (-not (Test-Path -LiteralPath $SlintCargoLockPath -PathType Leaf)) { throw "Slint Cargo.lock not found: $SlintCargoLockPath" }
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache not found: $RegistryCacheRoot" }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required to inspect Cargo .crate archives." }

$expected = @(
    [pscustomobject]@{
        Project = "slint-tokio"; Name = "skia-bindings"; Version = "0.157.0"
        Checksum = "3930c7f5e8d813364d74c3b17b227f3bb3a84504f93bb1f8c222d8fd5a7d9c6f"
        License = "MIT"; Repository = "https://github.com/rust-skia/rust-skia"
        SourceRepository = "rust-skia/rust-skia"; SourceCommit = "30669978c3f39a73e8a7ac74eead8d414eb1891d"
        PackagePath = "skia-bindings"; PackageRoot = "skia-bindings-0.157.0"
        Build = "build.rs"; Links = "skia"; NativeSignal = "True"
    },
    [pscustomobject]@{
        Project = "slint-tokio"; Name = "skia-safe"; Version = "0.157.0"
        Checksum = "dc1c946dbc1a10b6b1ace7e368ea71f96c81448bbf55effcad0a9a3a392358eb"
        License = "MIT"; Repository = "https://github.com/rust-skia/rust-skia"
        SourceRepository = "rust-skia/rust-skia"; SourceCommit = "30669978c3f39a73e8a7ac74eead8d414eb1891d"
        PackagePath = "skia-safe"; PackageRoot = "skia-safe-0.157.0"
        Build = ""; Links = ""; NativeSignal = "False"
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
        Project = "slint-tokio"; Package = $Package; Version = $Version
        RelativePath = $RelativePath; Role = $Role
        SizeBytes = [int64]$item.Length; Sha256 = Get-Sha256 $Path
    })
}

$lockRows = @(Get-LockRows -Path $SlintCargoLockPath)
foreach ($package in $expected) {
    $lockMatches = @($lockRows | Where-Object {
        $_.Name -ceq $package.Name -and $_.Version -ceq $package.Version -and
        $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
    })
    if ($lockMatches.Count -ne 1) { throw "Expected exactly one Slint crates.io lock row for $($package.Name) $($package.Version); found $($lockMatches.Count)." }
    $expectedChecksum = $package.Checksum
    if ($null -ne $ExpectedChecksumsForFixture -and $ExpectedChecksumsForFixture.ContainsKey($package.Name)) {
        $expectedChecksum = ([string]$ExpectedChecksumsForFixture[$package.Name]).ToLowerInvariant()
    }
    if ($expectedChecksum -notmatch '^[0-9a-f]{64}$' -or $lockMatches[0].Checksum -cne $expectedChecksum) {
        throw "Slint Cargo.lock SHA-256 mismatch for $($package.Name). Expected $expectedChecksum, found $($lockMatches[0].Checksum)."
    }

    $archiveName = "$($package.Name)-$($package.Version).crate"
    $cached = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse -ErrorAction Stop)
    if ($cached.Count -eq 0) { throw "Missing Cargo registry archive $archiveName. Run cargo fetch --locked first." }
    $archiveFile = $null
    foreach ($candidate in $cached) {
        if ((Get-Sha256 $candidate.FullName) -ceq $expectedChecksum) { $archiveFile = $candidate; break }
    }
    if ($null -eq $archiveFile) { throw "No cached $archiveName matches Cargo.lock SHA-256 $expectedChecksum." }

    $packageOutput = Join-Path $OutputDirectory $package.Name
    New-Item -ItemType Directory -Path $packageOutput -Force | Out-Null
    $treeRoot = Join-Path $packageOutput "package-tree"
    New-Item -ItemType Directory -Path $treeRoot -Force | Out-Null
    $listing = @(& $tarCommand.Source -tzf $archiveFile.FullName 2>&1 | ForEach-Object { $_.ToString() })
    if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list $archiveName archive entries." }
    $duplicates = @($listing | Group-Object { $_.Replace("\", "/").TrimEnd("/") } | Where-Object Count -gt 1)
    if ($duplicates.Count -gt 0) { throw "$archiveName contains duplicate archive member paths." }
    foreach ($entry in $listing) { Assert-SafeArchiveEntry -Entry ([string]$entry) -Root $package.PackageRoot }
    $verbose = @(& $tarCommand.Source -tvzf $archiveFile.FullName 2>&1 | ForEach-Object { $_.ToString() })
    if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect $archiveName archive entry types." }
    foreach ($entry in $verbose) {
        if ($entry.Length -gt 0 -and $entry[0] -notin @("-", "d")) { throw "Non-regular archive member in $archiveName archive: $entry" }
    }
    & $tarCommand.Source -xzf $archiveFile.FullName -C $treeRoot | Out-Null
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
    $manifest = Get-Content -LiteralPath $manifestPath -Raw
    $originalManifest = Get-Content -LiteralPath $originalManifestPath -Raw
    foreach ($candidateManifest in @($manifest, $originalManifest)) {
        if ((Get-TomlString $candidateManifest "name") -cne $package.Name -or
            (Get-TomlString $candidateManifest "version") -cne $package.Version -or
            (Get-TomlString $candidateManifest "license") -cne $package.License -or
            (Get-TomlString $candidateManifest "repository") -cne $package.Repository) {
            throw "Published $archiveName identity, MIT expression or repository mismatch."
        }
        if ((Get-TomlString $candidateManifest "build") -cne $package.Build -or
            (Get-TomlString $candidateManifest "links") -cne $package.Links) {
            throw "Published $archiveName build/links metadata mismatch."
        }
    }
    if ($package.Name -eq "skia-bindings") {
        if ($originalManifest -notmatch '(?m)^\s*skia\s*=\s*"m157\.2"\s*$' -or
            $originalManifest -notmatch '(?m)^\s*binary-cache\s*=\s*\[.*\]\s*$' -or
            $originalManifest -notmatch '(?m)^\s*default\s*=\s*\["binary-cache",\s*"embed-icudtl",\s*"pdf"\]\s*$') {
            throw "skia-bindings package metadata or default binary-cache features mismatch."
        }
    }
    $vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
    $vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
    $vcsPathValue = ([string]$vcs.path_in_vcs).Replace("\", "/").Trim("/")
    if ($vcsCommit -cne $package.SourceCommit -or $vcsPathValue -cne $package.PackagePath) {
        throw "Published Cargo VCS identity mismatch for $($package.Name). Expected $($package.SourceCommit) / $($package.PackagePath), found $vcsCommit / $vcsPathValue."
    }
    $vcsDirty = if ($null -ne $vcs.git.PSObject.Properties["dirty"]) { [string]$vcs.git.dirty } else { "UNRECORDED" }
    if ($package.Name -eq "skia-bindings") {
        if ($vcsDirty -cne "True") { throw "skia-bindings Cargo VCS metadata must preserve dirty=true for its generated docs.rs bindings artifact." }
        $bindingsDocsPath = Join-Path $packageDirectory "bindings_docs.rs"
        if (-not (Test-Path -LiteralPath $bindingsDocsPath -PathType Leaf)) { throw "Published skia-bindings archive is missing generated bindings_docs.rs." }
        $bindingsDocsText = Get-Content -LiteralPath $bindingsDocsPath -Raw
        if ($bindingsDocsText -notmatch '(?m)^/\* automatically generated by rust-bindgen 0\.73\.2 \*/' -or
            $originalManifest -notmatch '(?m)^\s*bindgen\s*=\s*\{\s*version\s*=\s*"0\.73\.2"') {
            throw "Published bindings_docs.rs generator header or pinned bindgen build dependency does not match rust-bindgen 0.73.2."
        }
    }
    elseif ($vcsDirty -cne "UNRECORDED") {
        throw "Unexpected Cargo VCS dirty metadata for $($package.Name): $vcsDirty."
    }

    $candidatePattern = '^(?i:LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE|AUTHORS?|MIT|Apache[-_.]2(?:\.0)?|BSD(?:[-_.].*)?|MPL(?:[-_.].*)?|GPL(?:[-_.].*)?|LGPL(?:[-_.].*)?)(?i:\.(?:txt|md|rst|html|spdx))?$'
    $allFiles = @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force | Sort-Object FullName)
    $candidates = @($allFiles | Where-Object {
        $_.FullName.Substring($packageDirectory.Length).Replace("\", "/") -match '(?i)(^|/)LICENSES?/' -or $_.Name -match $candidatePattern
    })
    $packageFiles = [System.Collections.Generic.List[object]]::new()
    foreach ($file in $allFiles) {
        $relative = $file.FullName.Substring($packageDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
        $role = if ($relative -eq "Cargo.toml") { "CARGO_MANIFEST_NORMALIZED" }
            elseif ($relative -eq "Cargo.toml.orig") { "ORIGINAL_PACKAGE_MANIFEST" }
            elseif ($relative -eq ".cargo_vcs_info.json") { "CARGO_VCS_METADATA" }
            elseif ($relative -eq "Cargo.lock") { "PACKAGE_GENERATED_LOCKFILE_CONTEXT" }
            elseif ($package.Name -eq "skia-bindings" -and $relative -eq "bindings_docs.rs") { "GENERATED_PUBLISHED_BINDINGS_DOCS" }
            elseif ($relative -match '(?i)(^|/)LICENSES?/' -or $file.Name -match $candidatePattern) { "PACKAGE_LICENSE_NOTICE_TEXT" }
            else { "PUBLISHED_SOURCE_FILE" }
        $packageFiles.Add([pscustomobject]@{
            Project = "slint-tokio"; Package = $package.Name; Version = $package.Version
            ArchiveRelativePath = $relative; Role = $role; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName
        })
    }

    $archiveCopy = Join-Path (Join-Path $packageOutput "crate-archives") $archiveName
    New-Item -ItemType Directory -Path (Split-Path -Parent $archiveCopy) -Force | Out-Null
    Copy-Item -LiteralPath $archiveFile.FullName -Destination $archiveCopy -Force
    $vcsCopy = Join-Path (Join-Path $packageOutput "vcs-provenance") "$($package.Name)-cargo-vcs-info.json"
    New-Item -ItemType Directory -Path (Split-Path -Parent $vcsCopy) -Force | Out-Null
    Copy-Item -LiteralPath $vcsPath -Destination $vcsCopy -Force

    $packageFilesPath = Join-Path $packageOutput "package-files.csv"
    $packageFiles | Export-Csv -LiteralPath $packageFilesPath -NoTypeInformation -Encoding UTF8
    $archiveRow = [pscustomobject]@{
        Project = "slint-tokio"; Package = $package.Name; Version = $package.Version
        PackageId = "registry+https://github.com/rust-lang/crates.io-index#$($package.Name)@$($package.Version)"
        CargoLockChecksumSha256 = $expectedChecksum; ArchiveSha256 = Get-Sha256 $archiveFile.FullName
        ArchiveSizeBytes = [int64](Get-Item -LiteralPath $archiveFile.FullName).Length
        ArchiveChecksumMatchesCargoLock = "True"; LicenseExpression = Get-TomlString $manifest "license"
        RepositoryUrl = Get-TomlString $manifest "repository"; SourceRepository = $package.SourceRepository
        VcsCommit = $vcsCommit; VcsPathInRepository = $vcsPathValue; VcsDirty = $vcsDirty
        CandidateLicenseNoticeFileCount = $candidates.Count
        CandidatePaths = (@($candidates | ForEach-Object { $_.FullName.Substring($packageDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/") }) -join ";")
        BuildScriptPresent = [string](Test-Path -LiteralPath (Join-Path $packageDirectory "build.rs") -PathType Leaf)
        Links = Get-TomlString $manifest "links"; Build = Get-TomlString $manifest "build"
        NativeBuildSignalPresent = $package.NativeSignal; PackageFileCount = $packageFiles.Count; ArchiveEntryCount = $listing.Count
        ArchiveRelativePath = "$($package.Name)/crate-archives/$archiveName"
        PackageFilesPath = "$($package.Name)/package-files.csv"
    }
    $archiveRow | Export-Csv -LiteralPath (Join-Path $packageOutput "crate-archive.csv") -NoTypeInformation -Encoding UTF8
    $summary = @(
        "# P0.82 $($package.Name) 0.157.0 Published Crate Archive Evidence", "",
        "- Cargo.lock SHA-256 and archive SHA-256: $expectedChecksum",
        "- Cargo VCS provenance: rust-skia/rust-skia@$vcsCommit, path $vcsPathValue",
        "- Cargo VCS dirty flag: $vcsDirty",
        "- Generated docs.rs bindings artifact: $(if ($package.Name -eq "skia-bindings") { "bindings_docs.rs, rust-bindgen 0.73.2" } else { "not present" })",
        "- Direct package license expression: MIT",
        "- Package-local license/notice candidates: $($candidates.Count)",
        "- Published package members inventoried: $($packageFiles.Count)",
        "- Cargo build/links metadata: build='$($archiveRow.Build)'; links='$($archiveRow.Links)'",
        "- Evidence capture does not establish complete third-party notice scope or redistribution approval."
    )
    Set-Content -LiteralPath (Join-Path $packageOutput "crate-archive-summary.md") -Value $summary -Encoding UTF8
    $manifestPath = Join-Path $packageOutput "archive-evidence-sha256.csv"
    $manifestRows = [System.Collections.Generic.List[object]]::new()
    foreach ($file in @(Get-ChildItem -LiteralPath $packageOutput -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath -and $_.FullName -notmatch '\\package-tree\\' } | Sort-Object FullName)) {
        $relative = $file.FullName.Substring($packageOutput.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
        $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName })
    }
    $manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
    Write-Host "[PASS] $($package.Name) 0.157.0 archive checksum, VCS identity, manifest, build metadata and member inventory verified."
}

Write-Host "[PASS] Both Skia crate archives match the exact Slint Cargo.lock checksums."
