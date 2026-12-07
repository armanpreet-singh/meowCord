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
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-jni-crate-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}

$LiveKitCargoLockPath = [System.IO.Path]::GetFullPath($LiveKitCargoLockPath)
$SlintCargoLockPath = [System.IO.Path]::GetFullPath($SlintCargoLockPath)
$RegistryCacheRoot = [System.IO.Path]::GetFullPath($RegistryCacheRoot)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

foreach ($lockPath in @($LiveKitCargoLockPath, $SlintCargoLockPath)) {
    if (-not (Test-Path -LiteralPath $lockPath -PathType Leaf)) { throw "Cargo.lock not found: $lockPath" }
}
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache not found: $RegistryCacheRoot" }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required to inspect Cargo .crate archives on this Windows runner." }

$expectedPackages = @(
    [pscustomobject]@{ Name = "jni"; Version = "0.22.4"; License = "MIT OR Apache-2.0"; Projects = @("slint-tokio") },
    [pscustomobject]@{ Name = "jni-macros"; Version = "0.22.4"; License = "MIT OR Apache-2.0"; Projects = @("slint-tokio") },
    [pscustomobject]@{ Name = "jni-sys-macros"; Version = "0.4.1"; License = "MIT OR Apache-2.0"; Projects = @("livekit-windows", "slint-tokio") }
)
$lockDefinitions = @(
    [pscustomobject]@{ Project = "livekit-windows"; Path = $LiveKitCargoLockPath },
    [pscustomobject]@{ Project = "slint-tokio"; Path = $SlintCargoLockPath }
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

function Assert-SafeCrateEntry {
    param([Parameter(Mandatory = $true)][string]$EntryName, [Parameter(Mandatory = $true)][string]$ExpectedRoot)
    $normalized = $EntryName.Replace("\", "/")
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "Unsafe path in Cargo crate archive: '$EntryName'."
    }
    $rootPrefix = "$ExpectedRoot/"
    if ($normalized.TrimEnd("/") -ne $ExpectedRoot -and -not $normalized.StartsWith($rootPrefix, [System.StringComparison]::Ordinal)) {
        throw "Cargo crate archive entry '$EntryName' is outside expected package root '$ExpectedRoot'."
    }
}

function Copy-EvidenceFile {
    param(
        [Parameter(Mandatory = $true)][string]$SourcePath,
        [Parameter(Mandatory = $true)][string]$PackageOutput,
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [Parameter(Mandatory = $true)][string]$PackageName,
        [Parameter(Mandatory = $true)][string]$PackageVersion,
        [Parameter(Mandatory = $true)][string]$PackageId,
        [Parameter(Mandatory = $true)][string]$EvidenceType,
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][System.Collections.Generic.List[object]]$Records
    )
    $safeRelative = $RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
    $destination = Join-Path $PackageOutput $safeRelative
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
        Sha256 = (Get-Sha256 -Path $destination)
    })
}

$archiveRows = New-Object System.Collections.Generic.List[object]
$lockRows = New-Object System.Collections.Generic.List[object]
$evidenceRows = New-Object System.Collections.Generic.List[object]
$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-jni-crate-inspect-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null

