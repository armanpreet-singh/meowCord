[CmdletBinding()]
param(
    [string]$CargoLockPath,
    [string]$RegistryCacheRoot,
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if ([string]::IsNullOrWhiteSpace($CargoLockPath)) {
    $CargoLockPath = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock"
}
if ([string]::IsNullOrWhiteSpace($RegistryCacheRoot)) {
    $cargoHome = if (-not [string]::IsNullOrWhiteSpace($env:CARGO_HOME)) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE ".cargo" }
    $RegistryCacheRoot = Join-Path $cargoHome "registry\cache"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-lyon-crate-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}

$CargoLockPath = [System.IO.Path]::GetFullPath($CargoLockPath)
$RegistryCacheRoot = [System.IO.Path]::GetFullPath($RegistryCacheRoot)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
if (-not (Test-Path -LiteralPath $CargoLockPath -PathType Leaf)) { throw "Cargo.lock not found: $CargoLockPath" }
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache not found: $RegistryCacheRoot" }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required to inspect Cargo .crate archives on this Windows runner." }

$expectedPackages = @(
    [pscustomobject]@{ Name="lyon_algorithms"; Version="1.0.22"; License="MIT OR Apache-2.0"; Repository="nical/lyon"; NativeBuildSignal="NO_P0_17_SIGNAL_RECORDED" },
    [pscustomobject]@{ Name="lyon_extra"; Version="1.1.0"; License="MIT OR Apache-2.0"; Repository="nical/lyon"; NativeBuildSignal="NO_P0_17_SIGNAL_RECORDED" },
    [pscustomobject]@{ Name="lyon_geom"; Version="1.0.20"; License="MIT OR Apache-2.0"; Repository="nical/lyon"; NativeBuildSignal="NO_P0_17_SIGNAL_RECORDED" },
    [pscustomobject]@{ Name="lyon_path"; Version="1.0.19"; License="MIT OR Apache-2.0"; Repository="nical/lyon"; NativeBuildSignal="NO_P0_17_SIGNAL_RECORDED" }
)
)

