[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-AndroidNdkCrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) { throw "Android NDK archive exporter not found: $exporter" }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required for the Android NDK archive fixture." }

$packages = @(
    [pscustomobject]@{ Name="ndk"; Version="0.9.0"; Repository="https://github.com/rust-mobile/ndk"; Commit=("a" * 40); Path="ndk" },
    [pscustomobject]@{ Name="ndk-context"; Version="0.1.1"; Repository="https://github.com/rust-windowing/android-ndk-rs"; Commit=("b" * 40); Path="" },
    [pscustomobject]@{ Name="ndk-sys"; Version="0.6.0+11769913"; Repository="https://github.com/rust-mobile/ndk"; Commit=("c" * 40); Path="ndk-sys" }
)
function Write-Utf8NoBom {
    param([string]$Path, [string]$Text)
    [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}
function Get-Sha256 {
    param([string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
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
function Invoke-ExpectedFailure {
    param([scriptblock]$Action, [string]$Description)
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-android-ndk-crate-test-" + [guid]::NewGuid().ToString("N"))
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
            'license = "MIT OR Apache-2.0"',
            ('repository = "{0}"' -f $package.Repository)
        ) -join [Environment]::NewLine
        Write-Utf8NoBom -Path (Join-Path $packageDir "Cargo.toml") -Text ($manifest + [Environment]::NewLine)
        Write-Utf8NoBom -Path (Join-Path $packageDir "Cargo.toml.orig") -Text ($manifest + [Environment]::NewLine)
        $vcs = [ordered]@{
            git = [ordered]@{ sha1 = $package.Commit }
            path_in_vcs = $package.Path
        } | ConvertTo-Json -Depth 4
        Write-Utf8NoBom -Path (Join-Path $packageDir ".cargo_vcs_info.json") -Text ($vcs + [Environment]::NewLine)
        if ($package.Name -eq "ndk") {
            Write-Utf8NoBom -Path (Join-Path $packageDir "LICENSE-MIT") -Text ("fixture MIT candidate" + [Environment]::NewLine)
        }
        $archivePath = Join-Path $cache "$root.crate"
        & $tarCommand.Source -czf $archivePath -C $sourceRoot $root | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Could not create fixture archive for $root." }
        $checksums[$package.Name] = Get-Sha256 -Path $archivePath
    }

    $lockText = (New-LockRecord -Name "ndk" -Version "0.9.0" -Checksum $checksums["ndk"]) +
        (New-LockRecord -Name "ndk-context" -Version "0.1.1" -Checksum $checksums["ndk-context"]) +
        (New-LockRecord -Name "ndk-sys" -Version "0.6.0+11769913" -Checksum $checksums["ndk-sys"])
    Write-Utf8NoBom -Path $lock -Text $lockText

    & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $output
    if ($LASTEXITCODE -ne 0) { throw "Android NDK archive exporter returned non-zero exit code." }

    $archiveRows = @(Import-Csv -LiteralPath (Join-Path $output "android-ndk-crate-archives.csv"))
    if ($archiveRows.Count -ne 3) { throw "Expected three Android NDK archive rows; found $($archiveRows.Count)." }
    foreach ($row in $archiveRows) {
        if ($row.ArchiveChecksumMatchesCargoLock -ne "True" -or $row.ManifestIdentityStatus -ne "MATCH" -or $row.NormalizedManifestLicense -ne "MIT OR Apache-2.0") {
            throw "Android NDK archive identity/checksum/license mismatch for $($row.Package) $($row.Version)."
        }
        if ($row.VcsCommit -notmatch '^[0-9a-f]{40}$' -or [string]::IsNullOrWhiteSpace($row.SourceRepository)) {
            throw "Cargo VCS provenance was not retained for $($row.Package) $($row.Version)."
        }
    }
    $evidenceRows = @(Import-Csv -LiteralPath (Join-Path $output "android-ndk-crate-evidence-files.csv"))
    if (@($evidenceRows | Where-Object EvidenceType -eq "PUBLISHED_CRATE_ARCHIVE").Count -ne 3) {
        throw "Expected three retained original Android NDK .crate archives."
    }
    if (@($evidenceRows | Where-Object EvidenceType -eq "PACKAGE_VCS_PROVENANCE").Count -ne 3) {
        throw "Expected all three Cargo VCS provenance files to be retained."
    }
    if (@($evidenceRows | Where-Object { $_.EvidenceType -eq "PACKAGE_VCS_PROVENANCE" -and $_.RelativePath -eq "cargo-vcs-info.json" }).Count -ne 3) {
        throw "Expected artifact-safe non-hidden Cargo VCS provenance copies."
    }
    if (@($evidenceRows | Where-Object { $_.Package -eq "ndk" -and $_.EvidenceType -eq "LICENSE_OR_NOTICE_FILE" }).Count -ne 1) {
        throw "Positive package license candidate was not retained."
    }
    $manifestRows = @(Import-Csv -LiteralPath (Join-Path $output "android-ndk-crate-evidence-sha256.csv"))
    if ($manifestRows.Count -lt $evidenceRows.Count) { throw "Android NDK compact hash manifest is missing evidence rows." }
    foreach ($row in $manifestRows) {
        $file = Join-Path $output $row.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Android NDK manifest path does not exist: $file" }
        if ((Get-Item -LiteralPath $file).Length -ne [int64]$row.SizeBytes -or (Get-Sha256 -Path $file) -ne $row.Sha256) {
            throw "Android NDK fixture manifest hash/size mismatch: $file"
        }
    }

    $badText = (New-LockRecord -Name "ndk" -Version "0.9.0" -Checksum ("0" * 64)) +
        (New-LockRecord -Name "ndk-context" -Version "0.1.1" -Checksum $checksums["ndk-context"]) +
        (New-LockRecord -Name "ndk-sys" -Version "0.6.0+11769913" -Checksum $checksums["ndk-sys"])
    Write-Utf8NoBom -Path $badLock -Text $badText
    Invoke-ExpectedFailure -Description "a corrupted Cargo.lock archive checksum" -Action {
        & $exporter -CargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory $negativeOutput
    }

    Write-Host "[PASS] Captured three synthetic Android NDK archives and verified archive/manifest/license/VCS evidence."
    Write-Host "[PASS] Preserved three immutable 40-character Cargo VCS commit identifiers and repository paths."
    Write-Host "[PASS] Rejected a corrupted archive checksum in Cargo.lock."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
