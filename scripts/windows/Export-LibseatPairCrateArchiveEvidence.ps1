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
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-libseat-pair-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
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
if ($null -eq $tarCommand) { throw "tar.exe is required to inspect Cargo .crate archives." }

$expectedPackages = @(
    [pscustomobject]@{
        Project = "slint-tokio"; Name = "libseat"; Version = "0.2.4"
        Checksum = "6656c69b6e0366ffb83faa232f3e4fda5fc91161722d140f2c95ce2e90b1ef31"
        License = "MIT"; RepositoryUrl = "https://github.com/PolyMeilex/libseat-rs"
        SourceRepository = "PolyMeilex/libseat-rs"; VcsCommit = "00a7f14ae1cac8e475ec90bfdfb05884f53e1d0c"
        VcsPath = ""; PackageRoot = "libseat-0.2.4"; UpstreamPackagePath = ""
    },
    [pscustomobject]@{
        Project = "slint-tokio"; Name = "libseat-sys"; Version = "0.2.0"
        Checksum = "e8a484fa48be5f62a8d3ffed767779d0ab808cfead91de98ef4362d469097dfb"
        License = "MIT"; RepositoryUrl = "https://github.com/PolyMeilex/libseat-rs"
        SourceRepository = "PolyMeilex/libseat-rs"; VcsCommit = "cfc67eeb449b5a034a192a2fa8d23ca44d59832d"
        VcsPath = "libseat-sys"; PackageRoot = "libseat-sys-0.2.0"; UpstreamPackagePath = "libseat-sys"
    }
)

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
                Project = $Project; Name = $n.Groups["v"].Value; Version = $v.Groups["v"].Value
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
    if ($path.TrimEnd("/") -ne $Root -and -not $path.StartsWith("$Root/", [StringComparison]::Ordinal)) {
        throw "Cargo archive entry is outside expected package root: $Entry"
    }
}
function Add-FileRecord([System.Collections.Generic.List[object]]$Rows, $Expected, [string]$Type, [string]$Relative, [string]$Path) {
    $item = Get-Item -LiteralPath $Path
    $Rows.Add([pscustomobject]@{
        Project = $Expected.Project; Package = $Expected.Name; Version = $Expected.Version
        EvidenceType = $Type; RelativePath = $Relative
        SizeBytes = [int64]$item.Length; Sha256 = Get-Sha256 $Path
    })
}

