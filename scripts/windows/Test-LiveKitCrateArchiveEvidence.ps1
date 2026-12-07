[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-LiveKitCrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) {
    throw "LiveKit crate archive evidence exporter not found: $exporter"
}

$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) {
    throw "tar.exe is required for the crate archive fixture."
}

$packages = @(
    [pscustomobject]@{ Name = "device-info"; Version = "0.1.1" },
    [pscustomobject]@{ Name = "libwebrtc"; Version = "0.4.2" },
    [pscustomobject]@{ Name = "livekit"; Version = "0.12.2" },
    [pscustomobject]@{ Name = "livekit-common"; Version = "0.2.1" },
    [pscustomobject]@{ Name = "livekit-data-stream"; Version = "0.3.1" },
    [pscustomobject]@{ Name = "livekit-datatrack"; Version = "0.3.1" },
    [pscustomobject]@{ Name = "livekit-net"; Version = "0.2.0" },
    [pscustomobject]@{ Name = "livekit-protocol"; Version = "0.10.0" },
    [pscustomobject]@{ Name = "livekit-region"; Version = "0.1.2" },
    [pscustomobject]@{ Name = "livekit-rpc"; Version = "0.4.1" },
    [pscustomobject]@{ Name = "livekit-signaling"; Version = "0.4.0" },
    [pscustomobject]@{ Name = "webrtc-sys-build"; Version = "0.3.21" }
)

function Assert-Equal {
    param([object]$Actual, [object]$Expected, [string]$Description)
    if ([string]$Actual -cne [string]$Expected) {
        throw "$Description failed. Expected '$Expected'; got '$Actual'."
    }
}

