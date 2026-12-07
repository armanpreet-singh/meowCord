[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-PbjsonCrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) { throw "pbjson crate archive exporter not found: $exporter" }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required for the pbjson archive fixture." }

$packages = @(
    [pscustomobject]@{ Name="pbjson"; Version="0.9.0" },
    [pscustomobject]@{ Name="pbjson-build"; Version="0.9.0" },
    [pscustomobject]@{ Name="pbjson-types"; Version="0.9.0" }
)
function Write-Utf8NoBom {
    param([string]$Path, [string]$Text)
    [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}
function Get-Sha256 {
    param([string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Invoke-ExpectedFailure {
    param([scriptblock]$Action, [string]$Description)
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative fixture did not reject $Description." }
}
function New-LockRecord {
    param([string]$Name, [string]$Version, [string]$Checksum)
    return @"
[[package]]
name = "$Name"
version = "$Version"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$Checksum"

"@
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-pbjson-crate-test-" + [guid]::NewGuid().ToString("N"))
$cache = Join-Path $temp "registry-cache"
$sourceRoot = Join-Path $temp "source"
$output = Join-Path $temp "output"
$negativeOutput = Join-Path $temp "negative-output"
$lock = Join-Path $temp "Cargo.lock"
$badLock = Join-Path $temp "Cargo-negative.lock"
New-Item -ItemType Directory -Path $cache -Force | Out-Null
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null

try {
    $checksums = @{}
    foreach ($package in $packages) {
        $root = "$($package.Name)-$($package.Version)"
        $packageDir = Join-Path $sourceRoot $root
        New-Item -ItemType Directory -Path $packageDir -Force | Out-Null
        $manifest = @(
            "[package]",
            ('name = "{0}"' -f $package.Name),
            ('version = "{0}"' -f $package.Version),
            'license = "MIT"'
        ) -join [Environment]::NewLine
        Write-Utf8NoBom -Path (Join-Path $packageDir "Cargo.toml") -Text ($manifest + [Environment]::NewLine)
        Write-Utf8NoBom -Path (Join-Path $packageDir "Cargo.toml.orig") -Text ($manifest + [Environment]::NewLine)
        if ($package.Name -eq "pbjson") {
            Write-Utf8NoBom -Path (Join-Path $packageDir "LICENSE") -Text ("fixture MIT candidate" + [Environment]::NewLine)
        }
        $archivePath = Join-Path $cache "$root.crate"
        & $tarCommand.Source -czf $archivePath -C $sourceRoot $root | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Could not create fixture archive for $root." }
        $checksums[$package.Name] = Get-Sha256 -Path $archivePath
    }

    $lockText = (New-LockRecord -Name "pbjson" -Version "0.9.0" -Checksum $checksums["pbjson"]) +
        (New-LockRecord -Name "pbjson-build" -Version "0.9.0" -Checksum $checksums["pbjson-build"]) +
        (New-LockRecord -Name "pbjson-types" -Version "0.9.0" -Checksum $checksums["pbjson-types"])
    Write-Utf8NoBom -Path $lock -Text $lockText

    & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $output
    if ($LASTEXITCODE -ne 0) { throw "pbjson archive exporter returned non-zero exit code." }

    $archiveRows = @(Import-Csv -LiteralPath (Join-Path $output "pbjson-crate-archives.csv"))
    if ($archiveRows.Count -ne 3) { throw "Expected three pbjson archive rows; found $($archiveRows.Count)." }
    foreach ($row in $archiveRows) {
        if ($row.ArchiveChecksumMatchesCargoLock -ne "True" -or $row.ManifestIdentityStatus -ne "MATCH" -or $row.NormalizedManifestLicense -ne "MIT") {
            throw "pbjson archive identity/checksum/license mismatch for $($row.Package) $($row.Version)."
        }
    }
    $typesRow = @($archiveRows | Where-Object { $_.Package -eq "pbjson-types" })
    if ($typesRow.Count -ne 1 -or $typesRow[0].NativeBuildSignal -ne "YES_BUILD_SCRIPT_SIGNAL_RETAINED") {
        throw "pbjson-types build-script review signal was not retained."
    }
    $evidenceRows = @(Import-Csv -LiteralPath (Join-Path $output "pbjson-crate-evidence-files.csv"))
    if (@($evidenceRows | Where-Object EvidenceType -eq "PUBLISHED_CRATE_ARCHIVE").Count -ne 3) {
        throw "Expected three retained original pbjson .crate archives."
    }
    if (@($evidenceRows | Where-Object { $_.Package -eq "pbjson" -and $_.EvidenceType -eq "LICENSE_OR_NOTICE_FILE" }).Count -ne 1) {
        throw "Positive package license candidate was not retained."
    }
    $manifestRows = @(Import-Csv -LiteralPath (Join-Path $output "pbjson-crate-evidence-sha256.csv"))
    if ($manifestRows.Count -lt $evidenceRows.Count) { throw "pbjson compact hash manifest is missing evidence rows." }
    foreach ($row in $manifestRows) {
        $file = Join-Path $output $row.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "pbjson manifest path does not exist: $file" }
        if ((Get-Item -LiteralPath $file).Length -ne [int64]$row.SizeBytes -or (Get-Sha256 -Path $file) -ne $row.Sha256) {
            throw "pbjson fixture manifest hash/size mismatch: $file"
        }
    }

    $badText = (New-LockRecord -Name "pbjson" -Version "0.9.0" -Checksum ("0" * 64)) +
        (New-LockRecord -Name "pbjson-build" -Version "0.9.0" -Checksum $checksums["pbjson-build"]) +
        (New-LockRecord -Name "pbjson-types" -Version "0.9.0" -Checksum $checksums["pbjson-types"])
    Write-Utf8NoBom -Path $badLock -Text $badText
    Invoke-ExpectedFailure -Description "a corrupted Cargo.lock archive checksum" -Action {
        & $exporter -CargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory $negativeOutput
    }

    Write-Host "[PASS] Captured three synthetic pbjson archives and verified archive/manifest/license evidence."
    Write-Host "[PASS] Preserved pbjson-types build-script signal and package-contained license candidate."
    Write-Host "[PASS] Rejected a corrupted archive checksum in Cargo.lock."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