try {
    foreach ($expected in $expectedPackages) {
        $matchedLockRows = New-Object System.Collections.Generic.List[object]
        foreach ($project in $expected.Projects) {
            $definition = @($lockDefinitions | Where-Object { $_.Project -ceq $project })
            if ($definition.Count -ne 1) { throw "Missing or duplicate lockfile definition for project '$project'." }
            $lockRecords = Get-LockfilePackages -Path $definition[0].Path
            $locked = @($lockRecords | Where-Object {
                $_.Name -ceq $expected.Name -and
                $_.Version -ceq $expected.Version -and
                $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
            })
            if ($locked.Count -ne 1) { throw "Expected exactly one crates.io lock entry for $($expected.Name) $($expected.Version) in $project; found $($locked.Count)." }
            if ([string]::IsNullOrWhiteSpace($locked[0].Checksum)) { throw "Cargo.lock has no registry checksum for $($expected.Name) $($expected.Version) in $project." }
            $matchedLockRows.Add([pscustomobject]@{
                Project = $project
                Lockfile = [System.IO.Path]::GetFileName($definition[0].Path)
                Package = $expected.Name
                Version = $expected.Version
                CargoLockChecksumSha256 = $locked[0].Checksum
            })
        }

        $uniqueChecksums = @($matchedLockRows | Select-Object -ExpandProperty CargoLockChecksumSha256 -Unique)
        if ($uniqueChecksums.Count -ne 1) {
            throw "The two PoC lockfiles disagree on the exact checksum for $($expected.Name) $($expected.Version)."
        }
        foreach ($lockRow in $matchedLockRows) { $lockRows.Add($lockRow) }

        $archiveName = "$($expected.Name)-$($expected.Version).crate"
        $archiveCandidates = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse -ErrorAction Stop)
        if ($archiveCandidates.Count -eq 0) { throw "Exact Cargo registry archive is missing from cache: $archiveName. Run cargo fetch --locked first." }
        $archive = $null
        foreach ($candidate in $archiveCandidates) {
            if ((Get-Sha256 -Path $candidate.FullName) -ceq $uniqueChecksums[0]) { $archive = $candidate; break }
        }
        if ($null -eq $archive) { throw "No cached copy of $archiveName matches the exact Cargo.lock checksum $($uniqueChecksums[0])." }

        $packageRoot = "$($expected.Name)-$($expected.Version)"
        $listing = @(& $tarCommand.Source -tzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
        $listExitCode = $LASTEXITCODE
        if ($listExitCode -ne 0 -or $listing.Count -eq 0) { throw "Could not list Cargo archive '$archiveName'; tar exit code $listExitCode." }
        foreach ($entryName in $listing) { Assert-SafeCrateEntry -EntryName ([string]$entryName) -ExpectedRoot $packageRoot }

        $verboseListing = @(& $tarCommand.Source -tvzf $archive.FullName 2>&1 | ForEach-Object { $_.ToString() })
        $verboseExitCode = $LASTEXITCODE
        if ($verboseExitCode -ne 0 -or $verboseListing.Count -eq 0) { throw "Could not inspect archive entry types in '$archiveName'; tar exit code $verboseExitCode." }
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
        $packageSection = [regex]::Match($manifestText, '(?ms)^\[package\]\s*(?<body>.*?)(?=^\[|\z)')
        if (-not $packageSection.Success) { throw "Published Cargo.toml for '$archiveName' has no [package] section." }
        $body = [string]$packageSection.Groups["body"].Value
        $nameMatch = [regex]::Match($body, '(?m)^name\s*=\s*"(?<value>[^"]+)"\s*$')
        $versionMatch = [regex]::Match($body, '(?m)^version\s*=\s*"(?<value>[^"]+)"\s*$')
        $licenseMatch = [regex]::Match($body, '(?m)^license\s*=\s*"(?<value>[^"]+)"\s*$')
        if (-not $nameMatch.Success -or -not $versionMatch.Success -or -not $licenseMatch.Success -or
            $nameMatch.Groups["value"].Value -cne $expected.Name -or
            $versionMatch.Groups["value"].Value -cne $expected.Version -or
            $licenseMatch.Groups["value"].Value -cne $expected.License) {
            throw "Published Cargo.toml identity/license mismatch for '$archiveName'. Expected $($expected.Name) $($expected.Version) $($expected.License)."
        }

        $packageId = "registry+https://github.com/rust-lang/crates.io-index#$($expected.Name)@$($expected.Version)"
        Copy-EvidenceFile -SourcePath $archive.FullName -PackageOutput (Join-Path $OutputDirectory "crate-archives") -RelativePath $archiveName -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "PUBLISHED_CRATE_ARCHIVE" -Records $evidenceRows
        $packageOutput = Join-Path (Join-Path $OutputDirectory "package-evidence") $packageRoot
        Copy-EvidenceFile -SourcePath $cargoToml -PackageOutput (Join-Path $packageOutput "normalized-manifest") -RelativePath "Cargo.toml" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "NORMALIZED_PACKAGE_MANIFEST" -Records $evidenceRows
        $originalManifest = Join-Path $packageDirectory "Cargo.toml.orig"
        if (Test-Path -LiteralPath $originalManifest -PathType Leaf) {
            Copy-EvidenceFile -SourcePath $originalManifest -PackageOutput (Join-Path $packageOutput "original-manifest") -RelativePath "Cargo.toml.orig" -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "ORIGINAL_PACKAGE_MANIFEST" -Records $evidenceRows
        }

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
            Copy-EvidenceFile -SourcePath $full -PackageOutput (Join-Path $packageOutput "license-notice-files") -RelativePath $relative -PackageName $expected.Name -PackageVersion $expected.Version -PackageId $packageId -EvidenceType "LICENSE_OR_NOTICE_FILE" -Records $evidenceRows
            $candidatePaths.Add($relative)
        }

        $archiveRows.Add([pscustomobject]@{
            Package = $expected.Name
            Version = $expected.Version
            PackageId = $packageId
            CargoLockProjects = ($matchedLockRows | ForEach-Object { $_.Project }) -join ";"
            CargoLockChecksumSha256 = $uniqueChecksums[0]
            ArchiveSha256 = (Get-Sha256 -Path $archive.FullName)
            ArchiveSizeBytes = [int64](Get-Item -LiteralPath $archive.FullName).Length
            ArchiveChecksumMatchesCargoLock = "True"
            NormalizedManifestLicense = [string]$licenseMatch.Groups["value"].Value
            ExpectedLicenseExpression = $expected.License
            ManifestIdentityStatus = "MATCH"
            CandidateLicenseNoticeFileCount = $candidateFiles.Count
            CandidatePaths = ($candidatePaths -join "; ")
            ReviewDisposition = if ($candidateFiles.Count -gt 0) { "OPEN_REQUIRES_SCOPE_REVIEW" } else { "OPEN_NO_LICENSE_FILE_IN_PUBLISHED_ARCHIVE" }
        })
    }
}
finally {
    if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force }
}

