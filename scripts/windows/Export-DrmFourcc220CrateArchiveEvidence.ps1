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
if ([string]::IsNullOrWhiteSpace($LiveKitCargoLockPath)) {
    $LiveKitCargoLockPath = Join-Path $RepoRoot "poc\livekit-windows\Cargo.lock"
}
if ([string]::IsNullOrWhiteSpace($SlintCargoLockPath)) {
    $SlintCargoLockPath = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock"
}
if ([string]::IsNullOrWhiteSpace($RegistryCacheRoot)) {
    $cargoHome = if (-not [string]::IsNullOrWhiteSpace($env:CARGO_HOME)) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE ".cargo" }
    $RegistryCacheRoot = Join-Path $cargoHome "registry\cache"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-drm-fourcc-2.2.0-crate-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}

$LiveKitCargoLockPath = [System.IO.Path]::GetFullPath($LiveKitCargoLockPath)
$SlintCargoLockPath = [System.IO.Path]::GetFullPath($SlintCargoLockPath)
$RegistryCacheRoot = [System.IO.Path]::GetFullPath($RegistryCacheRoot)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
if (-not (Test-Path -LiteralPath $LiveKitCargoLockPath -PathType Leaf)) {
    throw "Cargo.lock not found: $LiveKitCargoLockPath"
}
if (-not (Test-Path -LiteralPath $SlintCargoLockPath -PathType Leaf)) {
    throw "Cargo.lock not found: $SlintCargoLockPath"
}
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache not found: $RegistryCacheRoot" }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required to inspect Cargo .crate archives on this Windows runner." }

$expectedLicense = "MIT"
$expectedRepository = "dzfranklin/drm-fourcc-rs"
$expectedPackages = @(
    [pscustomobject]@{ Name="drm-fourcc"; Version="2.2.0"; Projects=@("slint-tokio"); License=$expectedLicense; Repository=$expectedRepository; RepositoryUrl="https://github.com/danielzfranklin/drm-fourcc-rs"; NativeBuildSignal="YES_P0_17_SIGNAL_RECORDED" }
)

