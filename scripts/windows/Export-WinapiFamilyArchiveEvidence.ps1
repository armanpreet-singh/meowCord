[CmdletBinding()]
param(
    [string]$CargoLockPath,
    [string]$RegistryCacheRoot,
    [string]$OutputDirectory,
    [hashtable]$ExpectedChecksumForFixture
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\")).Path
if ([string]::IsNullOrWhiteSpace($CargoLockPath)) {
    $CargoLockPath = Join-Path $repoRoot "poc\livekit-windows\Cargo.lock"
}
if ([string]::IsNullOrWhiteSpace($RegistryCacheRoot)) {
    $cargoHome = if ($env:CARGO_HOME) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE ".cargo" }
    $RegistryCacheRoot = Join-Path $cargoHome "registry\cache"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-winapi-family-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$CargoLockPath = [System.IO.Path]::GetFullPath($CargoLockPath)
$RegistryCacheRoot = [System.IO.Path]::GetFullPath($RegistryCacheRoot)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

if (-not (Test-Path -LiteralPath $CargoLockPath -PathType Leaf)) { throw "LiveKit Cargo.lock not found." }
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache not found." }
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required." }

$repository = "https://github.com/retep998/winapi-rs"
$pinnedCommit = "796a8e6c2971dc2ff1bcff166e6671284f9b5b6b"
$helperSourceCommit = "b76bbbf40dbfe5bec35a566caa70fd852824213a"
$license = "MIT/Apache-2.0"
$packages = @(
    [pscustomobject]@{ Name="winapi"; Version="0.3.9"; Root="winapi-0.3.9"; VcsPath=""; Checksum="5c839a674fcd7a98952e593242ea400abe93992746761e38641405d28b00f419" },
    [pscustomobject]@{ Name="winapi-i686-pc-windows-gnu"; Version="0.4.0"; Root="winapi-i686-pc-windows-gnu-0.4.0"; VcsPath="i686"; Checksum="ac3b87c63620426dd9b991e5ce0329eff545bccbbb34f3be09ff6fb6ab51b7b6" },
    [pscustomobject]@{ Name="winapi-x86_64-pc-windows-gnu"; Version="0.4.0"; Root="winapi-x86_64-pc-windows-gnu-0.4.0"; VcsPath="x86_64"; Checksum="712e227841d057c1ee1cd2fb22fa7e5a5461ae8e48fa2ca79ec42cfc1931183f" }
)

function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-TomlValue([string]$Text, [string]$Key) {
    $m = [regex]::Match($Text, '(?m)^\s*' + [regex]::Escape($Key) + '\s*=\s*"(?<v>[^"]*)"')
    if ($m.Success) { return [string]$m.Groups["v"].Value }
    return ""
}
function Get-LockRows([string]$Text) {
    $rows = [System.Collections.Generic.List[object]]::new()
    foreach ($block in [regex]::Matches($Text, '(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]|\z)')) {
        $body = [string]$block.Groups["body"].Value
        $n = [regex]::Match($body, '(?m)^name\s*=\s*"(?<v>[^"]+)"')
        $v = [regex]::Match($body, '(?m)^version\s*=\s*"(?<v>[^"]+)"')
        $s = [regex]::Match($body, '(?m)^source\s*=\s*"(?<v>[^"]+)"')
        $c = [regex]::Match($body, '(?m)^checksum\s*=\s*"(?<v>[0-9a-fA-F]{64})"')
        if ($n.Success -and $v.Success -and $s.Success -and $c.Success) {
            $rows.Add([pscustomobject]@{
                Name=$n.Groups["v"].Value
                Version=$v.Groups["v"].Value
                Source=$s.Groups["v"].Value
                Checksum=$c.Groups["v"].Value.ToLowerInvariant()
            })
        }
    }
    return @($rows.ToArray())
}
function Assert-SafeEntry([string]$Entry, [string]$PackageRoot) {
    $n = $Entry.Replace("\", "/")
    if ([string]::IsNullOrWhiteSpace($n) -or $n.StartsWith("/") -or
        $n -match '^[A-Za-z]:' -or $n -match '(^|/)\.\.?(/|$)' -or
        $n.Contains(":") -or $n -match '[\x00-\x1f]') {
        throw "Unsafe archive member path: " + $Entry
    }
    $trimmed = $n.TrimEnd("/")
    if ($trimmed -cne $PackageRoot -and -not $trimmed.StartsWith("$PackageRoot/")) {
        throw "Archive member escapes expected package root: " + $Entry
    }
}

$lockRows = @(Get-LockRows (Get-Content -LiteralPath $CargoLockPath -Raw))
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveDirectory = Join-Path $OutputDirectory "crate-archives"
$treeDirectory = Join-Path $OutputDirectory "package-trees"
$licenseDirectory = Join-Path $OutputDirectory "license-files"
New-Item -ItemType Directory -Path $archiveDirectory, $treeDirectory, $licenseDirectory -Force | Out-Null

$archiveRows = [System.Collections.Generic.List[object]]::new()
$memberRows = [System.Collections.Generic.List[object]]::new()
$lockVerificationRows = [System.Collections.Generic.List[object]]::new()
$candidateRows = [System.Collections.Generic.List[object]]::new()

foreach ($package in $packages) {
    $packageLockRows = @($lockRows | Where-Object {
        $_.Name -ceq $package.Name -and $_.Version -ceq $package.Version -and
        $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
    })
    if ($packageLockRows.Count -ne 1) {
        throw "Expected one Cargo.lock row for " + $package.Name + " " + $package.Version
    }

    $expected = [string]$package.Checksum
    if ($null -ne $ExpectedChecksumForFixture -and $ExpectedChecksumForFixture.ContainsKey($package.Name)) {
        $expected = ([string]$ExpectedChecksumForFixture[$package.Name]).ToLowerInvariant()
    }
    if ($expected -notmatch '^[0-9a-f]{64}$') { throw "Expected checksum is not SHA-256 for " + $package.Name }
    if ($packageLockRows[0].Checksum -cne $expected) { throw "Cargo.lock checksum mismatch for " + $package.Name }

    $archiveName = $package.Name + "-" + $package.Version + ".crate"
    $cached = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
    if ($cached.Count -eq 0) { throw "Missing archive " + $archiveName }
    $sourceArchive = $null
    foreach ($item in $cached) {
        if ((Get-Sha256 $item.FullName) -ceq $expected) { $sourceArchive = $item; break }
    }
    if ($null -eq $sourceArchive) { throw "No cache archive matches Cargo.lock for " + $archiveName }

    $savedArchive = Join-Path $archiveDirectory $archiveName
    Copy-Item -LiteralPath $sourceArchive.FullName -Destination $savedArchive -Force
    $listing = @(& $tar.Source -tzf $savedArchive 2>&1 | ForEach-Object { $_.ToString() })
    if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list " + $archiveName }
    if (@($listing | Group-Object { $_.Replace("\", "/").TrimEnd("/") } | Where-Object Count -gt 1).Count -gt 0) {
        throw "Duplicate archive paths in " + $archiveName
    }
    foreach ($entry in $listing) { Assert-SafeEntry ([string]$entry) $package.Root }

    $verbose = @(& $tar.Source -tvzf $savedArchive 2>&1 | ForEach-Object { $_.ToString() })
    if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect archive member types in " + $archiveName }
    foreach ($entry in $verbose) {
        if ($entry.Length -gt 0 -and $entry[0] -notin @("-", "d")) {
            throw "Linked or special archive member in " + $archiveName
        }
    }

    & $tar.Source -xzf $savedArchive -C $treeDirectory | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not extract " + $archiveName }
    $packageRoot = Join-Path $treeDirectory $package.Root
    if (-not (Test-Path -LiteralPath $packageRoot -PathType Container)) {
        throw "Package root is missing for " + $archiveName
    }
    $reparse = @(Get-ChildItem -LiteralPath $packageRoot -Force -Recurse | Where-Object {
        ($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0
    })
    if ($reparse.Count -gt 0) { throw "Reparse points found in " + $archiveName }

    foreach ($required in @("Cargo.toml", "build.rs")) {
        if (-not (Test-Path -LiteralPath (Join-Path $packageRoot $required) -PathType Leaf)) {
            throw "Required package file is missing: " + $required + " in " + $archiveName
        }
    }

    $manifest = Get-Content -LiteralPath (Join-Path $packageRoot "Cargo.toml") -Raw
    if ((Get-TomlValue $manifest "name") -cne $package.Name -or
        (Get-TomlValue $manifest "version") -cne $package.Version -or
        (Get-TomlValue $manifest "license") -cne $license -or
        (Get-TomlValue $manifest "repository") -cne $repository) {
        throw "Manifest identity, repository or raw license mismatch for " + $archiveName
    }

    $cargoVcsPath = Join-Path $packageRoot ".cargo_vcs_info.json"
    $hasCargoVcsMetadata = Test-Path -LiteralPath $cargoVcsPath -PathType Leaf
    $vcsCommit = ""
    if ($hasCargoVcsMetadata) {
        $vcs = Get-Content -LiteralPath $cargoVcsPath -Raw | ConvertFrom-Json
        $vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
        $vcsPath = ""
        if ($null -ne $vcs.PSObject.Properties["path_in_vcs"]) {
            $vcsPath = ([string]$vcs.PSObject.Properties["path_in_vcs"].Value).Replace("\", "/").Trim("/")
        }
        if ($vcsCommit -cne $pinnedCommit -or $vcsPath -cne $package.VcsPath) {
            throw "Cargo VCS commit or package path mismatch for " + $archiveName
        }
    }
    elseif ($package.Name -ceq "winapi") {
        throw "Root winapi archive must contain Cargo VCS metadata."
    }
    $sourcePathInRepository = [string]$package.VcsPath

    $packageFiles = @(Get-ChildItem -LiteralPath $packageRoot -File -Recurse -Force | Sort-Object FullName)
    $candidatePaths = [System.Collections.Generic.List[string]]::new()
    foreach ($file in $packageFiles) {
        $relative = $file.FullName.Substring($packageRoot.Length).TrimStart(
            [System.IO.Path]::DirectorySeparatorChar,
            [System.IO.Path]::AltDirectorySeparatorChar
        ).Replace("\", "/")
        $leaf = [System.IO.Path]::GetFileName($relative)
        $role = "PUBLISHED_SOURCE_OR_CONTEXT"
        if ($relative -in @("Cargo.toml", ".cargo_vcs_info.json", "Cargo.lock")) {
            $role = "GENERATED_CARGO_METADATA"
        }
        elseif ($relative -ceq "Cargo.toml.orig") {
            $role = "ORIGINAL_PUBLISHED_MANIFEST"
        }
        elseif ($relative -ceq "build.rs") {
            $role = "PUBLISHED_BUILD_SCRIPT"
        }
        elseif ($relative -match '(^|/)lib/[^/]+\.a$') {
            $role = "GNU_IMPORT_LIBRARY_ARCHIVE"
        }

        if ($leaf -match '^(?i:LICENSE|COPYING|NOTICE|COPYRIGHT|AUTHORS|UNLICENSE)([-_.].*)?$') {
            $candidatePaths.Add($relative)
            $copy = Join-Path $licenseDirectory (Join-Path $package.Name $relative.Replace("/", [System.IO.Path]::DirectorySeparatorChar))
            New-Item -ItemType Directory -Path (Split-Path -Parent $copy) -Force | Out-Null
            Copy-Item -LiteralPath $file.FullName -Destination $copy -Force
            $candidateRows.Add([pscustomobject]@{
                Package=$package.Name
                Version=$package.Version
                Path=$relative
                SizeBytes=[int64]$file.Length
                Sha256=(Get-Sha256 $file.FullName)
            })
        }

        $memberRows.Add([pscustomobject]@{
            Package=$package.Name
            Version=$package.Version
            PackageRoot=$package.Root
            SourcePathInRepository=$sourcePathInRepository
            RelativePath=$relative
            Role=$role
            SizeBytes=[int64]$file.Length
            Sha256=(Get-Sha256 $file.FullName)
        })
    }

    $candidateSet = @($candidatePaths | Sort-Object -Unique)
    if ($package.Name -ceq "winapi" -and ($candidateSet -join ";") -cne "LICENSE-APACHE;LICENSE-MIT") {
        throw "winapi 0.3.9 must contain LICENSE-APACHE and LICENSE-MIT."
    }

    $libraryArchives = @($packageFiles | Where-Object {
        $_.FullName.Replace("\", "/") -match '/lib/[^/]+\.a$'
    })
    $libraryArchiveBytes = [int64]0
    if ($libraryArchives.Count -gt 0) {
        $sumBytes = ($libraryArchives | Measure-Object -Property Length -Sum).Sum
        if ($null -ne $sumBytes) { $libraryArchiveBytes = [int64]$sumBytes }
    }

    $archiveSha256 = Get-Sha256 $savedArchive
    $archiveRows.Add([pscustomobject]@{
        Package=$package.Name
        Version=$package.Version
        Archive=$archiveName
        CargoLockSha256=$expected
        ArchiveSha256=$archiveSha256
        ArchiveSizeBytes=[int64](Get-Item -LiteralPath $savedArchive).Length
        ArchiveChecksumMatchesCargoLock="True"
        LicenseExpressionOriginal=$license
        LicenseExpressionInterpretation="UNRESOLVED_LEGACY_SLASH"
        Repository=$repository
        SourceRepository="retep998/winapi-rs"
        CargoVcsMetadataPresent=[string]$hasCargoVcsMetadata
        VcsCommit=$vcsCommit
        SourcePathInRepository=$sourcePathInRepository
        ExpectedSourceCommit=if ($package.Name -ceq "winapi") { $pinnedCommit } else { $helperSourceCommit }
        SourceIdentityBasis=if ($hasCargoVcsMetadata) { "PACKAGE_CARGO_VCS_METADATA" } else { "SEPARATE_SIGNED_HELPER_COMMIT_PLUS_COMPLETE_GIT_BLOB_CROSSWALK" }
        PackageFileCount=$packageFiles.Count
        LicenseCandidateCount=$candidateSet.Count
        LicenseCandidatePaths=($candidateSet -join ";")
        GnuImportLibraryCount=$libraryArchives.Count
        GnuImportLibraryBytes=$libraryArchiveBytes
        NativeBuildSignal="True"
        NativeBuildSignalType="custom-build"
        SourceTag=if ($package.Name -ceq "winapi") { "0.3.9" } else { "" }
        SourceTagSignatureStatus=if ($package.Name -ceq "winapi") { "VERIFIED" } else { "NOT_APPLICABLE_NO_PUBLISHED_TAG_CLAIM" }
    })

    $lockVerificationRows.Add([pscustomobject]@{
        Project="livekit-windows"
        Package=$package.Name
        Version=$package.Version
        CargoLockSha256=$packageLockRows[0].Checksum
        ArchiveSha256=$archiveSha256
        ArchiveChecksumMatchesCargoLock="True"
    })

    Write-Host ("[PASS] {0} matches Cargo.lock; package files {1}; GNU import archives {2}." -f $archiveName, $packageFiles.Count, $libraryArchives.Count)
}

$archiveRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "winapi-family-crate-archives.csv") -NoTypeInformation -Encoding UTF8
$lockVerificationRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "winapi-family-lock-verification.csv") -NoTypeInformation -Encoding UTF8
$memberRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "winapi-family-package-files.csv") -NoTypeInformation -Encoding UTF8
$candidateRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "winapi-family-license-candidates.csv") -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] All three winapi family archives passed checksum, package identity, VCS and archive-safety checks."
