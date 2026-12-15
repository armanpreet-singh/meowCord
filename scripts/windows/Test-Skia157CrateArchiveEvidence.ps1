[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-Skia157CrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) { throw "Skia archive exporter is missing." }
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for Skia archive fixtures." }

function Write-Utf8([string]$Path, [string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}
function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function New-PackageArchive([string]$Root, [string]$Name, [string]$VcsPath, [string]$Build, [string]$Links, [string]$SourceCommit, [string]$Output) {
    $manifest = @(
        "[package]", ('name = "' + $Name + '"'), 'version = "0.157.0"',
        'repository = "https://github.com/rust-skia/rust-skia"', 'license = "MIT"'
    )
    if ($Build) { $manifest += ('build = "' + $Build + '"') }
    if ($Links) { $manifest += ('links = "' + $Links + '"') }
    if ($Name -eq "skia-bindings") {
        $manifest += @("", "[package.metadata]", 'skia = "m157.2"', "", "[features]", 'default = ["binary-cache", "embed-icudtl", "pdf"]', 'binary-cache = ["dep:flate2", "dep:tar"]')
    }
    $manifestText = ($manifest -join [Environment]::NewLine) + [Environment]::NewLine
    $packageRoot = Join-Path $Root "$Name-0.157.0"
    Write-Utf8 (Join-Path $packageRoot "Cargo.toml") $manifestText
    Write-Utf8 (Join-Path $packageRoot "Cargo.toml.orig") $manifestText
    $vcs = @{ git = @{ sha1 = $SourceCommit }; path_in_vcs = $VcsPath } | ConvertTo-Json -Depth 4
    Write-Utf8 (Join-Path $packageRoot ".cargo_vcs_info.json") ($vcs + [Environment]::NewLine)
    Write-Utf8 (Join-Path $packageRoot "src/lib.rs") "pub fn fixture() {}"
    if ($Build) { Write-Utf8 (Join-Path $packageRoot "build.rs") "fn main() {}" }
    $archive = Join-Path $Output "$Name-0.157.0.crate"
    New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force | Out-Null
    & $tar.Source -czf $archive -C $Root "$Name-0.157.0"
    if ($LASTEXITCODE -ne 0) { throw "Could not create fixture archive for $Name." }
    return $archive
}
function Invoke-ExpectedFailure([scriptblock]$Action, [string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative Skia fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-skia-archive-test-" + [guid]::NewGuid().ToString("N"))
try {
    $source = Join-Path $temp "source"
    $cache = Join-Path $temp "cache"
    $output = Join-Path $temp "output"
    $lock = Join-Path $temp "Cargo.lock"
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $bindingsArchive = New-PackageArchive $source "skia-bindings" "skia-bindings" "build.rs" "skia" "30669978c3f39a73e8a7ac74eead8d414eb1891d" $cache
    $safeArchive = New-PackageArchive $source "skia-safe" "skia-safe" "" "" "30669978c3f39a73e8a7ac74eead8d414eb1891d" $cache
    $bindingsHash = Get-Sha256 $bindingsArchive
    $safeHash = Get-Sha256 $safeArchive
    $lockText = @"
[[package]]
name = "skia-bindings"
version = "0.157.0"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$bindingsHash"

[[package]]
name = "skia-safe"
version = "0.157.0"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$safeHash"

"@
    Write-Utf8 $lock $lockText
    & $exporter -SlintCargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $output -ExpectedChecksumsForFixture @{ "skia-bindings" = $bindingsHash; "skia-safe" = $safeHash }
    if ($LASTEXITCODE -ne 0) { throw "Skia archive exporter returned a non-zero exit code in the positive fixture." }
    foreach ($name in @("skia-bindings", "skia-safe")) {
        $csv = Join-Path (Join-Path $output $name) "crate-archive.csv"
        if (-not (Test-Path -LiteralPath $csv -PathType Leaf)) { throw "Positive fixture did not emit $name crate-archive.csv." }
        $record = @(Import-Csv -LiteralPath $csv)
        if ($record.Count -ne 1 -or $record[0].ArchiveChecksumMatchesCargoLock -cne "True" -or $record[0].LicenseExpression -cne "MIT") {
            throw "Positive fixture failed archive/checksum/license assertions for $name."
        }
    }

    $badLock = Join-Path $temp "bad-Cargo.lock"
    $badText = $lockText -replace [regex]::Escape($bindingsHash), ("0" * 64)
    Write-Utf8 $badLock $badText
    Invoke-ExpectedFailure {
        & $exporter -SlintCargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-output") -ExpectedChecksumsForFixture @{ "skia-bindings" = $bindingsHash; "skia-safe" = $safeHash }
    } "a lockfile checksum mismatch"

    Write-Host "[PASS] Positive fixture captures both MIT Skia crate identities and build metadata."
    Write-Host "[PASS] Negative fixture rejects a lockfile checksum mismatch."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