function Get-Sha256 {
    param([Parameter(Mandatory = $true)][string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-LockfilePackages {
    param([Parameter(Mandatory = $true)][string]$Path, [Parameter(Mandatory = $true)][string]$Project)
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
            Project = $Project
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
function Assert-SafeArchiveEntry {
    param([string]$EntryName, [string]$ExpectedRoot)
    $normalized = $EntryName.Replace("\", "/")
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "Unsafe path in Cargo crate archive: '$EntryName'."
    }
    if ($normalized.TrimEnd("/") -ne $ExpectedRoot -and -not $normalized.StartsWith("$ExpectedRoot/", [System.StringComparison]::Ordinal)) {
        throw "Cargo archive entry '$EntryName' is outside package root '$ExpectedRoot'."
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
    $match = [regex]::Match($RepositoryUrl.Trim(), '^https?://github\.com/(?<slug>[^/\s]+/[^/\s]+?)(?:\.git)?/?
function Assert-SafeVcsPath {
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.Trim("/") -eq ".") { return "" }
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":") -or $normalized -match '[\x00-\x1f]') {
        throw "Unsafe Cargo VCS package path: '$Path'."
    }
    return $normalized.Trim("/")
}

$lockRecords = @(
    Get-LockfilePackages -Path $LiveKitCargoLockPath -Project "livekit-windows"
    Get-LockfilePackages -Path $SlintCargoLockPath -Project "slint-tokio"
)
$archiveRows = New-Object System.Collections.Generic.List[object]
$crosswalkRows = New-Object System.Collections.Generic.List[object]
$evidenceRows = New-Object System.Collections.Generic.List[object]
$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-drm-fourcc-2.2.0-inspect-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null

try {
    foreach ($expected in $expectedPackages) {
        $matching = @($lockRecords | Where-Object {
            $_.Name -ceq $expected.Name -and
            $_.Version -ceq $expected.Version -and
            $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
        })
        $expectedProjects = @($expected.Projects)
        $actualProjects = @($matching | Select-Object -ExpandProperty Project -Unique | Sort-Object)
        $projectDifferences = @(Compare-Object -ReferenceObject $expectedProjects -DifferenceObject $actualProjects)
        if ($matching.Count -ne $expectedProjects.Count -or $projectDifferences.Count -ne 0) {
            throw "Lockfile project crosswalk mismatch for $($expected.Name) $($expected.Version). Expected [$($expectedProjects -join ', ')], found [$($actualProjects -join ', ')]."
        }
        if (@($matching | Where-Object { [string]::IsNullOrWhiteSpace($_.Checksum) }).Count -gt 0) {
            throw "A matching Cargo.lock record has no SHA-256 checksum for $($expected.Name) $($expected.Version)."
        }
        $checksums = @($matching | Select-Object -ExpandProperty Checksum -Unique)
        if ($checksums.Count -ne 1) { throw "Duplicate project lock rows disagree on archive checksum for $($expected.Name) $($expected.Version)." }
        $checksum = [string]$checksums[0]

        foreach ($lockRow in $matching) {
            $crosswalkRows.Add([pscustomobject]@{
                Project = $lockRow.Project
                Package = $expected.Name
                Version = $expected.Version
                PackageId = "registry+https://github.com/rust-lang/crates.io-index#$($expected.Name)@$($expected.Version)"
                CargoLockChecksumSha256 = $lockRow.Checksum
                LicenseExpression = $expected.License
                NativeBuildSignal = $expected.NativeBuildSignal
            })
        }

        $archiveName = "$($expected.Name)-$($expected.Version).crate"
        $archiveCandidates = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
        if ($archiveCandidates.Count -eq 0) { throw "Exact Cargo registry archive is missing from cache: $archiveName. Run cargo fetch --locked first." }
        $archive = $null
        foreach ($candidate in $archiveCandidates) {
            if ((Get-Sha256 -Path $candidate.FullName) -ceq $checksum) { $archive = $candidate; break }
        }
        if ($null -eq $archive) { throw "No cached copy of $archiveName matches Cargo.lock SHA-256 $checksum." }

        $packageRoot = "$($expected.Name)-$($expected.Version)"
        $listing = @(& $tarCommand.Source -tzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
        $listExitCode = $LASTEXITCODE
        if ($listExitCode -ne 0 -or $listing.Count -eq 0) { throw "Could not list Cargo archive '$archiveName'; tar exit code $listExitCode." }
        foreach ($entryName in $listing) { Assert-SafeArchiveEntry -EntryName ([string]$entryName) -ExpectedRoot $packageRoot }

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
        $licenseFile = Get-TomlString -Text $manifestText -Section "package" -Key "license-file"
        $repositoryUrl = Get-TomlString -Text $manifestText -Section "package" -Key "repository"
        if ($name -cne $expected.Name -or $version -cne $expected.Version -or $license -cne $expected.License) {
            throw "Published Cargo.toml identity/license mismatch for '$archiveName'. Expected $($expected.Name) $($expected.Version) $($expected.License); found $name $version $license."
        }
        $repository = Get-GitHubRepository -RepositoryUrl $repositoryUrl
        if ($repositoryUrl.TrimEnd("/") -cne $expected.RepositoryUrl) { throw "Published repository URL declaration mismatch for '$archiveName': $repositoryUrl." }
        if ($repository -cne $expected.Repository) { throw "Published repository identity mismatch for '$archiveName': expected $($expected.Repository), found $repository." }
        if (-not [string]::IsNullOrEmpty($licenseFile)) {
            throw "Published drm-fourcc manifest unexpectedly declares a separate license-file."
        }

        $vcsPath = Join-Path $packageDirectory ".cargo_vcs_info.json"
        if (-not (Test-Path -LiteralPath $vcsPath -PathType Leaf)) { throw "Published archive '$archiveName' has no .cargo_vcs_info.json." }
        $vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
        $vcsCommit = [string]$vcs.git.sha1
        if ($vcsCommit -notmatch '^[0-9a-fA-F]{40}
        $vcsPathValue = if ($null -ne $vcsPathProperty) { [string]$vcsPathProperty.Value } else { "" }
        $vcsRelativePath = Assert-SafeVcsPath -Path $vcsPathValue

        $packageId = "registry+https://github.com/rust-lang/crates.io-index#$($expected.Name)@$($expected.Version)"
        Copy-EvidenceFile -SourcePath $archive.FullName -DestinationDirectory (Join-Path $OutputDirectory "crate-archives") -RelativePath $archiveName -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "PUBLISHED_CRATE_ARCHIVE" -Records $evidenceRows
        $packageOutput = Join-Path (Join-Path $OutputDirectory "package-evidence") $packageRoot
        Copy-EvidenceFile -SourcePath $cargoToml -DestinationDirectory (Join-Path $packageOutput "normalized-manifest") -RelativePath "Cargo.toml" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "NORMALIZED_PACKAGE_MANIFEST" -Records $evidenceRows
        $originalManifest = Join-Path $packageDirectory "Cargo.toml.orig"
        if (Test-Path -LiteralPath $originalManifest -PathType Leaf) {
            Copy-EvidenceFile -SourcePath $originalManifest -DestinationDirectory (Join-Path $packageOutput "original-manifest") -RelativePath "Cargo.toml.orig" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "ORIGINAL_PACKAGE_MANIFEST" -Records $evidenceRows
        }
        Copy-EvidenceFile -SourcePath $vcsPath -DestinationDirectory (Join-Path $packageOutput "vcs-provenance") -RelativePath "cargo-vcs-info.json" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "PACKAGE_VCS_PROVENANCE" -Records $evidenceRows

        $licenseNoticeNamePattern = '^(?i:LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE|AUTHORS?)(?:[-_.](?i:MIT|APACHE|BSD|GPL(?:V?2|V?3)?|LGPL(?:V?2|V?3)?|MPL|LESSER|LIB|THIRD[-_]PARTY|3RD[-_]PARTY|SPDX|TXT|MD|RST|HTML))?(?i:\.(?:txt|md|rst|html|spdx))?$'
        $candidateFiles = @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse | Where-Object {
            $_.Name -match $licenseNoticeNamePattern
        } | Sort-Object FullName)
        $candidatePaths = New-Object System.Collections.Generic.List[string]
        $packagePrefix = [System.IO.Path]::GetFullPath($packageDirectory).TrimEnd([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)) + [System.IO.Path]::DirectorySeparatorChar
        foreach ($candidate in $candidateFiles) {
            $full = [System.IO.Path]::GetFullPath($candidate.FullName)
            if (-not $full.StartsWith($packagePrefix, [System.StringComparison]::OrdinalIgnoreCase)) { throw "License candidate escaped package root: $full" }
            $relative = $full.Substring($packagePrefix.Length).Replace("\", "/")
            Assert-SafeArchiveEntry -EntryName "$packageRoot/$relative" -ExpectedRoot $packageRoot
            Copy-EvidenceFile -SourcePath $full -DestinationDirectory (Join-Path $packageOutput "license-notice-files") -RelativePath $relative -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "LICENSE_OR_NOTICE_FILE" -Records $evidenceRows
            $candidatePaths.Add($relative)
        }

        $archiveRows.Add([pscustomobject]@{
            Package = $expected.Name
            Version = $expected.Version
            PackageId = $packageId
            Projects = ($expectedProjects -join ";")
            ProjectLockfileCount = $matching.Count
            CargoLockChecksumSha256 = $checksum
            ArchiveSha256 = Get-Sha256 -Path $archive.FullName
            ArchiveSizeBytes = [int64](Get-Item -LiteralPath $archive.FullName).Length
            ArchiveChecksumMatchesCargoLock = "True"
            NormalizedManifestLicense = $license
            NormalizedManifestLicenseFile = $licenseFile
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

if ($archiveRows.Count -ne 1) { throw "Expected one unique drm-fourcc crate archive; got $($archiveRows.Count)." }
if ($crosswalkRows.Count -ne 1) { throw "Expected one slint-tokio drm-fourcc 2.2.0 project/lockfile record; got $($crosswalkRows.Count)." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "drm-fourcc-2.2.0-crate-archives.csv") -NoTypeInformation -Encoding UTF8
$crosswalkRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "drm-fourcc-2.2.0-project-lock-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$evidenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "drm-fourcc-2.2.0-crate-evidence-files.csv") -NoTypeInformation -Encoding UTF8

$summary = @(
    "# P0.72 drm-fourcc 2.2.0 Crate Archive Evidence",
    "",
    "- Unique published crate archives: $($archiveRows.Count)",
    "- Project/lockfile records reconciled: $($crosswalkRows.Count)",
    "- Exact Cargo.lock SHA-256 matches: $(@($archiveRows | Where-Object ArchiveChecksumMatchesCargoLock -eq "True").Count)",
    "- Normalized manifests with exact identity and full SPDX expression: $(@($archiveRows | Where-Object ManifestIdentityStatus -eq "MATCH").Count)",
    "- Archive-derived Cargo VCS records retained: $(@($evidenceRows | Where-Object EvidenceType -eq "PACKAGE_VCS_PROVENANCE").Count)",
    "- Package-contained license/notice candidates: $(($archiveRows | Measure-Object CandidateLicenseNoticeFileCount -Sum).Sum)",
    "",
    "The published drm-fourcc Cargo.toml declares MIT directly. The published crate includes an always-present build.rs; native regeneration is gated behind optional build_bindings. The pinned 2.2.0 release tree has no repository LICENSE text file; the P0.17 row remains OPEN."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "drm-fourcc-2.2.0-crate-archive-summary.md") -Value $summary -Encoding UTF8

$manifestPath = Join-Path $OutputDirectory "drm-fourcc-2.2.0-crate-evidence-sha256.csv"
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath=$relative; SizeBytes=[int64]$file.Length; Sha256=(Get-Sha256 -Path $file.FullName) })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8

Write-Host "[PASS] Captured the exact drm-fourcc 2.2.0 archive matching the slint-tokio Cargo.lock row."
Write-Host "[PASS] Reconciled the slint-tokio package/version row to one shared Cargo.lock checksum."
Write-Host "[PASS] Preserved direct MIT metadata, exact Cargo VCS provenance and the archive license/notice scan."
Write-Host "[PASS] The slint-tokio P0.17 drm-fourcc 2.2.0 record remains OPEN."
, [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    if (-not $match.Success) { throw "Package repository must be a GitHub HTTPS repository URL; found '$RepositoryUrl'." }
    $slug = $match.Groups["slug"].Value.TrimEnd("/")
    if ($slug -ieq "danielzfranklin/drm-fourcc-rs") { return "dzfranklin/drm-fourcc-rs" }
    return $slug
}
function Assert-SafeVcsPath {
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.Trim("/") -eq ".") { return "" }
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":") -or $normalized -match '[\x00-\x1f]') {
        throw "Unsafe Cargo VCS package path: '$Path'."
    }
    return $normalized.Trim("/")
}

$lockRecords = @(
    Get-LockfilePackages -Path $LiveKitCargoLockPath -Project "livekit-windows"
    Get-LockfilePackages -Path $SlintCargoLockPath -Project "slint-tokio"
)
$archiveRows = New-Object System.Collections.Generic.List[object]
$crosswalkRows = New-Object System.Collections.Generic.List[object]
$evidenceRows = New-Object System.Collections.Generic.List[object]
$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-drm-fourcc-2.2.0-inspect-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null

try {
    foreach ($expected in $expectedPackages) {
        $matching = @($lockRecords | Where-Object {
            $_.Name -ceq $expected.Name -and
            $_.Version -ceq $expected.Version -and
            $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
        })
        $expectedProjects = @($expected.Projects)
        $actualProjects = @($matching | Select-Object -ExpandProperty Project -Unique | Sort-Object)
        $projectDifferences = @(Compare-Object -ReferenceObject $expectedProjects -DifferenceObject $actualProjects)
        if ($matching.Count -ne $expectedProjects.Count -or $projectDifferences.Count -ne 0) {
            throw "Lockfile project crosswalk mismatch for $($expected.Name) $($expected.Version). Expected [$($expectedProjects -join ', ')], found [$($actualProjects -join ', ')]."
        }
        if (@($matching | Where-Object { [string]::IsNullOrWhiteSpace($_.Checksum) }).Count -gt 0) {
            throw "A matching Cargo.lock record has no SHA-256 checksum for $($expected.Name) $($expected.Version)."
        }
        $checksums = @($matching | Select-Object -ExpandProperty Checksum -Unique)
        if ($checksums.Count -ne 1) { throw "Duplicate project lock rows disagree on archive checksum for $($expected.Name) $($expected.Version)." }
        $checksum = [string]$checksums[0]

        foreach ($lockRow in $matching) {
            $crosswalkRows.Add([pscustomobject]@{
                Project = $lockRow.Project
                Package = $expected.Name
                Version = $expected.Version
                PackageId = "registry+https://github.com/rust-lang/crates.io-index#$($expected.Name)@$($expected.Version)"
                CargoLockChecksumSha256 = $lockRow.Checksum
                LicenseExpression = $expected.License
                NativeBuildSignal = $expected.NativeBuildSignal
            })
        }

        $archiveName = "$($expected.Name)-$($expected.Version).crate"
        $archiveCandidates = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
        if ($archiveCandidates.Count -eq 0) { throw "Exact Cargo registry archive is missing from cache: $archiveName. Run cargo fetch --locked first." }
        $archive = $null
        foreach ($candidate in $archiveCandidates) {
            if ((Get-Sha256 -Path $candidate.FullName) -ceq $checksum) { $archive = $candidate; break }
        }
        if ($null -eq $archive) { throw "No cached copy of $archiveName matches Cargo.lock SHA-256 $checksum." }

        $packageRoot = "$($expected.Name)-$($expected.Version)"
        $listing = @(& $tarCommand.Source -tzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
        $listExitCode = $LASTEXITCODE
        if ($listExitCode -ne 0 -or $listing.Count -eq 0) { throw "Could not list Cargo archive '$archiveName'; tar exit code $listExitCode." }
        foreach ($entryName in $listing) { Assert-SafeArchiveEntry -EntryName ([string]$entryName) -ExpectedRoot $packageRoot }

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
        $licenseFile = Get-TomlString -Text $manifestText -Section "package" -Key "license-file"
        $repositoryUrl = Get-TomlString -Text $manifestText -Section "package" -Key "repository"
        if ($name -cne $expected.Name -or $version -cne $expected.Version -or $license -cne $expected.License) {
            throw "Published Cargo.toml identity/license mismatch for '$archiveName'. Expected $($expected.Name) $($expected.Version) $($expected.License); found $name $version $license."
        }
        $repository = Get-GitHubRepository -RepositoryUrl $repositoryUrl
        if ($repository -cne $expected.Repository) { throw "Published repository identity mismatch for '$archiveName': expected $($expected.Repository), found $repository." }
        if (-not [string]::IsNullOrEmpty($licenseFile)) {
            throw "Published drm-fourcc manifest unexpectedly declares a separate license-file."
        }

        $vcsPath = Join-Path $packageDirectory ".cargo_vcs_info.json"
        if (-not (Test-Path -LiteralPath $vcsPath -PathType Leaf)) { throw "Published archive '$archiveName' has no .cargo_vcs_info.json." }
        $vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
        $vcsCommit = [string]$vcs.git.sha1
        if ($vcsCommit -notmatch '^[0-9a-fA-F]{40}$') { throw "Invalid Cargo VCS commit in '$archiveName': '$vcsCommit'." }
        $vcsPathProperty = $vcs.PSObject.Properties["path_in_vcs"]
        $vcsPathValue = if ($null -ne $vcsPathProperty) { [string]$vcsPathProperty.Value } else { "" }
        $vcsRelativePath = Assert-SafeVcsPath -Path $vcsPathValue

        $packageId = "registry+https://github.com/rust-lang/crates.io-index#$($expected.Name)@$($expected.Version)"
        Copy-EvidenceFile -SourcePath $archive.FullName -DestinationDirectory (Join-Path $OutputDirectory "crate-archives") -RelativePath $archiveName -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "PUBLISHED_CRATE_ARCHIVE" -Records $evidenceRows
        $packageOutput = Join-Path (Join-Path $OutputDirectory "package-evidence") $packageRoot
        Copy-EvidenceFile -SourcePath $cargoToml -DestinationDirectory (Join-Path $packageOutput "normalized-manifest") -RelativePath "Cargo.toml" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "NORMALIZED_PACKAGE_MANIFEST" -Records $evidenceRows
        $originalManifest = Join-Path $packageDirectory "Cargo.toml.orig"
        if (Test-Path -LiteralPath $originalManifest -PathType Leaf) {
            Copy-EvidenceFile -SourcePath $originalManifest -DestinationDirectory (Join-Path $packageOutput "original-manifest") -RelativePath "Cargo.toml.orig" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "ORIGINAL_PACKAGE_MANIFEST" -Records $evidenceRows
        }
        Copy-EvidenceFile -SourcePath $vcsPath -DestinationDirectory (Join-Path $packageOutput "vcs-provenance") -RelativePath "cargo-vcs-info.json" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "PACKAGE_VCS_PROVENANCE" -Records $evidenceRows

        $licenseNoticeNamePattern = '^(?i:LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE|AUTHORS?)(?:[-_.](?i:MIT|APACHE|BSD|GPL(?:V?2|V?3)?|LGPL(?:V?2|V?3)?|MPL|LESSER|LIB|THIRD[-_]PARTY|3RD[-_]PARTY|SPDX|TXT|MD|RST|HTML))?(?i:\.(?:txt|md|rst|html|spdx))?$'
        $candidateFiles = @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse | Where-Object {
            $_.Name -match $licenseNoticeNamePattern
        } | Sort-Object FullName)
        $candidatePaths = New-Object System.Collections.Generic.List[string]
        $packagePrefix = [System.IO.Path]::GetFullPath($packageDirectory).TrimEnd([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)) + [System.IO.Path]::DirectorySeparatorChar
        foreach ($candidate in $candidateFiles) {
            $full = [System.IO.Path]::GetFullPath($candidate.FullName)
            if (-not $full.StartsWith($packagePrefix, [System.StringComparison]::OrdinalIgnoreCase)) { throw "License candidate escaped package root: $full" }
            $relative = $full.Substring($packagePrefix.Length).Replace("\", "/")
            Assert-SafeArchiveEntry -EntryName "$packageRoot/$relative" -ExpectedRoot $packageRoot
            Copy-EvidenceFile -SourcePath $full -DestinationDirectory (Join-Path $packageOutput "license-notice-files") -RelativePath $relative -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "LICENSE_OR_NOTICE_FILE" -Records $evidenceRows
            $candidatePaths.Add($relative)
        }

        $archiveRows.Add([pscustomobject]@{
            Package = $expected.Name
            Version = $expected.Version
            PackageId = $packageId
            Projects = ($expectedProjects -join ";")
            ProjectLockfileCount = $matching.Count
            CargoLockChecksumSha256 = $checksum
            ArchiveSha256 = Get-Sha256 -Path $archive.FullName
            ArchiveSizeBytes = [int64](Get-Item -LiteralPath $archive.FullName).Length
            ArchiveChecksumMatchesCargoLock = "True"
            NormalizedManifestLicense = $license
            NormalizedManifestLicenseFile = $licenseFile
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

if ($archiveRows.Count -ne 1) { throw "Expected one unique drm-fourcc crate archive; got $($archiveRows.Count)." }
if ($crosswalkRows.Count -ne 1) { throw "Expected one slint-tokio drm-fourcc 2.2.0 project/lockfile record; got $($crosswalkRows.Count)." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "drm-fourcc-2.2.0-crate-archives.csv") -NoTypeInformation -Encoding UTF8
$crosswalkRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "drm-fourcc-2.2.0-project-lock-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$evidenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "drm-fourcc-2.2.0-crate-evidence-files.csv") -NoTypeInformation -Encoding UTF8

$summary = @(
    "# P0.72 drm-fourcc 2.2.0 Crate Archive Evidence",
    "",
    "- Unique published crate archives: $($archiveRows.Count)",
    "- Project/lockfile records reconciled: $($crosswalkRows.Count)",
    "- Exact Cargo.lock SHA-256 matches: $(@($archiveRows | Where-Object ArchiveChecksumMatchesCargoLock -eq "True").Count)",
    "- Normalized manifests with exact identity and full SPDX expression: $(@($archiveRows | Where-Object ManifestIdentityStatus -eq "MATCH").Count)",
    "- Archive-derived Cargo VCS records retained: $(@($evidenceRows | Where-Object EvidenceType -eq "PACKAGE_VCS_PROVENANCE").Count)",
    "- Package-contained license/notice candidates: $(($archiveRows | Measure-Object CandidateLicenseNoticeFileCount -Sum).Sum)",
    "",
    "The published drm-fourcc Cargo.toml declares MIT directly. The pinned 2.2.0 upstream tree has no repository LICENSE text file; the published archive is checked independently for license/notice candidates. The slint-tokio P0.17 drm-fourcc 2.2.0 record remains OPEN."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "drm-fourcc-2.2.0-crate-archive-summary.md") -Value $summary -Encoding UTF8

$manifestPath = Join-Path $OutputDirectory "drm-fourcc-2.2.0-crate-evidence-sha256.csv"
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath=$relative; SizeBytes=[int64]$file.Length; Sha256=(Get-Sha256 -Path $file.FullName) })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8

Write-Host "[PASS] Captured the exact drm-fourcc 2.2.0 archive matching the slint-tokio Cargo.lock row."
Write-Host "[PASS] Reconciled the slint-tokio package/version row to one shared Cargo.lock checksum."
Write-Host "[PASS] Preserved direct MIT metadata, exact Cargo VCS provenance and the archive license/notice scan."
Write-Host "[PASS] The slint-tokio P0.17 drm-fourcc 2.2.0 record remains OPEN."
) { throw "Invalid Cargo VCS commit in '$archiveName': '$vcsCommit'." }
        if ($vcsCommit.ToLowerInvariant() -cne "7b9f80060ffd4b35cd236437e65a17fb517d163c") { throw "Cargo VCS commit for drm-fourcc 2.2.0 differs from the pinned release commit." }
        $vcsPathProperty = $vcs.PSObject.Properties["path_in_vcs"]
        $vcsPathValue = if ($null -ne $vcsPathProperty) { [string]$vcsPathProperty.Value } else { "" }
        $vcsRelativePath = Assert-SafeVcsPath -Path $vcsPathValue

        $packageId = "registry+https://github.com/rust-lang/crates.io-index#$($expected.Name)@$($expected.Version)"
        Copy-EvidenceFile -SourcePath $archive.FullName -DestinationDirectory (Join-Path $OutputDirectory "crate-archives") -RelativePath $archiveName -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "PUBLISHED_CRATE_ARCHIVE" -Records $evidenceRows
        $packageOutput = Join-Path (Join-Path $OutputDirectory "package-evidence") $packageRoot
        Copy-EvidenceFile -SourcePath $cargoToml -DestinationDirectory (Join-Path $packageOutput "normalized-manifest") -RelativePath "Cargo.toml" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "NORMALIZED_PACKAGE_MANIFEST" -Records $evidenceRows
        $originalManifest = Join-Path $packageDirectory "Cargo.toml.orig"
        if (Test-Path -LiteralPath $originalManifest -PathType Leaf) {
            Copy-EvidenceFile -SourcePath $originalManifest -DestinationDirectory (Join-Path $packageOutput "original-manifest") -RelativePath "Cargo.toml.orig" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "ORIGINAL_PACKAGE_MANIFEST" -Records $evidenceRows
        }
        Copy-EvidenceFile -SourcePath $vcsPath -DestinationDirectory (Join-Path $packageOutput "vcs-provenance") -RelativePath "cargo-vcs-info.json" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "PACKAGE_VCS_PROVENANCE" -Records $evidenceRows

        $licenseNoticeNamePattern = '^(?i:LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE|AUTHORS?)(?:[-_.](?i:MIT|APACHE|BSD|GPL(?:V?2|V?3)?|LGPL(?:V?2|V?3)?|MPL|LESSER|LIB|THIRD[-_]PARTY|3RD[-_]PARTY|SPDX|TXT|MD|RST|HTML))?(?i:\.(?:txt|md|rst|html|spdx))?$'
        $candidateFiles = @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse | Where-Object {
            $_.Name -match $licenseNoticeNamePattern
        } | Sort-Object FullName)
        $candidatePaths = New-Object System.Collections.Generic.List[string]
        $packagePrefix = [System.IO.Path]::GetFullPath($packageDirectory).TrimEnd([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)) + [System.IO.Path]::DirectorySeparatorChar
        foreach ($candidate in $candidateFiles) {
            $full = [System.IO.Path]::GetFullPath($candidate.FullName)
            if (-not $full.StartsWith($packagePrefix, [System.StringComparison]::OrdinalIgnoreCase)) { throw "License candidate escaped package root: $full" }
            $relative = $full.Substring($packagePrefix.Length).Replace("\", "/")
            Assert-SafeArchiveEntry -EntryName "$packageRoot/$relative" -ExpectedRoot $packageRoot
            Copy-EvidenceFile -SourcePath $full -DestinationDirectory (Join-Path $packageOutput "license-notice-files") -RelativePath $relative -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "LICENSE_OR_NOTICE_FILE" -Records $evidenceRows
            $candidatePaths.Add($relative)
        }

        $archiveRows.Add([pscustomobject]@{
            Package = $expected.Name
            Version = $expected.Version
            PackageId = $packageId
            Projects = ($expectedProjects -join ";")
            ProjectLockfileCount = $matching.Count
            CargoLockChecksumSha256 = $checksum
            ArchiveSha256 = Get-Sha256 -Path $archive.FullName
            ArchiveSizeBytes = [int64](Get-Item -LiteralPath $archive.FullName).Length
            ArchiveChecksumMatchesCargoLock = "True"
            NormalizedManifestLicense = $license
            NormalizedManifestLicenseFile = $licenseFile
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

if ($archiveRows.Count -ne 1) { throw "Expected one unique drm-fourcc crate archive; got $($archiveRows.Count)." }
if ($crosswalkRows.Count -ne 1) { throw "Expected one slint-tokio drm-fourcc 2.2.0 project/lockfile record; got $($crosswalkRows.Count)." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "drm-fourcc-2.2.0-crate-archives.csv") -NoTypeInformation -Encoding UTF8
$crosswalkRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "drm-fourcc-2.2.0-project-lock-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$evidenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "drm-fourcc-2.2.0-crate-evidence-files.csv") -NoTypeInformation -Encoding UTF8

$summary = @(
    "# P0.72 drm-fourcc 2.2.0 Crate Archive Evidence",
    "",
    "- Unique published crate archives: $($archiveRows.Count)",
    "- Project/lockfile records reconciled: $($crosswalkRows.Count)",
    "- Exact Cargo.lock SHA-256 matches: $(@($archiveRows | Where-Object ArchiveChecksumMatchesCargoLock -eq "True").Count)",
    "- Normalized manifests with exact identity and full SPDX expression: $(@($archiveRows | Where-Object ManifestIdentityStatus -eq "MATCH").Count)",
    "- Archive-derived Cargo VCS records retained: $(@($evidenceRows | Where-Object EvidenceType -eq "PACKAGE_VCS_PROVENANCE").Count)",
    "- Package-contained license/notice candidates: $(($archiveRows | Measure-Object CandidateLicenseNoticeFileCount -Sum).Sum)",
    "",
    "The published drm-fourcc Cargo.toml declares MIT directly. The pinned 2.2.0 upstream tree has no repository LICENSE text file; the published archive is checked independently for license/notice candidates. The slint-tokio P0.17 drm-fourcc 2.2.0 record remains OPEN."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "drm-fourcc-2.2.0-crate-archive-summary.md") -Value $summary -Encoding UTF8

$manifestPath = Join-Path $OutputDirectory "drm-fourcc-2.2.0-crate-evidence-sha256.csv"
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath=$relative; SizeBytes=[int64]$file.Length; Sha256=(Get-Sha256 -Path $file.FullName) })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8

Write-Host "[PASS] Captured the exact drm-fourcc 2.2.0 archive matching the slint-tokio Cargo.lock row."
Write-Host "[PASS] Reconciled the slint-tokio package/version row to one shared Cargo.lock checksum."
Write-Host "[PASS] Preserved direct MIT metadata, exact Cargo VCS provenance and the archive license/notice scan."
Write-Host "[PASS] The slint-tokio P0.17 drm-fourcc 2.2.0 record remains OPEN."
, [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    if (-not $match.Success) { throw "Package repository must be a GitHub HTTPS repository URL; found '$RepositoryUrl'." }
    $slug = $match.Groups["slug"].Value.TrimEnd("/")
    if ($slug -ieq "danielzfranklin/drm-fourcc-rs") { return "dzfranklin/drm-fourcc-rs" }
    return $slug
}
function Assert-SafeVcsPath {
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.Trim("/") -eq ".") { return "" }
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":") -or $normalized -match '[\x00-\x1f]') {
        throw "Unsafe Cargo VCS package path: '$Path'."
    }
    return $normalized.Trim("/")
}

$lockRecords = @(
    Get-LockfilePackages -Path $LiveKitCargoLockPath -Project "livekit-windows"
    Get-LockfilePackages -Path $SlintCargoLockPath -Project "slint-tokio"
)
$archiveRows = New-Object System.Collections.Generic.List[object]
$crosswalkRows = New-Object System.Collections.Generic.List[object]
$evidenceRows = New-Object System.Collections.Generic.List[object]
$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-drm-fourcc-2.2.0-inspect-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null

try {
    foreach ($expected in $expectedPackages) {
        $matching = @($lockRecords | Where-Object {
            $_.Name -ceq $expected.Name -and
            $_.Version -ceq $expected.Version -and
            $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
        })
        $expectedProjects = @($expected.Projects)
        $actualProjects = @($matching | Select-Object -ExpandProperty Project -Unique | Sort-Object)
        $projectDifferences = @(Compare-Object -ReferenceObject $expectedProjects -DifferenceObject $actualProjects)
        if ($matching.Count -ne $expectedProjects.Count -or $projectDifferences.Count -ne 0) {
            throw "Lockfile project crosswalk mismatch for $($expected.Name) $($expected.Version). Expected [$($expectedProjects -join ', ')], found [$($actualProjects -join ', ')]."
        }
        if (@($matching | Where-Object { [string]::IsNullOrWhiteSpace($_.Checksum) }).Count -gt 0) {
            throw "A matching Cargo.lock record has no SHA-256 checksum for $($expected.Name) $($expected.Version)."
        }
        $checksums = @($matching | Select-Object -ExpandProperty Checksum -Unique)
        if ($checksums.Count -ne 1) { throw "Duplicate project lock rows disagree on archive checksum for $($expected.Name) $($expected.Version)." }
        $checksum = [string]$checksums[0]

        foreach ($lockRow in $matching) {
            $crosswalkRows.Add([pscustomobject]@{
                Project = $lockRow.Project
                Package = $expected.Name
                Version = $expected.Version
                PackageId = "registry+https://github.com/rust-lang/crates.io-index#$($expected.Name)@$($expected.Version)"
                CargoLockChecksumSha256 = $lockRow.Checksum
                LicenseExpression = $expected.License
                NativeBuildSignal = $expected.NativeBuildSignal
            })
        }

        $archiveName = "$($expected.Name)-$($expected.Version).crate"
        $archiveCandidates = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
        if ($archiveCandidates.Count -eq 0) { throw "Exact Cargo registry archive is missing from cache: $archiveName. Run cargo fetch --locked first." }
        $archive = $null
        foreach ($candidate in $archiveCandidates) {
            if ((Get-Sha256 -Path $candidate.FullName) -ceq $checksum) { $archive = $candidate; break }
        }
        if ($null -eq $archive) { throw "No cached copy of $archiveName matches Cargo.lock SHA-256 $checksum." }

        $packageRoot = "$($expected.Name)-$($expected.Version)"
        $listing = @(& $tarCommand.Source -tzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
        $listExitCode = $LASTEXITCODE
        if ($listExitCode -ne 0 -or $listing.Count -eq 0) { throw "Could not list Cargo archive '$archiveName'; tar exit code $listExitCode." }
        foreach ($entryName in $listing) { Assert-SafeArchiveEntry -EntryName ([string]$entryName) -ExpectedRoot $packageRoot }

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
        $licenseFile = Get-TomlString -Text $manifestText -Section "package" -Key "license-file"
        $repositoryUrl = Get-TomlString -Text $manifestText -Section "package" -Key "repository"
        if ($name -cne $expected.Name -or $version -cne $expected.Version -or $license -cne $expected.License) {
            throw "Published Cargo.toml identity/license mismatch for '$archiveName'. Expected $($expected.Name) $($expected.Version) $($expected.License); found $name $version $license."
        }
        $repository = Get-GitHubRepository -RepositoryUrl $repositoryUrl
        if ($repository -cne $expected.Repository) { throw "Published repository identity mismatch for '$archiveName': expected $($expected.Repository), found $repository." }
        if (-not [string]::IsNullOrEmpty($licenseFile)) {
            throw "Published drm-fourcc manifest unexpectedly declares a separate license-file."
        }

        $vcsPath = Join-Path $packageDirectory ".cargo_vcs_info.json"
        if (-not (Test-Path -LiteralPath $vcsPath -PathType Leaf)) { throw "Published archive '$archiveName' has no .cargo_vcs_info.json." }
        $vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
        $vcsCommit = [string]$vcs.git.sha1
        if ($vcsCommit -notmatch '^[0-9a-fA-F]{40}$') { throw "Invalid Cargo VCS commit in '$archiveName': '$vcsCommit'." }
        $vcsPathProperty = $vcs.PSObject.Properties["path_in_vcs"]
        $vcsPathValue = if ($null -ne $vcsPathProperty) { [string]$vcsPathProperty.Value } else { "" }
        $vcsRelativePath = Assert-SafeVcsPath -Path $vcsPathValue

        $packageId = "registry+https://github.com/rust-lang/crates.io-index#$($expected.Name)@$($expected.Version)"
        Copy-EvidenceFile -SourcePath $archive.FullName -DestinationDirectory (Join-Path $OutputDirectory "crate-archives") -RelativePath $archiveName -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "PUBLISHED_CRATE_ARCHIVE" -Records $evidenceRows
        $packageOutput = Join-Path (Join-Path $OutputDirectory "package-evidence") $packageRoot
        Copy-EvidenceFile -SourcePath $cargoToml -DestinationDirectory (Join-Path $packageOutput "normalized-manifest") -RelativePath "Cargo.toml" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "NORMALIZED_PACKAGE_MANIFEST" -Records $evidenceRows
        $originalManifest = Join-Path $packageDirectory "Cargo.toml.orig"
        if (Test-Path -LiteralPath $originalManifest -PathType Leaf) {
            Copy-EvidenceFile -SourcePath $originalManifest -DestinationDirectory (Join-Path $packageOutput "original-manifest") -RelativePath "Cargo.toml.orig" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "ORIGINAL_PACKAGE_MANIFEST" -Records $evidenceRows
        }
        Copy-EvidenceFile -SourcePath $vcsPath -DestinationDirectory (Join-Path $packageOutput "vcs-provenance") -RelativePath "cargo-vcs-info.json" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "PACKAGE_VCS_PROVENANCE" -Records $evidenceRows

        $licenseNoticeNamePattern = '^(?i:LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE|AUTHORS?)(?:[-_.](?i:MIT|APACHE|BSD|GPL(?:V?2|V?3)?|LGPL(?:V?2|V?3)?|MPL|LESSER|LIB|THIRD[-_]PARTY|3RD[-_]PARTY|SPDX|TXT|MD|RST|HTML))?(?i:\.(?:txt|md|rst|html|spdx))?$'
        $candidateFiles = @(Get-ChildItem -LiteralPath $packageDirectory -File -Recurse | Where-Object {
            $_.Name -match $licenseNoticeNamePattern
        } | Sort-Object FullName)
        $candidatePaths = New-Object System.Collections.Generic.List[string]
        $packagePrefix = [System.IO.Path]::GetFullPath($packageDirectory).TrimEnd([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)) + [System.IO.Path]::DirectorySeparatorChar
        foreach ($candidate in $candidateFiles) {
            $full = [System.IO.Path]::GetFullPath($candidate.FullName)
            if (-not $full.StartsWith($packagePrefix, [System.StringComparison]::OrdinalIgnoreCase)) { throw "License candidate escaped package root: $full" }
            $relative = $full.Substring($packagePrefix.Length).Replace("\", "/")
            Assert-SafeArchiveEntry -EntryName "$packageRoot/$relative" -ExpectedRoot $packageRoot
            Copy-EvidenceFile -SourcePath $full -DestinationDirectory (Join-Path $packageOutput "license-notice-files") -RelativePath $relative -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "LICENSE_OR_NOTICE_FILE" -Records $evidenceRows
            $candidatePaths.Add($relative)
        }

        $archiveRows.Add([pscustomobject]@{
            Package = $expected.Name
            Version = $expected.Version
            PackageId = $packageId
            Projects = ($expectedProjects -join ";")
            ProjectLockfileCount = $matching.Count
            CargoLockChecksumSha256 = $checksum
            ArchiveSha256 = Get-Sha256 -Path $archive.FullName
            ArchiveSizeBytes = [int64](Get-Item -LiteralPath $archive.FullName).Length
            ArchiveChecksumMatchesCargoLock = "True"
            NormalizedManifestLicense = $license
            NormalizedManifestLicenseFile = $licenseFile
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

if ($archiveRows.Count -ne 1) { throw "Expected one unique drm-fourcc crate archive; got $($archiveRows.Count)." }
if ($crosswalkRows.Count -ne 1) { throw "Expected one slint-tokio drm-fourcc 2.2.0 project/lockfile record; got $($crosswalkRows.Count)." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "drm-fourcc-2.2.0-crate-archives.csv") -NoTypeInformation -Encoding UTF8
$crosswalkRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "drm-fourcc-2.2.0-project-lock-crosswalk.csv") -NoTypeInformation -Encoding UTF8
$evidenceRows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "drm-fourcc-2.2.0-crate-evidence-files.csv") -NoTypeInformation -Encoding UTF8

$summary = @(
    "# P0.72 drm-fourcc 2.2.0 Crate Archive Evidence",
    "",
    "- Unique published crate archives: $($archiveRows.Count)",
    "- Project/lockfile records reconciled: $($crosswalkRows.Count)",
    "- Exact Cargo.lock SHA-256 matches: $(@($archiveRows | Where-Object ArchiveChecksumMatchesCargoLock -eq "True").Count)",
    "- Normalized manifests with exact identity and full SPDX expression: $(@($archiveRows | Where-Object ManifestIdentityStatus -eq "MATCH").Count)",
    "- Archive-derived Cargo VCS records retained: $(@($evidenceRows | Where-Object EvidenceType -eq "PACKAGE_VCS_PROVENANCE").Count)",
    "- Package-contained license/notice candidates: $(($archiveRows | Measure-Object CandidateLicenseNoticeFileCount -Sum).Sum)",
    "",
    "The published drm-fourcc Cargo.toml declares MIT directly. The pinned 2.2.0 upstream tree has no repository LICENSE text file; the published archive is checked independently for license/notice candidates. The slint-tokio P0.17 drm-fourcc 2.2.0 record remains OPEN."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "drm-fourcc-2.2.0-crate-archive-summary.md") -Value $summary -Encoding UTF8

$manifestPath = Join-Path $OutputDirectory "drm-fourcc-2.2.0-crate-evidence-sha256.csv"
$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath=$relative; SizeBytes=[int64]$file.Length; Sha256=(Get-Sha256 -Path $file.FullName) })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8

Write-Host "[PASS] Captured the exact drm-fourcc 2.2.0 archive matching the slint-tokio Cargo.lock row."
Write-Host "[PASS] Reconciled the slint-tokio package/version row to one shared Cargo.lock checksum."
Write-Host "[PASS] Preserved direct MIT metadata, exact Cargo VCS provenance and the archive license/notice scan."
Write-Host "[PASS] The slint-tokio P0.17 drm-fourcc 2.2.0 record remains OPEN."