function Get-Sha256 {
    param([string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-livekit-crate-evidence-test-" + [guid]::NewGuid().ToString("N"))
$cacheRoot = Join-Path $tempRoot "registry-cache"
$sourceRoot = Join-Path $tempRoot "crate-source"
$outputRoot = Join-Path $tempRoot "output"
$negativeOutput = Join-Path $tempRoot "negative-output"
$lockPath = Join-Path $tempRoot "Cargo.lock"
$negativeLockPath = Join-Path $tempRoot "Cargo-negative.lock"
New-Item -ItemType Directory -Path $cacheRoot -Force | Out-Null
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null

try {
    $lockBlocks = New-Object System.Collections.Generic.List[string]
    for ($index = 0; $index -lt $packages.Count; $index++) {
        $package = $packages[$index]
        $rootName = "$($package.Name)-$($package.Version)"
        $packageSource = Join-Path $sourceRoot $rootName
        New-Item -ItemType Directory -Path $packageSource -Force | Out-Null

        $manifestLines = @(
            "[package]",
            ('name = "{0}"' -f $package.Name),
            ('version = "{0}"' -f $package.Version),
            'license = "Apache-2.0"'
        )
        Set-Content -LiteralPath (Join-Path $packageSource "Cargo.toml") -Value $manifestLines -Encoding UTF8

        $originalLines = @(
            "[package]",
            ('name = "{0}"' -f $package.Name),
            ('version = "{0}"' -f $package.Version),
            'license.workspace = true'
        )
        Set-Content -LiteralPath (Join-Path $packageSource "Cargo.toml.orig") -Value $originalLines -Encoding UTF8

        if (($index % 2) -eq 0) {
            Set-Content -LiteralPath (Join-Path $packageSource "LICENSE-APACHE") -Value "Synthetic Apache license fixture for $rootName." -Encoding UTF8
        }

        $archivePath = Join-Path $cacheRoot "$rootName.crate"
        & $tarCommand.Source -czf $archivePath -C $sourceRoot $rootName
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $archivePath -PathType Leaf)) {
            throw "Could not create synthetic Cargo crate archive for $rootName."
        }

        $checksum = Get-Sha256 -Path $archivePath
        $lockBlocks.Add(@(
            "[[package]]",
            ('name = "{0}"' -f $package.Name),
            ('version = "{0}"' -f $package.Version),
            'source = "registry+https://github.com/rust-lang/crates.io-index"',
            ('checksum = "{0}"' -f $checksum)
        ) -join [Environment]::NewLine)
    }

    Set-Content -LiteralPath $lockPath -Value ("version = 4" + [Environment]::NewLine + [Environment]::NewLine + ($lockBlocks -join ([Environment]::NewLine + [Environment]::NewLine))) -Encoding UTF8
    & $exporter -CargoLockPath $lockPath -RegistryCacheRoot $cacheRoot -OutputDirectory $outputRoot

    $archiveCsv = Join-Path $outputRoot "livekit-standard-spdx-crate-archives.csv"
    $evidenceCsv = Join-Path $outputRoot "livekit-standard-spdx-crate-evidence-files.csv"
    $hashCsv = Join-Path $outputRoot "livekit-crate-evidence-sha256.csv"
    foreach ($required in @($archiveCsv, $evidenceCsv, $hashCsv)) {
        if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
            throw "Expected crate evidence output is missing: $required"
        }
    }

    $archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
    $evidenceRows = @(Import-Csv -LiteralPath $evidenceCsv)
    $hashRows = @(Import-Csv -LiteralPath $hashCsv)
    Assert-Equal $archiveRows.Count 12 "Exact package archive row count"
    Assert-Equal @($archiveRows | Where-Object { $_.ArchiveChecksumMatchesCargoLock -ne "True" }).Count 0 "Cargo.lock checksum mismatches"
    Assert-Equal @($archiveRows | Where-Object { $_.ManifestIdentityStatus -ne "MATCH" }).Count 0 "Published package manifest identity mismatches"
    Assert-Equal @($archiveRows | Where-Object { [int]$_.CandidateLicenseNoticeFileCount -gt 0 }).Count 6 "Packages with fixture license file"
    Assert-Equal @($archiveRows | Where-Object { [int]$_.CandidateLicenseNoticeFileCount -eq 0 }).Count 6 "Packages without fixture license file"
    Assert-Equal @($evidenceRows | Where-Object { $_.EvidenceType -eq "PUBLISHED_CRATE_ARCHIVE" }).Count 12 "Published crate archive copy count"
    Assert-Equal $evidenceRows.Count 42 "Archive, manifest and license/notice evidence count"

    foreach ($record in $evidenceRows) {
        if (-not (Test-Path -LiteralPath $record.ArtifactPath -PathType Leaf)) {
            throw "Evidence copy missing: $($record.ArtifactPath)"
        }
        Assert-Equal (Get-Sha256 -Path $record.ArtifactPath) $record.Sha256 "Evidence SHA-256 for $($record.Package)/$($record.RelativePath)"
        Assert-Equal (Get-Item -LiteralPath $record.ArtifactPath).Length ([int64]$record.SizeBytes) "Evidence size for $($record.Package)/$($record.RelativePath)"
    }

    foreach ($record in $hashRows) {
        $path = Join-Path $outputRoot $record.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            throw "Review-package manifest references a missing file: $path"
        }
        Assert-Equal (Get-Sha256 -Path $path) $record.Sha256 "Review-package SHA-256 for $($record.RelativePath)"
        Assert-Equal (Get-Item -LiteralPath $path).Length ([int64]$record.SizeBytes) "Review-package size for $($record.RelativePath)"
    }

    $negativeLock = Get-Content -LiteralPath $lockPath -Raw
    $checksumLine = Get-Content -LiteralPath $lockPath | Where-Object { $_ -match '^\s*checksum\s*=' } | Select-Object -First 1
    if ([string]::IsNullOrWhiteSpace($checksumLine)) {
        throw "Could not locate checksum for negative Cargo.lock fixture."
    }
    $checksumIndex = $negativeLock.IndexOf($checksumLine, [System.StringComparison]::Ordinal)
    if ($checksumIndex -lt 0) {
        throw "Could not locate the exact checksum line in the negative Cargo.lock fixture."
    }
    $badChecksumLine = "checksum = " + [char]34 + ("0" * 64) + [char]34
    $negativeLock = $negativeLock.Substring(0, $checksumIndex) + $badChecksumLine + $negativeLock.Substring($checksumIndex + $checksumLine.Length)
    Set-Content -LiteralPath $negativeLockPath -Value $negativeLock -Encoding UTF8

    $badChecksumRejected = $false
    try {
        & $exporter -CargoLockPath $negativeLockPath -RegistryCacheRoot $cacheRoot -OutputDirectory $negativeOutput
    }
    catch {
        $badChecksumRejected = $true
    }
    if (-not $badChecksumRejected) {
        throw "Exporter accepted a crate archive that does not match its Cargo.lock checksum."
    }

    Write-Host "[PASS] Captured all 12 expected package archives from the exact lockfile fixture."
    Write-Host "[PASS] Matched every crate archive SHA-256 to Cargo.lock."
    Write-Host "[PASS] Verified normalized package manifests and license expressions."
    Write-Host "[PASS] Retained all 12 original .crate archives and hashed present license candidates while retaining no-file packages as OPEN."
    Write-Host "[PASS] Independently verified all evidence and compact manifest file hashes/sizes."
    Write-Host "[PASS] Rejected a deliberately incorrect Cargo.lock checksum."
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}
)
    if (-not $firstChecksum.Success) {
        throw "Could not locate checksum for negative Cargo.lock fixture."
    }
    $badChecksumLine = 'checksum = "' + ("0" * 64) + '"'
    $negativeLock = $negativeLock.Substring(0, $firstChecksum.Index) + $badChecksumLine + $negativeLock.Substring($firstChecksum.Index + $firstChecksum.Length)
    Set-Content -LiteralPath $negativeLockPath -Value $negativeLock -Encoding UTF8

    $badChecksumRejected = $false
    try {
        & $exporter -CargoLockPath $negativeLockPath -RegistryCacheRoot $cacheRoot -OutputDirectory $negativeOutput
    }
    catch {
        $badChecksumRejected = $true
    }
    if (-not $badChecksumRejected) {
        throw "Exporter accepted a crate archive that does not match its Cargo.lock checksum."
    }

    Write-Host "[PASS] Captured all 12 expected package archives from the exact lockfile fixture."
    Write-Host "[PASS] Matched every crate archive SHA-256 to Cargo.lock."
    Write-Host "[PASS] Verified normalized package manifests and license expressions."
    Write-Host "[PASS] Retained all 12 original .crate archives and hashed present license candidates while retaining no-file packages as OPEN."
    Write-Host "[PASS] Independently verified all evidence and compact manifest file hashes/sizes."
    Write-Host "[PASS] Rejected a deliberately incorrect Cargo.lock checksum."
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}
