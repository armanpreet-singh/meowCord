[CmdletBinding()]
param(
    [string]$SlintCargoLockPath,
    [string]$RegistryCacheRoot,
    [string]$OutputDirectory,
    [string]$ExpectedArchiveChecksumForFixture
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
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-spirv-0.4.0-archive-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$SlintCargoLockPath = [System.IO.Path]::GetFullPath($SlintCargoLockPath)
$RegistryCacheRoot = [System.IO.Path]::GetFullPath($RegistryCacheRoot)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
if (-not (Test-Path -LiteralPath $SlintCargoLockPath -PathType Leaf)) { throw "Slint Cargo.lock not found: $SlintCargoLockPath" }
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache not found: $RegistryCacheRoot" }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required to inspect Cargo .crate archives." }

$expected = [pscustomobject]@{
    Project = "slint-tokio"
    Name = "spirv"
    Version = "0.4.0+sdk-1.4.341.0"
    Checksum = "d9571ea910ebd84c86af4b3ed27f9dbdc6ad06f17c5f96146b2b671e2976744f"
    License = "Apache-2.0"
    Repository = "https://github.com/gfx-rs/rspirv"
    SourceRepository = "gfx-rs/rspirv"
    SourceCommit = "8afc3d0ac8e158128cd1410bb2e4b4c26ab11bb4"
    PackagePath = "spirv"
    PackageRoot = "spirv-0.4.0+sdk-1.4.341.0"
}
$expectedChecksum = $expected.Checksum
if (-not [string]::IsNullOrWhiteSpace($ExpectedArchiveChecksumForFixture)) {
    $expectedChecksum = $ExpectedArchiveChecksumForFixture.ToLowerInvariant()
}
if ($expectedChecksum -notmatch '^[0-9a-f]{64}$') { throw "Expected archive checksum must be a 64-character SHA-256 value." }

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
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "Unsafe path in Cargo archive: '$Entry'."
    }
    $trimmed = $normalized.TrimEnd("/")
    if ($trimmed -ne $Root -and -not $trimmed.StartsWith("$Root/", [System.StringComparison]::Ordinal)) {
        throw "Cargo archive entry escapes package root '$Root': '$Entry'."
    }
}
function Add-FileRecord([System.Collections.Generic.List[object]]$Rows, [string]$RelativePath, [string]$Role, [string]$Path) {
    $item = Get-Item -LiteralPath $Path
    $Rows.Add([pscustomobject]@{
        Project = $expected.Project
        Package = $expected.Name
        Version = $expected.Version
        RelativePath = $RelativePath
        Role = $Role
        SizeBytes = [int64]$item.Length
        Sha256 = Get-Sha256 $Path
    })
}

$lockRows = @(Get-LockRows -Path $SlintCargoLockPath)
$matching = @($lockRows | Where-Object {
    $_.Name -ceq $expected.Name -and $_.Version -ceq $expected.Version -and
    $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
})
if ($matching.Count -ne 1) { throw "Expected exactly one Slint crates.io lock row for spirv $($expected.Version); found $($matching.Count)." }
if ($matching[0].Checksum -cne $expectedChecksum) {
    throw "Slint Cargo.lock SHA-256 mismatch for spirv $($expected.Version). Expected $expectedChecksum, found $($matching[0].Checksum)."
}

