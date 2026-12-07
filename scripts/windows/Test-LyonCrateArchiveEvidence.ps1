[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-LyonCrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) { throw "Lyon archive exporter not found: $exporter" }
$tarCommand = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tarCommand) { throw "tar.exe is required for the Lyon archive fixture." }

$packages = @(
    [pscustomobject]@{ Name="lyon_algorithms"; Version="1.0.22"; Repository="https://github.com/nical/lyon"; Commit=("a" * 40); Path="crates/algorithms" },
    [pscustomobject]@{ Name="lyon_extra"; Version="1.1.0"; Repository="https://github.com/nical/lyon"; Commit=("b" * 40); Path="crates/extra" },
    [pscustomobject]@{ Name="lyon_geom"; Version="1.0.20"; Repository="https://github.com/nical/lyon"; Commit=("c" * 40); Path="crates/geom" },
    [pscustomobject]@{ Name="lyon_path"; Version="1.0.19"; Repository="https://github.com/nical/lyon"; Commit=("d" * 40); Path="crates/path" }
)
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

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-lyon-crate-test-" + [guid]::NewGuid().ToString("N"))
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
        if ($package.Name -eq "lyon_algorithms") {
            Write-Utf8NoBom -Path (Join-Path $packageDir "LICENSE-MIT") -Text ("fixture MIT candidate" + [Environment]::NewLine)
        }
        $archivePath = Join-Path $cache "$root.crate"
        & $tarCommand.Source -czf $archivePath -C $sourceRoot $root | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Could not create fixture archive for $root." }
        $checksums[$package.Name] = Get-Sha256 -Path $archivePath
    }

    $lockText = (New-LockRecord -Name "lyon_algorithms" -Version "1.0.22" -Checksum $checksums["lyon_algorithms"]) +
        (New-LockRecord -Name "lyon_extra" -Version "1.1.0" -Checksum $checksums["lyon_extra"]) +
        (New-LockRecord -Name "lyon_geom" -Version "1.0.20" -Checksum $checksums["lyon_geom"]) +
        (New-LockRecord -Name "lyon_path" -Version "1.0.19" -Checksum $checksums["lyon_path"])
    Write-Utf8NoBom -Path $lock -Text $lockText

    & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $output
    if ($LASTEXITCODE -ne 0) { throw "Lyon archive exporter returned non-zero exit code." }

    $archiveRows = @(Import-Csv -LiteralPath (Join-Path $output "lyon-crate-archives.csv"))
    if ($archiveRows.Count -ne 4) { throw "Expected four Lyon archive rows; found $($archiveRows.Count)." }
    foreach ($row in $archiveRows) {
        if ($row.ArchiveChecksumMatchesCargoLock -ne "True" -or $row.ManifestIdentityStatus -ne "MATCH" -or $row.NormalizedManifestLicense -ne "MIT OR Apache-2.0") {
            throw "Lyon archive identity/checksum/license mismatch for $($row.Package) $($row.Version)."
        }
        if ($row.VcsCommit -notmatch '^[0-9a-f]{40}$' -or [string]::IsNullOrWhiteSpace($row.SourceRepository)) {
            throw "Cargo VCS provenance was not retained for $($row.Package) $($row.Version)."
        }
    }
    $evidenceRows = @(Import-Csv -LiteralPath (Join-Path $output "lyon-crate-evidence-files.csv"))
    if (@($evidenceRows | Where-Object EvidenceType -eq "PUBLISHED_CRATE_ARCHIVE").Count -ne 4) {
        throw "Expected four retained original Lyon .crate archives."
    }
    if (@($evidenceRows | Where-Object EvidenceType -eq "PACKAGE_VCS_PROVENANCE").Count -ne 4) {
        throw "Expected all four Cargo VCS provenance files to be retained."
    }
    if (@($evidenceRows | Where-Object { $_.EvidenceType -eq "PACKAGE_VCS_PROVENANCE" -and $_.RelativePath -eq "cargo-vcs-info.json" }).Count -ne 4) {
        throw "Expected artifact-safe non-hidden Cargo VCS provenance copies."
    }
    if (@($evidenceRows | Where-Object { $_.Package -eq "lyon_algorithms" -and $_.EvidenceType -eq "LICENSE_OR_NOTICE_FILE" }).Count -ne 1) {
        throw "Positive package license candidate was not retained."
    }
    $manifestRows = @(Import-Csv -LiteralPath (Join-Path $output "lyon-crate-evidence-sha256.csv"))
    if ($manifestRows.Count -lt $evidenceRows.Count) { throw "Lyon compact hash manifest is missing evidence rows." }
    foreach ($row in $manifestRows) {
        $file = Join-Path $output $row.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Lyon manifest path does not exist: $file" }
        if ((Get-Item -LiteralPath $file).Length -ne [int64]$row.SizeBytes -or (Get-Sha256 -Path $file) -ne $row.Sha256) {
            throw "Lyon fixture manifest hash/size mismatch: $file"
        }
    }

    $badText = (New-LockRecord -Name "lyon_algorithms" -Version "1.0.22" -Checksum ("0" * 64)) +
        (New-LockRecord -Name "lyon_extra" -Version "1.1.0" -Checksum $checksums["lyon_extra"]) +
        (New-LockRecord -Name "lyon_geom" -Version "1.0.20" -Checksum $checksums["lyon_geom"]) +
        (New-LockRecord -Name "lyon_path" -Version "1.0.19" -Checksum $checksums["lyon_path"])
    Write-Utf8NoBom -Path $badLock -Text $badText
    Invoke-ExpectedFailure -Description "a corrupted Cargo.lock archive checksum" -Action {
        & $exporter -CargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory $negativeOutput
    }

    Write-Host "[PASS] Captured four synthetic Lyon archives and verified archive/manifest/license/VCS evidence."
    Write-Host "[PASS] Preserved four immutable 40-character Cargo VCS commit identifiers and repository paths."
    Write-Host "[PASS] Rejected a corrupted archive checksum in Cargo.lock."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