if ($archiveRows.Count -ne $expectedPackages.Count) { throw "Expected $($expectedPackages.Count) exact JNI crate records; got $($archiveRows.Count)." }
if (@($archiveRows | Group-Object Package,Version | Where-Object Count -ne 1).Count -gt 0) { throw "Duplicate JNI package/version rows found." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveCsv = Join-Path $OutputDirectory "jni-crate-archives.csv"
$lockCsv = Join-Path $OutputDirectory "jni-crate-lockfile-records.csv"
$evidenceCsv = Join-Path $OutputDirectory "jni-crate-evidence-files.csv"
$summaryPath = Join-Path $OutputDirectory "jni-crate-archive-summary.md"
$manifestPath = Join-Path $OutputDirectory "jni-crate-evidence-sha256.csv"
$archiveRows | Export-Csv -LiteralPath $archiveCsv -NoTypeInformation -Encoding UTF8
$lockRows | Export-Csv -LiteralPath $lockCsv -NoTypeInformation -Encoding UTF8
$evidenceRows | Export-Csv -LiteralPath $evidenceCsv -NoTypeInformation -Encoding UTF8

$withCandidates = @($archiveRows | Where-Object { $_.CandidateLicenseNoticeFileCount -gt 0 }).Count
$withoutCandidates = $archiveRows.Count - $withCandidates
$summary = @(
    "# P0.31 JNI Crate Archive Evidence",
    "",
    "- Unique package/version archives: $($archiveRows.Count)",
    "- Lockfile package records verified: $($lockRows.Count)",
    "- Projects: livekit-windows and slint-tokio",
    "- Crate archives matched to their Cargo.lock SHA-256: $($archiveRows.Count)",
    "- Published normalized manifests match MIT OR Apache-2.0: $($archiveRows.Count)",
    "- Packages with license/notice candidates: $withCandidates",
    "- Packages without license/notice candidates: $withoutCandidates",
    "- Total captured archive/manifest/license/notice files: $($evidenceRows.Count)",
    "",
    "All package dispositions remain OPEN. This archive evidence does not resolve upstream workspace, choice-of-license, native dependency, notice completeness or redistribution obligations."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8
$hashRows = New-Object System.Collections.Generic.List[object]
$allFiles = @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)
foreach ($file in $allFiles) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar)).Replace("\","/")
    $hashRows.Add([pscustomobject]@{ RelativePath=$relative; SizeBytes=[int64]$file.Length; Sha256=(Get-Sha256 -Path $file.FullName) })
}
$hashRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8

Write-Host "[PASS] Matched all three exact JNI helper .crate archives to the two PoC lockfiles."
Write-Host "[PASS] Verified the duplicate jni-sys-macros lock record has the same checksum in both projects."
Write-Host "[PASS] Verified published package identity and MIT OR Apache-2.0 expressions."
Write-Host "[PASS] Retained original .crate bytes and package-contained license/notice candidates."
Write-Host "[PASS] Refreshed SHA-256/size manifest for $($hashRows.Count) evidence-package files."