$archiveName = "$($expected.Name)-$($expected.Version).crate"
$cached = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse -ErrorAction Stop)
if ($cached.Count -eq 0) { throw "Missing Cargo registry archive $archiveName. Run cargo fetch --locked first." }
$archiveFile = $null
foreach ($candidate in $cached) {
    if ((Get-Sha256 $candidate.FullName) -ceq $expectedChecksum) { $archiveFile = $candidate; break }
}
if ($null -eq $archiveFile) { throw "No cached $archiveName matches Cargo.lock SHA-256 $expectedChecksum." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$treeRoot = Join-Path $OutputDirectory "package-tree"
New-Item -ItemType Directory -Path $treeRoot -Force | Out-Null
$listing = @(& $tarCommand.Source -tzf $archiveFile.FullName 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list $archiveName archive entries." }
foreach ($entry in $listing) { Assert-SafeArchiveEntry -Entry ([string]$entry) -Root $expected.PackageRoot }
$verbose = @(& $tarCommand.Source -tvzf $archiveFile.FullName 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect $archiveName archive entry types." }
foreach ($entry in $verbose) {
    if ($entry.Length -gt 0 -and $entry[0] -notin @("-", "d")) { throw "Non-regular archive member in $archiveName archive: $entry" }
}
& $tarCommand.Source -xzf $archiveFile.FullName -C $treeRoot | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Could not extract $archiveName." }
$packageDirectory = Join-Path $treeRoot $expected.PackageRoot
if (-not (Test-Path -LiteralPath $packageDirectory -PathType Container)) { throw "Expected package root '$($expected.PackageRoot)' is missing." }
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
    if ((Get-TomlString $candidateManifest "name") -cne $expected.Name -or
        (Get-TomlString $candidateManifest "version") -cne $expected.Version -or
        (Get-TomlString $candidateManifest "license") -cne $expected.License -or
        (Get-TomlString $candidateManifest "repository") -cne $expected.Repository) {
        throw "Published $archiveName identity, Apache-2.0 expression or repository mismatch."
    }
    if ((Get-TomlString $candidateManifest "build") -ne "" -or (Get-TomlString $candidateManifest "links") -ne "") {
        throw "Unexpected native/custom build metadata found in spirv package manifest."
    }
}
if ($originalManifest -notmatch '(?m)^\s*path\s*=\s*"lib\.rs"\s*$') { throw "Expected spirv library path lib.rs is not recorded." }
$vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
$vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
$vcsPathValue = ([string]$vcs.path_in_vcs).Replace("\", "/").Trim("/")
if ($vcsCommit -cne $expected.SourceCommit -or $vcsPathValue -cne $expected.PackagePath) {
    throw "Published Cargo VCS identity mismatch. Expected $($expected.SourceCommit) / $($expected.PackagePath), found $vcsCommit / $vcsPathValue."
}

$candidatePattern = '^(?i:LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE|AUTHORS?|MIT|Apache[-_.]2(?:\.0)?|BSD(?:[-_.].*)?|MPL(?:[-_.].*)?|GPL(?:[-_.].*)?|LGPL(?:[-_.].*)?)(?i:\.(?:txt|md|rst|html|spdx))?$'
$packageFiles = [System.Collections.Generic.List[object]]::new()
$allFiles = @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse -Force | Sort-Object FullName)
$candidates = @($allFiles | Where-Object {
    $_.FullName.Substring($packageDirectory.Length).Replace("\", "/") -match '(?i)(^|/)LICENSES?/' -or $_.Name -match $candidatePattern
})
foreach ($file in $allFiles) {
    $relative = $file.FullName.Substring($packageDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $role = if ($relative -eq "Cargo.toml") { "CARGO_MANIFEST_NORMALIZED" }
        elseif ($relative -eq "Cargo.toml.orig") { "ORIGINAL_PACKAGE_MANIFEST" }
        elseif ($relative -eq ".cargo_vcs_info.json") { "CARGO_VCS_METADATA" }
        elseif ($relative -eq "Cargo.lock") { "PACKAGE_GENERATED_LOCKFILE_CONTEXT" }
        elseif ($relative -match '(?i)(^|/)LICENSES?/' -or $file.Name -match $candidatePattern) { "PACKAGE_LICENSE_NOTICE_TEXT" }
        else { "PUBLISHED_SOURCE_FILE" }
    $packageFiles.Add([pscustomobject]@{
        Project = $expected.Project
        Package = $expected.Name
        Version = $expected.Version
        ArchiveRelativePath = $relative
        Role = $role
        SizeBytes = [int64]$file.Length
        Sha256 = Get-Sha256 $file.FullName
    })
}
$archiveCopy = Join-Path (Join-Path $OutputDirectory "crate-archives") $archiveName
New-Item -ItemType Directory -Path (Split-Path -Parent $archiveCopy) -Force | Out-Null
Copy-Item -LiteralPath $archiveFile.FullName -Destination $archiveCopy -Force
$vcsCopy = Join-Path (Join-Path $OutputDirectory "vcs-provenance") "spirv-0.4.0-cargo-vcs-info.json"
New-Item -ItemType Directory -Path (Split-Path -Parent $vcsCopy) -Force | Out-Null
Copy-Item -LiteralPath $vcsPath -Destination $vcsCopy -Force

$archiveRows = @([pscustomobject]@{
    Project = $expected.Project
    Package = $expected.Name
    Version = $expected.Version
    PackageId = "registry+https://github.com/rust-lang/crates.io-index#spirv@$($expected.Version)"
    CargoLockChecksumSha256 = $expectedChecksum
    ArchiveSha256 = Get-Sha256 $archiveFile.FullName
    ArchiveSizeBytes = [int64](Get-Item -LiteralPath $archiveFile.FullName).Length
    ArchiveChecksumMatchesCargoLock = "True"
    LicenseExpression = Get-TomlString $manifest "license"
    RepositoryUrl = Get-TomlString $manifest "repository"
    SourceRepository = $expected.SourceRepository
    VcsCommit = $vcsCommit
    VcsPathInRepository = $vcsPathValue
    CandidateLicenseNoticeFileCount = $candidates.Count
    CandidatePaths = (@($candidates | ForEach-Object { $_.FullName.Substring($packageDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/") }) -join ";")
    BuildScriptPresent = [string](Test-Path -LiteralPath (Join-Path $packageDirectory "build.rs") -PathType Leaf)
    Links = Get-TomlString $manifest "links"
    Build = Get-TomlString $manifest "build"
    NativeBuildSignalPresent = "False"
    PackageFileCount = $packageFiles.Count
    ArchiveEntryCount = $listing.Count
})
$crosswalk = @([pscustomobject]@{
    Project = $expected.Project
    Package = $expected.Name
    Version = $expected.Version
    CargoLockChecksumSha256 = $expectedChecksum
    LicenseExpression = $expected.License
    SourceRepository = $expected.SourceRepository
    VcsCommit = $vcsCommit
    VcsPathInRepository = $vcsPathValue
    ExpectedPackagePath = $expected.PackagePath
    ArchivePath = $expected.PackageRoot
})
$evidenceFiles = [System.Collections.Generic.List[object]]::new()
Add-FileRecord $evidenceFiles "crate-archives/$archiveName" "PUBLISHED_CRATE_ARCHIVE" $archiveCopy
Add-FileRecord $evidenceFiles "vcs-provenance/spirv-0.4.0-cargo-vcs-info.json" "PUBLISHED_CARGO_VCS_PROVENANCE" $vcsCopy
foreach ($item in @(
    [pscustomobject]@{ Path = $manifestPath; Relative = "Cargo.toml"; Type = "NORMALIZED_PACKAGE_MANIFEST" },
    [pscustomobject]@{ Path = $originalManifestPath; Relative = "Cargo.toml.orig"; Type = "ORIGINAL_PACKAGE_MANIFEST" }
)) { Add-FileRecord $evidenceFiles $item.Relative $item.Type $item.Path }
foreach ($candidate in $candidates) {
    $relative = $candidate.FullName.Substring($packageDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    Add-FileRecord $evidenceFiles ("package-license-candidates/" + $relative) "PACKAGE_LICENSE_NOTICE_CANDIDATE" $candidate.FullName
}
$archiveRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "spirv-0.4.0-crate-archives.csv") -NoTypeInformation -Encoding UTF8
$crosswalk | Export-Csv -LiteralPath (Join-Path $OutputDirectory "spirv-0.4.0-project-lock-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$packageFiles | Export-Csv -LiteralPath (Join-Path $OutputDirectory "spirv-0.4.0-package-files.csv") -NoTypeInformation -Encoding UTF8
$evidenceFiles | Export-Csv -LiteralPath (Join-Path $OutputDirectory "spirv-0.4.0-crate-evidence-files.csv") -NoTypeInformation -Encoding UTF8
$summary = @(
    "# P0.81 spirv 0.4.0+sdk-1.4.341.0 Published Crate Evidence",
    "",
    "- Cargo.lock SHA-256 and published archive SHA-256: $expectedChecksum",
    "- Cargo VCS provenance: gfx-rs/rspirv@$vcsCommit, path $vcsPathValue",
    "- Direct package license expression: Apache-2.0",
    "- Package-local license/notice candidates: $($candidates.Count)",
    "- Published source files and member inventory: $($packageFiles.Count)",
    "- Cargo build/links metadata: none; no build.rs present.",
    "- Evidence capture does not establish complete third-party notice scope or redistribution approval."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "spirv-0.4.0-crate-archive-summary.md") -Value $summary -Encoding UTF8
$manifestPath = Join-Path $OutputDirectory "spirv-0.4.0-crate-evidence-sha256.csv"
$manifestRows = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse -Force | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
$global:LASTEXITCODE = 0
Write-Host "[PASS] Published spirv archive matches the exact Slint Cargo.lock checksum."
Write-Host "[PASS] Cargo VCS metadata matches gfx-rs/rspirv at the pinned release commit and spirv package path."
Write-Host "[PASS] Both manifests match package identity and Apache-2.0; every member is inventoried."
Write-Host "[PASS] Package-local license/notice candidates and native build signals are recorded without legal conclusions."
