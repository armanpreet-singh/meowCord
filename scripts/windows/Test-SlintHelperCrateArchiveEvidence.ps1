[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-SlintHelperCrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) { throw "Slint helper crate exporter not found: $exporter" }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required for the Slint helper crate fixture." }

$packages = @(
    [pscustomobject]@{ Name = "const-field-offset"; Version = "0.2.1" },
    [pscustomobject]@{ Name = "const-field-offset-macro"; Version = "0.2.1" },
    [pscustomobject]@{ Name = "vtable"; Version = "0.5.1" },
    [pscustomobject]@{ Name = "vtable-macro"; Version = "0.5.1" }
)

function Assert-Equal {
    param([object]$Actual,[object]$Expected,[string]$Description)
    if ([string]$Actual -cne [string]$Expected) { throw "$Description failed. Expected '$Expected'; got '$Actual'." }
}
function Get-Sha256 {
    param([string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-slint-helper-crate-test-" + [guid]::NewGuid().ToString("N"))
$cacheRoot = Join-Path $tempRoot "registry-cache"
$sourceRoot = Join-Path $tempRoot "crate-source"
$outputRoot = Join-Path $tempRoot "output"
$negativeOutput = Join-Path $tempRoot "negative-output"
$lockPath = Join-Path $tempRoot "Cargo.lock"
$negativeLockPath = Join-Path $tempRoot "Cargo-negative.lock"
New-Item -ItemType Directory -Path $cacheRoot -Force | Out-Null
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null

try {
    $blocks = New-Object System.Collections.Generic.List[string]
    for ($index = 0; $index -lt $packages.Count; $index++) {
        $package = $packages[$index]
        $rootName = "$($package.Name)-$($package.Version)"
        $dir = Join-Path $sourceRoot $rootName
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        $manifest = @(
            "[package]",
            ('name = "{0}"' -f $package.Name),
            ('version = "{0}"' -f $package.Version),
            'license = "MIT OR Apache-2.0"'
        )
        Set-Content -LiteralPath (Join-Path $dir "Cargo.toml") -Value $manifest -Encoding UTF8
        Set-Content -LiteralPath (Join-Path $dir "Cargo.toml.orig") -Value @(
            "[package]",
            ('name = "{0}"' -f $package.Name),
            ('version = "{0}"' -f $package.Version),
            'license.workspace = true'
        ) -Encoding UTF8
        if (($index % 2) -eq 0) {
            Set-Content -LiteralPath (Join-Path $dir "LICENSE-MIT") -Value "Synthetic MIT license fixture $rootName" -Encoding UTF8
            Set-Content -LiteralPath (Join-Path $dir "LICENSE-APACHE") -Value "Synthetic Apache license fixture $rootName" -Encoding UTF8
        }
        $archivePath = Join-Path $cacheRoot "$rootName.crate"
        & $tarCommand.Source -czf $archivePath -C $sourceRoot $rootName
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $archivePath -PathType Leaf)) { throw "Could not create crate fixture for $rootName." }
        $checksum = Get-Sha256 -Path $archivePath
        $blocks.Add(@(
            "[[package]]",
            ('name = "{0}"' -f $package.Name),
            ('version = "{0}"' -f $package.Version),
            'source = "registry+https://github.com/rust-lang/crates.io-index"',
            ('checksum = "{0}"' -f $checksum)
        ) -join [Environment]::NewLine)
    }

    Set-Content -LiteralPath $lockPath -Value ("version = 4" + [Environment]::NewLine + ($blocks -join ([Environment]::NewLine + [Environment]::NewLine))) -Encoding UTF8
    & $exporter -CargoLockPath $lockPath -RegistryCacheRoot $cacheRoot -OutputDirectory $outputRoot

    $archiveCsv = Join-Path $outputRoot "slint-helper-crate-archives.csv"
    $evidenceCsv = Join-Path $outputRoot "slint-helper-crate-evidence-files.csv"
    $manifestCsv = Join-Path $outputRoot "slint-helper-crate-evidence-sha256.csv"
    foreach ($required in @($archiveCsv,$evidenceCsv,$manifestCsv)) {
        if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Missing fixture output: $required" }
    }
    $archives = @(Import-Csv -LiteralPath $archiveCsv)
    $evidence = @(Import-Csv -LiteralPath $evidenceCsv)
    $manifestRows = @(Import-Csv -LiteralPath $manifestCsv)
    Assert-Equal $archives.Count 4 "Archive record count"
    Assert-Equal @($archives | Where-Object { $_.ArchiveChecksumMatchesCargoLock -ne "True" }).Count 0 "Cargo.lock checksum mismatch count"
    Assert-Equal @($archives | Where-Object { $_.ManifestIdentityStatus -ne "MATCH" }).Count 0 "Manifest identity mismatch count"
    Assert-Equal @($archives | Where-Object { $_.NormalizedManifestLicense -ne "MIT OR Apache-2.0" }).Count 0 "MIT OR Apache-2.0 expression count"
    Assert-Equal @($evidence | Where-Object { $_.EvidenceType -eq "PUBLISHED_CRATE_ARCHIVE" }).Count 4 "Original crate archive copy count"
    Assert-Equal @($evidence | Where-Object { $_.EvidenceType -eq "NORMALIZED_PACKAGE_MANIFEST" }).Count 4 "Normalized manifest copy count"
    Assert-Equal @($archives | Where-Object { [int]$_.CandidateLicenseNoticeFileCount -gt 0 }).Count 2 "Packages with synthetic candidates"
    Assert-Equal @($archives | Where-Object { [int]$_.CandidateLicenseNoticeFileCount -eq 0 }).Count 2 "Packages without synthetic candidates"

    foreach ($row in $evidence) {
        if (-not (Test-Path -LiteralPath $row.ArtifactPath -PathType Leaf)) { throw "Evidence copy missing: $($row.ArtifactPath)" }
        Assert-Equal (Get-Sha256 -Path $row.ArtifactPath) $row.Sha256 "Evidence SHA-256 for $($row.Package)/$($row.RelativePath)"
        Assert-Equal (Get-Item -LiteralPath $row.ArtifactPath).Length ([int64]$row.SizeBytes) "Evidence size for $($row.Package)/$($row.RelativePath)"
    }
    foreach ($row in $manifestRows) {
        $path = Join-Path $outputRoot $row.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Manifest references missing file: $path" }
        Assert-Equal (Get-Sha256 -Path $path) $row.Sha256 "Manifest SHA-256 for $($row.RelativePath)"
        Assert-Equal (Get-Item -LiteralPath $path).Length ([int64]$row.SizeBytes) "Manifest size for $($row.RelativePath)"
    }

    $negativeLock = Get-Content -LiteralPath $lockPath -Raw
    $checksumLine = Get-Content -LiteralPath $lockPath | Where-Object { $_ -match '^\s*checksum\s*=' } | Select-Object -First 1
    if ([string]::IsNullOrWhiteSpace($checksumLine)) { throw "Could not locate fixture checksum line." }
    $checksumIndex = $negativeLock.IndexOf($checksumLine,[System.StringComparison]::Ordinal)
    if ($checksumIndex -lt 0) { throw "Could not locate exact fixture checksum text." }
    $badLine = "checksum = " + [char]34 + ("0" * 64) + [char]34
    $negativeLock = $negativeLock.Substring(0,$checksumIndex) + $badLine + $negativeLock.Substring($checksumIndex+$checksumLine.Length)
    Set-Content -LiteralPath $negativeLockPath -Value $negativeLock -Encoding UTF8
    $rejected = $false
    try { & $exporter -CargoLockPath $negativeLockPath -RegistryCacheRoot $cacheRoot -OutputDirectory $negativeOutput } catch { $rejected = $true }
    if (-not $rejected) { throw "Exporter accepted an archive that did not match the deliberately corrupted Cargo.lock checksum." }

    Write-Host "[PASS] Captured four exact Slint helper crate archives from the lockfile fixture."
    Write-Host "[PASS] Verified all normalized manifests use MIT OR Apache-2.0."
    Write-Host "[PASS] Retained original archives and present package-level license candidates."
    Write-Host "[PASS] Independently verified all evidence hashes and sizes."
    Write-Host "[PASS] Rejected a deliberately incorrect Cargo.lock checksum."
}
finally {
    if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force }
}