$locks = @(
    Get-LockRows -Path $LiveKitCargoLockPath -Project "livekit-windows"
    Get-LockRows -Path $SlintCargoLockPath -Project "slint-tokio"
)
foreach ($expected in $expectedPackages) {
    $lockMatches = @($locks | Where-Object {
        $_.Name -ceq $expected.Name -and $_.Version -ceq $expected.Version -and $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
    })
    if ($lockMatches.Count -ne 1 -or $lockMatches[0].Project -cne "slint-tokio" -or $lockMatches[0].Checksum -cne $expected.Checksum) {
        throw "Missing or mismatched unique Slint lock row for $($expected.Name) $($expected.Version)."
    }
    if (@($locks | Where-Object { $_.Project -eq "livekit-windows" -and $_.Name -ceq $expected.Name -and $_.Version -ceq $expected.Version }).Count -ne 0) {
        throw "Selected package unexpectedly appears in LiveKit Cargo.lock: $($expected.Name)."
    }
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveRows = [System.Collections.Generic.List[object]]::new()
$crosswalkRows = [System.Collections.Generic.List[object]]::new()
$evidenceRows = [System.Collections.Generic.List[object]]::new()
$packageFileRows = [System.Collections.Generic.List[object]]::new()

foreach ($expected in $expectedPackages) {
    $archiveName = "$($expected.Name)-$($expected.Version).crate"
    $candidates = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
    if ($candidates.Count -eq 0) { throw "Missing cached Cargo archive: $archiveName. Run cargo fetch --locked first." }
    $archive = $null
    foreach ($candidate in $candidates) {
        if ((Get-Sha256 $candidate.FullName) -ceq $expected.Checksum) { $archive = $candidate; break }
    }
    if ($null -eq $archive) { throw "No archive matches Cargo.lock checksum for $archiveName." }

    $listing = @(& $tarCommand.Source -tzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
    if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list $archiveName." }
    foreach ($entry in $listing) { Assert-SafeEntry -Entry ([string]$entry) -Root $expected.PackageRoot }
    $verbose = @(& $tarCommand.Source -tvzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
    if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect entry types in $archiveName." }
    foreach ($entry in $verbose) {
        if ($entry.Length -gt 0 -and $entry[0] -notin @("-", "d")) {
            throw ("Non-regular archive entry in {0}: {1}" -f $archiveName, $entry)
        }
    }

    $temp = Join-Path ([IO.Path]::GetTempPath()) ("meowCord-libseat-" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $temp -Force | Out-Null
    try {
        & $tarCommand.Source -xzf $archive.FullName -C $temp | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Extraction failed for $archiveName." }
        $package = Join-Path $temp $expected.PackageRoot
        if (-not (Test-Path -LiteralPath $package -PathType Container)) { throw "Missing expected package root $($expected.PackageRoot)." }
        if (@(Get-ChildItem -LiteralPath $package -Force -Recurse | Where-Object { ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0 }).Count -gt 0) {
            throw "Extracted package contains a reparse point: $archiveName"
        }
        $manifest = Join-Path $package "Cargo.toml"
        $vcsFile = Join-Path $package ".cargo_vcs_info.json"
        $build = Join-Path $package "build.rs"
        $lib = Join-Path (Join-Path $package "src") "lib.rs"
        foreach ($required in @($manifest, $vcsFile, $build, $lib)) {
            if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
                throw ("Required file missing in {0}: {1}" -f $archiveName, $required)
            }
        }
        $manifestText = Get-Content -LiteralPath $manifest -Raw
        if ((Get-TomlString $manifestText "name") -cne $expected.Name -or
            (Get-TomlString $manifestText "version") -cne $expected.Version -or
            (Get-TomlString $manifestText "license") -cne $expected.License -or
            (Get-TomlString $manifestText "repository") -cne $expected.RepositoryUrl -or
            -not [string]::IsNullOrEmpty((Get-TomlString $manifestText "license-file"))) {
            throw "Published Cargo.toml identity or license metadata mismatch for $archiveName."
        }
        $vcs = Get-Content -LiteralPath $vcsFile -Raw | ConvertFrom-Json
        $actualCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
        if ($actualCommit -cne $expected.VcsCommit) {
            throw "Cargo VCS commit mismatch for $archiveName. Expected $($expected.VcsCommit), found $actualCommit."
        }
        $pathProperty = $vcs.PSObject.Properties["path_in_vcs"]
        $actualPath = if ($null -ne $pathProperty) { ([string]$pathProperty.Value).Trim().Trim("/") } else { "" }
        if ([string]::IsNullOrWhiteSpace($expected.VcsPath)) {
            if (-not [string]::IsNullOrWhiteSpace($actualPath) -and $actualPath -notin @(".", "/")) {
                throw "Unexpected Cargo VCS path for root crate $($expected.Name): $actualPath"
            }
        }
        elseif (-not [string]::IsNullOrWhiteSpace($actualPath) -and $actualPath -cne $expected.VcsPath) {
            throw "Cargo VCS path mismatch for $($expected.Name): $actualPath"
        }
        $pathStatus = if ($null -eq $pathProperty) { "NOT_RECORDED" } elseif ([string]::IsNullOrWhiteSpace($actualPath)) { "EMPTY" } else { "PRESENT" }

        $buildText = Get-Content -LiteralPath $build -Raw
        if ($expected.Name -eq "libseat" -and
            ($buildText -notmatch 'pkg_config::probe_library\("libseat"\)' -or $buildText -notmatch 'cc::Build::new\(\)' -or $buildText -notmatch 'log_handler/log_handler\.c')) {
            throw "Unexpected libseat native build script boundary."
        }
        if ($expected.Name -eq "libseat-sys" -and
            ($buildText -notmatch 'pkg_config::probe_library\("libseat"\)' -or $buildText -notmatch 'feature\s*=\s*"use_bindgen"')) {
            throw "Unexpected libseat-sys native build script boundary."
        }

        $outTree = Join-Path $OutputDirectory "package-tree/$($expected.Name)-$($expected.Version)"
        New-Item -ItemType Directory -Path (Split-Path -Parent $outTree) -Force | Out-Null
        Copy-Item -LiteralPath $package -Destination $outTree -Recurse -Force
        # GitHub artifact upload excludes hidden path names by default. The original
        # .cargo_vcs_info.json is preserved separately under vcs-provenance/, and
        # hidden source files such as .gitignore are captured by the source crosswalk.
        # Remove only hidden duplicates from the extracted package-tree snapshot so
        # the published SHA-256 manifest matches the ZIP artifact contents.
        $hiddenSnapshotFiles = @(Get-ChildItem -LiteralPath $outTree -Force -File -Recurse | Where-Object { $_.Name.StartsWith(".") })
        foreach ($hiddenSnapshotFile in $hiddenSnapshotFiles) {
            Remove-Item -LiteralPath $hiddenSnapshotFile.FullName -Force
        }
        $outArchive = Join-Path $OutputDirectory "crate-archives/$archiveName"
        New-Item -ItemType Directory -Path (Split-Path -Parent $outArchive) -Force | Out-Null
        Copy-Item -LiteralPath $archive.FullName -Destination $outArchive -Force
        $vcsName = "$($expected.Name)-$($expected.Version)-cargo-vcs-info.json"
        $outVcs = Join-Path $OutputDirectory "vcs-provenance/$vcsName"
        New-Item -ItemType Directory -Path (Split-Path -Parent $outVcs) -Force | Out-Null
        Copy-Item -LiteralPath $vcsFile -Destination $outVcs -Force

        $candidatePattern = '^(?i:LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE|AUTHORS?)(?:[-_.](?i:MIT|APACHE|BSD|GPL(?:V?2|V?3)?|LGPL(?:V?2|V?3)?|MPL|LESSER|LIB|THIRD[-_]PARTY|3RD[-_]PARTY|SPDX|TXT|MD|RST|HTML))?(?i:\.(?:txt|md|rst|html|spdx))?$'
        $candidatesLocal = @(Get-ChildItem -LiteralPath $package -File -Recurse | Where-Object { $_.Name -match $candidatePattern } | Sort-Object FullName)
        $candidatePaths = @($candidatesLocal | ForEach-Object { $_.FullName.Substring($package.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/") })

        $filesLocal = @(Get-ChildItem -LiteralPath $package -File -Recurse | Sort-Object FullName)
        foreach ($file in $filesLocal) {
            $relative = $file.FullName.Substring($package.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
            $upstream = if ([string]::IsNullOrWhiteSpace($expected.UpstreamPackagePath)) { $relative } else { "$($expected.UpstreamPackagePath)/$relative" }
            $role = if ($relative -eq "Cargo.toml") { "CARGO_MANIFEST_NORMALIZED" } elseif ($relative -eq "Cargo.toml.orig") { "CARGO_MANIFEST_ORIGINAL" } elseif ($relative -eq ".cargo_vcs_info.json") { "CARGO_VCS_METADATA" } else { "UPSTREAM_SOURCE_FILE" }
            $item = Get-Item -LiteralPath $file.FullName
            $packageFileRows.Add([pscustomobject]@{
                Project = $expected.Project; Package = $expected.Name; Version = $expected.Version
                ArchiveRelativePath = $relative; UpstreamRepository = $expected.SourceRepository
                UpstreamCommit = $expected.VcsCommit; UpstreamPackagePath = $expected.UpstreamPackagePath
                UpstreamPath = $upstream; Role = $role; SizeBytes = [int64]$item.Length; Sha256 = Get-Sha256 $file.FullName
            })
        }
        foreach ($candidate in $candidatesLocal) {
            $relative = $candidate.FullName.Substring($package.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
            Add-FileRecord $evidenceRows $expected "LICENSE_OR_NOTICE_FILE" "package-tree/$($expected.Name)-$($expected.Version)/$relative" $candidate.FullName
        }

        $archiveRows.Add([pscustomobject]@{
            Project = $expected.Project; Package = $expected.Name; Version = $expected.Version
            CargoLockChecksumSha256 = $expected.Checksum; ArchiveSha256 = Get-Sha256 $archive.FullName
            ArchiveSizeBytes = [int64](Get-Item -LiteralPath $archive.FullName).Length
            ArchiveChecksumMatchesCargoLock = "True"; ProjectLockfileCount = 1
            NormalizedManifestLicense = (Get-TomlString $manifestText "license")
            ExpectedLicenseExpression = $expected.License; RepositoryUrl = $expected.RepositoryUrl
            SourceRepository = $expected.SourceRepository; VcsCommit = $actualCommit
            VcsPathInRepository = $actualPath; VcsPathMetadataStatus = $pathStatus
            ExpectedUpstreamPackagePath = $expected.UpstreamPackagePath
            CandidateLicenseNoticeFileCount = $candidatesLocal.Count; CandidatePaths = ($candidatePaths -join "; ")
            NativeBuildSignal = "YES"; BuildScriptPresent = "True"
            PackageFileCount = $filesLocal.Count; ArchiveEntryCount = $listing.Count
        })
        $crosswalkRows.Add([pscustomobject]@{
            Project = $expected.Project; Package = $expected.Name; Version = $expected.Version
            CargoLockChecksumSha256 = $expected.Checksum; LicenseExpression = $expected.License
            SourceRepository = $expected.SourceRepository; VcsCommit = $actualCommit
            VcsPathInRepository = $actualPath; VcsPathMetadataStatus = $pathStatus
            ExpectedUpstreamPackagePath = $expected.UpstreamPackagePath
        })
        Add-FileRecord $evidenceRows $expected "PUBLISHED_CRATE_ARCHIVE" "crate-archives/$archiveName" $outArchive
        Add-FileRecord $evidenceRows $expected "PUBLISHED_PACKAGE_MANIFEST" "package-tree/$($expected.Name)-$($expected.Version)/Cargo.toml" $manifest
        Add-FileRecord $evidenceRows $expected "PUBLISHED_CARGO_VCS_PROVENANCE" "vcs-provenance/$vcsName" $outVcs
        Add-FileRecord $evidenceRows $expected "PUBLISHED_BUILD_SCRIPT" "package-tree/$($expected.Name)-$($expected.Version)/build.rs" $build
        Add-FileRecord $evidenceRows $expected "PUBLISHED_LIBRARY_SOURCE" "package-tree/$($expected.Name)-$($expected.Version)/src/lib.rs" $lib
    }
    finally {
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
    }
}

if ($archiveRows.Count -ne 2 -or $crosswalkRows.Count -ne 2) { throw "Expected two separate selected package archive rows." }
$archiveRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "libseat-pair-crate-archives.csv") -NoTypeInformation -Encoding UTF8
$crosswalkRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "libseat-pair-project-lock-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$evidenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "libseat-pair-crate-evidence-files.csv") -NoTypeInformation -Encoding UTF8
$packageFileRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "libseat-pair-package-files.csv") -NoTypeInformation -Encoding UTF8

$summary = @(
    "# P0.75 libseat 0.2.4 and libseat-sys 0.2.0 Published Archive Evidence", "",
    "- Slint Cargo.lock rows: two, one per selected package.",
    "- LiveKit Cargo.lock rows: zero for the selected package identities.",
    "- Both archive checksums and embedded Cargo VCS commits are checked independently.",
    "- Both normalized Cargo manifests declare MIT and the PolyMeilex/libseat-rs repository.",
    "- Both packages contain build.rs and have native build/link signals.",
    "- Package-local license/notice candidates are captured separately from repository context.",
    "- libseat root source candidate: $($expectedPackages[0].VcsCommit).",
    "- libseat-sys subdirectory source candidate: $($expectedPackages[1].VcsCommit).",
    "",
    "Shared repository identity does not make these published crate archives the same package source. Both P0.17 rows remain OPEN; no legal clearance is inferred."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "libseat-pair-crate-archive-summary.md") -Value $summary -Encoding UTF8

$manifestPath = Join-Path $OutputDirectory "libseat-pair-crate-evidence-sha256.csv"
$manifestRows = [System.Collections.Generic.List[object]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath = $relative; SizeBytes = [int64]$file.Length; Sha256 = Get-Sha256 $file.FullName })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8

Write-Host "[PASS] libseat 0.2.4 and libseat-sys 0.2.0 each match one exact Slint Cargo.lock checksum."
Write-Host "[PASS] Published Cargo VCS commits are checked separately against package-specific immutable pins."
Write-Host "[PASS] Both manifests, build scripts, package files and package-local notice candidates are captured."
Write-Host "[PASS] Package archives and source-path evidence remain separate for both crates."
Write-Host "[PASS] P0.17 review rows remain OPEN; no legal clearance is inferred."