function Get-Sha256 {
    param([Parameter(Mandatory = $true)][string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-LockfilePackages {
    param([Parameter(Mandatory = $true)][string]$Path)
    $lockText = Get-Content -LiteralPath $Path -Raw
    $blocks = [regex]::Matches($lockText, '(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]\s*|\z)')
    $records = New-Object System.Collections.Generic.List[object]
    foreach ($block in $blocks) {
        $body = [string]$block.Groups["body"].Value
        $nameMatch = [regex]::Match($body, '(?m)^name\s*=\s*"(?<value>[^"]+)"\s*$')
        $versionMatch = [regex]::Match($body, '(?m)^version\s*=\s*"(?<value>[^"]+)"\s*$')
        $sourceMatch = [regex]::Match($body, '(?m)^source\s*=\s*"(?<value>[^"]+)"\s*$')
        $checksumMatch = [regex]::Match($body, '(?m)^checksum\s*=\s*"(?<value>[0-9a-fA-F]{64})"\s*$')
        if (-not $nameMatch.Success -or -not $versionMatch.Success) { continue }
        $records.Add([pscustomobject]@{
            Name = [string]$nameMatch.Groups["value"].Value
            Version = [string]$versionMatch.Groups["value"].Value
            Source = if ($sourceMatch.Success) { [string]$sourceMatch.Groups["value"].Value } else { "" }
            Checksum = if ($checksumMatch.Success) { [string]$checksumMatch.Groups["value"].Value.ToLowerInvariant() } else { "" }
        })
    }
    return $records.ToArray()
}
function Get-TomlSection {
    param([string]$Text, [string]$Section)
    $escaped = [regex]::Escape($Section)
    $match = [regex]::Match($Text, "(?ms)^\[$escaped\]\s*(?<body>.*?)(?=^\[|\z)")
    if ($match.Success) { return [string]$match.Groups["body"].Value }
    return ""
}
function Get-TomlString {
    param([string]$Text, [string]$Section, [string]$Key)
    $body = Get-TomlSection -Text $Text -Section $Section
    $escapedKey = [regex]::Escape($Key)
    $match = [regex]::Match($body, "(?m)^\s*$escapedKey\s*=\s*""(?<value>[^""]+)""\s*(?:#.*)?$")
    if ($match.Success) { return [string]$match.Groups["value"].Value }
    return ""
}
function Assert-SafeRelativePath {
    param([string]$Path, [string]$Description)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.Trim("/") -eq ".") { return "" }
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "$Description is not a safe repository-relative path: '$Path'."
    }
    if ($normalized -match '[\x00-\x1f]') { throw "$Description contains a control character." }
    return $normalized.Trim("/")
}
function Assert-SafeCrateEntry {
    param([string]$EntryName, [string]$ExpectedRoot)
    $normalized = $EntryName.Replace("\", "/")
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "Unsafe path in Cargo crate archive: '$EntryName'."
    }
    if ($normalized.TrimEnd("/") -ne $ExpectedRoot -and -not $normalized.StartsWith("$ExpectedRoot/", [System.StringComparison]::Ordinal)) {
        throw "Cargo crate archive entry '$EntryName' is outside expected package root '$ExpectedRoot'."
    }
}
function Copy-EvidenceFile {
    param(
        [string]$SourcePath,
        [string]$DestinationDirectory,
        [string]$RelativePath,
        [string]$PackageName,
        [string]$PackageVersion,
        [string]$PackageId,
        [string]$EvidenceType,
        [System.Collections.Generic.List[object]]$Records
    )
    $destination = Join-Path $DestinationDirectory $RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
    New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
    Copy-Item -LiteralPath $SourcePath -Destination $destination -Force
    $Records.Add([pscustomobject]@{
        Package = $PackageName
        Version = $PackageVersion
        PackageId = $PackageId
        EvidenceType = $EvidenceType
        RelativePath = $RelativePath
        ArtifactPath = $destination
        SizeBytes = [int64](Get-Item -LiteralPath $destination).Length
        Sha256 = Get-Sha256 -Path $destination
    })
}
function Get-GitHubRepository {
    param([string]$RepositoryUrl)
    $match = [regex]::Match($RepositoryUrl.Trim(), '^https://github\.com/(?<slug>[^/\s]+/[^/\s]+?)(?:\.git)?/?$', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    if (-not $match.Success) { throw "Package repository must be a GitHub HTTPS repository URL; found '$RepositoryUrl'." }
    return $match.Groups["slug"].Value.TrimEnd("/")
}

$lockRecords = Get-LockfilePackages -Path $CargoLockPath
$archiveRows = New-Object System.Collections.Generic.List[object]
$evidenceRows = New-Object System.Collections.Generic.List[object]
$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-lyon-crate-inspect-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null

try {
    foreach ($expected in $expectedPackages) {
        $locked = @($lockRecords | Where-Object {
            $_.Name -ceq $expected.Name -and
            $_.Version -ceq $expected.Version -and
            $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
        })
        if ($locked.Count -ne 1) { throw "Expected exactly one crates.io lock entry for $($expected.Name) $($expected.Version); found $($locked.Count)." }
        if ([string]::IsNullOrWhiteSpace($locked[0].Checksum)) { throw "Cargo.lock has no registry checksum for $($expected.Name) $($expected.Version)." }

        $archiveName = "$($expected.Name)-$($expected.Version).crate"
        $archiveCandidates = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
        if ($archiveCandidates.Count -eq 0) { throw "Exact Cargo registry archive is missing from cache: $archiveName. Run cargo fetch --locked first." }
        $archive = $null
        foreach ($candidate in $archiveCandidates) {
            if ((Get-Sha256 -Path $candidate.FullName) -ceq $locked[0].Checksum) { $archive = $candidate; break }
        }
        if ($null -eq $archive) { throw "No cached copy of $archiveName matches Cargo.lock SHA-256 $($locked[0].Checksum)." }

        $packageRoot = "$($expected.Name)-$($expected.Version)"
        $listing = @(& $tarCommand.Source -tzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
        $listExitCode = $LASTEXITCODE
        if ($listExitCode -ne 0 -or $listing.Count -eq 0) { throw "Could not list Cargo archive '$archiveName'; tar exit code $listExitCode." }
        foreach ($entryName in $listing) { Assert-SafeCrateEntry -EntryName ([string]$entryName) -ExpectedRoot $packageRoot }

        $verboseListing = @(& $tarCommand.Source -tvzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
        $verboseExitCode = $LASTEXITCODE
        if ($verboseExitCode -ne 0 -or $verboseListing.Count -eq 0) { throw "Could not inspect entry types in '$archiveName'; tar exit code $verboseExitCode." }
        foreach ($entry in $verboseListing) {
            if ($entry.Length -gt 0 -and $entry[0] -notin @("-", "d")) { throw "Cargo archive '$archiveName' contains non-regular entry type: $entry" }
        }

        $staging = Join-Path $tempRoot ([guid]::NewGuid().ToString("N"))
        New-Item -ItemType Directory -Path $staging -Force | Out-Null
        & $tarCommand.Source -xzf $archive.FullName -C $staging | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Extraction failed for '$archiveName' with tar exit code $LASTEXITCODE." }
        $packageDirectory = Join-Path $staging $packageRoot
        if (-not (Test-Path -LiteralPath $packageDirectory -PathType Container)) { throw "Expected package root '$packageRoot' missing from '$archiveName'." }
        $reparseEntries = @(Get-ChildItem -LiteralPath $packageDirectory -Force -Recurse | Where-Object { ($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0 })
        if ($reparseEntries.Count -gt 0) { throw "Extracted archive '$archiveName' contains reparse-point entries." }

        $cargoToml = Join-Path $packageDirectory "Cargo.toml"
        if (-not (Test-Path -LiteralPath $cargoToml -PathType Leaf)) { throw "Published archive '$archiveName' has no normalized Cargo.toml." }
        $manifestText = Get-Content -LiteralPath $cargoToml -Raw
        $name = Get-TomlString -Text $manifestText -Section "package" -Key "name"
        $version = Get-TomlString -Text $manifestText -Section "package" -Key "version"
        $license = Get-TomlString -Text $manifestText -Section "package" -Key "license"
        $repositoryUrl = Get-TomlString -Text $manifestText -Section "package" -Key "repository"
        if ($name -cne $expected.Name -or $version -cne $expected.Version -or $license -cne $expected.License) {
            throw "Published Cargo.toml identity/license mismatch for '$archiveName'. Expected $($expected.Name) $($expected.Version) $($expected.License); found $name $version $license."
        }
        $repository = Get-GitHubRepository -RepositoryUrl $repositoryUrl
        if ($repository -cne $expected.Repository) { throw "Published repository identity mismatch for '$archiveName': expected $($expected.Repository), found $repository." }

        $vcsPath = Join-Path $packageDirectory ".cargo_vcs_info.json"
        if (-not (Test-Path -LiteralPath $vcsPath -PathType Leaf)) {
            throw "Published archive '$archiveName' has no .cargo_vcs_info.json; exact upstream source provenance cannot be pinned."
        }
        $vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
        $vcsCommit = [string]$vcs.git.sha1
        if ($vcsCommit -notmatch '^[0-9a-fA-F]{40}$') { throw "Invalid Cargo VCS commit in '$archiveName': '$vcsCommit'." }
        $vcsRelativePath = Assert-SafeRelativePath -Path ([string]$vcs.path_in_vcs) -Description "Cargo VCS path"
        if ([string]::IsNullOrWhiteSpace([string]$vcs.git.sha1)) { throw "Missing Cargo VCS git.sha1 in '$archiveName'." }

        $packageId = "registry+https://github.com/rust-lang/crates.io-index#$($expected.Name)@$($expected.Version)"
        $archiveOutput = Join-Path $OutputDirectory "crate-archives"
        Copy-EvidenceFile -SourcePath $archive.FullName -DestinationDirectory $archiveOutput -RelativePath $archiveName -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "PUBLISHED_CRATE_ARCHIVE" -Records $evidenceRows

        $packageOutput = Join-Path (Join-Path $OutputDirectory "package-evidence") $packageRoot
        Copy-EvidenceFile -SourcePath $cargoToml -DestinationDirectory (Join-Path $packageOutput "normalized-manifest") -RelativePath "Cargo.toml" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "NORMALIZED_PACKAGE_MANIFEST" -Records $evidenceRows
        $originalManifest = Join-Path $packageDirectory "Cargo.toml.orig"
        if (Test-Path -LiteralPath $originalManifest -PathType Leaf) {
            Copy-EvidenceFile -SourcePath $originalManifest -DestinationDirectory (Join-Path $packageOutput "original-manifest") -RelativePath "Cargo.toml.orig" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "ORIGINAL_PACKAGE_MANIFEST" -Records $evidenceRows
        }
        Copy-EvidenceFile -SourcePath $vcsPath -DestinationDirectory (Join-Path $packageOutput "vcs-provenance") -RelativePath "cargo-vcs-info.json" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "PACKAGE_VCS_PROVENANCE" -Records $evidenceRows

        $candidateFiles = @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse | Where-Object {
            $_.Name -match '^(?i:LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE)(?:[._-].*)?(?:\.txt)?$'
        } | Sort-Object FullName)
        $candidatePaths = New-Object System.Collections.Generic.List[string]
        $packagePrefix = [System.IO.Path]::GetFullPath($packageDirectory).TrimEnd([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)) + [System.IO.Path]::DirectorySeparatorChar
        foreach ($candidate in $candidateFiles) {
            $full = [System.IO.Path]::GetFullPath($candidate.FullName)
            if (-not $full.StartsWith($packagePrefix, [System.StringComparison]::OrdinalIgnoreCase)) { throw "License candidate escaped package root: $full" }
            $relative = $full.Substring($packagePrefix.Length).Replace("\", "/")
            Assert-SafeCrateEntry -EntryName "$packageRoot/$relative" -ExpectedRoot $packageRoot
            Copy-EvidenceFile -SourcePath $full -DestinationDirectory (Join-Path $packageOutput "license-notice-files") -RelativePath $relative -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "LICENSE_OR_NOTICE_FILE" -Records $evidenceRows
            $candidatePaths.Add($relative)
        }

        $archiveRows.Add([pscustomobject]@{
            Project = "slint-tokio"
            Package = $expected.Name
            Version = $expected.Version
            PackageId = $packageId
            CargoLockChecksumSha256 = $locked[0].Checksum
            ArchiveSha256 = Get-Sha256 -Path $archive.FullName
            ArchiveSizeBytes = [int64](Get-Item -LiteralPath $archive.FullName).Length
            ArchiveChecksumMatchesCargoLock = "True"
            NormalizedManifestLicense = $license
            ExpectedLicenseExpression = $expected.License
            ManifestIdentityStatus = "MATCH"
            RepositoryUrl = $repositoryUrl
            SourceRepository = $repository
            VcsCommit = $vcsCommit.ToLowerInvariant()
            VcsPathInRepository = $vcsRelativePath
            CandidateLicenseNoticeFileCount = $candidateFiles.Count
            CandidatePaths = ($candidatePaths -join "; ")
            NativeBuildSignal = $expected.NativeBuildSignal
            ReviewDisposition = if ($candidateFiles.Count -gt 0) { "OPEN_REQUIRES_SCOPE_REVIEW" } else { "OPEN_NO_LICENSE_FILE_IN_PUBLISHED_ARCHIVE" }
        })
    }
}
finally {
    if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force }
}

if ($archiveRows.Count -ne $expectedPackages.Count) { throw "Expected four exact Lyon crate records; got $($archiveRows.Count)." }
if (@($archiveRows | Group-Object Package,Version | Where-Object Count -ne 1).Count -gt 0) { throw "Duplicate Lyon package/version rows found." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "lyon-crate-archives.csv") -NoTypeInformation -Encoding UTF8
$evidenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "lyon-crate-evidence-files.csv") -NoTypeInformation -Encoding UTF8

$summary = @(
    "# P0.34 Lyon Crate Archive Evidence",
    "",
    "- Project: slint-tokio",
    "- Lockfile: poc/slint-tokio-windows/Cargo.lock",
    "- Exact package/version records: $($archiveRows.Count)",
    "- Exact crate archive SHA-256 values matched Cargo.lock: $(@($archiveRows | Where-Object ArchiveChecksumMatchesCargoLock -eq "True").Count)",
    "- Normalized manifests matched package identity and MIT OR Apache-2.0: $(@($archiveRows | Where-Object ManifestIdentityStatus -eq "MATCH").Count)",
    "- Cargo VCS provenance records captured: $(@($evidenceRows | Where-Object EvidenceType -eq "PACKAGE_VCS_PROVENANCE").Count)",
    "- Package-contained license/notice candidates: $(($archiveRows | Measure-Object CandidateLicenseNoticeFileCount -Sum).Sum)",
    "- Native/build signal: no P0.17 signal recorded for these three rows",
    "",
    "All three P0.17 records remain OPEN. Cargo VCS metadata is treated as source-revision provenance, not a license grant or redistribution approval."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "lyon-crate-archive-summary.md") -Value $summary -Encoding UTF8

$manifestRows = New-Object System.Collections.Generic.List[object]
$manifestPath = Join-Path $OutputDirectory "lyon-crate-evidence-sha256.csv"
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath=$relative; SizeBytes=[int64]$file.Length; Sha256=(Get-Sha256 -Path $file.FullName) })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8

Write-Host "[PASS] Captured four exact Lyon registry archives matching Cargo.lock."
Write-Host "[PASS] Verified normalized package names, versions, license expressions and GitHub repositories."
Write-Host "[PASS] Preserved each archive's .cargo_vcs_info.json commit/path provenance."
Write-Host "[PASS] Generated SHA-256/size manifest with $($manifestRows.Count) entries. All P0.17 rows remain OPEN."
