[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter = Join-Path $PSScriptRoot "Export-FromVariantsPairArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) { throw "from_variants archive exporter is missing." }
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for from_variants archive fixtures." }

function Write-Utf8([string]$Path, [string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [System.IO.File]::WriteAllText($Path, $Text, ([System.Text.UTF8Encoding]::new($false)))
}
function Get-Sha256([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function New-PackageArchive([string]$Root, [string]$Name, [string]$License, [string]$Repository, [string]$VcsPath, [string]$Output) {
    $packageRootName = "$Name-1.0.2"
    $packageRoot = Join-Path $Root $packageRootName
    $manifest = @(
        "[package]",
        ('name = "' + $Name + '"'),
        'version = "1.0.2"',
        ('repository = "' + $Repository + '"'),
        ('license = "' + $License + '"')
    ) -join [Environment]::NewLine
    $manifest += [Environment]::NewLine
    Write-Utf8 (Join-Path $packageRoot "Cargo.toml") $manifest
    Write-Utf8 (Join-Path $packageRoot "Cargo.toml.orig") $manifest
    Write-Utf8 (Join-Path $packageRoot "src/lib.rs") "pub fn fixture() {}"
    $vcs = @{ git = @{ sha1 = "30669978c3f39a73e8a7ac74eead8d414eb1891d" }; path_in_vcs = $VcsPath }
    Write-Utf8 (Join-Path $packageRoot ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4) + [Environment]::NewLine)
    $archive = Join-Path $Output "$Name-1.0.2.crate"
    New-Item -ItemType Directory -Path (Split-Path -Parent $archive) -Force | Out-Null
    & $tar.Source -czf $archive -C $Root $packageRootName
    if ($LASTEXITCODE -ne 0) { throw "Could not create fixture archive for $Name." }
    return $archive
}
function Invoke-ExpectedFailure([scriptblock]$Action, [string]$Description) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    if (-not $failed) { throw "Negative from_variants fixture did not reject $Description." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-from-variants-archive-test-" + [guid]::NewGuid().ToString("N"))
try {
    $source = Join-Path $temp "source"
    $cache = Join-Path $temp "cache"
    $output = Join-Path $temp "output"
    $lock = Join-Path $temp "Cargo.lock"
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $repository = "https://github.com/TedDriggs/from_variants"
    $a = New-PackageArchive $source "from_variants" "MIT/Apache-2.0" $repository "" $cache
    $b = New-PackageArchive $source "from_variants_impl" "MIT/Apache-2.0" $repository "from_variants_impl" $cache
    $aHash = Get-Sha256 $a
    $bHash = Get-Sha256 $b
    $lockText = @"
[[package]]
name = "from_variants"
version = "1.0.2"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$aHash"

[[package]]
name = "from_variants_impl"
version = "1.0.2"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$bHash"

"@
    Write-Utf8 $lock $lockText
    & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $output -ExpectedChecksumsForFixture @{ "from_variants" = $aHash; "from_variants_impl" = $bHash }
    if ($LASTEXITCODE -ne 0) { throw "from_variants archive exporter returned a non-zero exit code in the positive fixture." }
    foreach ($name in @("from_variants", "from_variants_impl")) {
        $record = @(Import-Csv -LiteralPath (Join-Path (Join-Path $output $name) "crate-archive.csv"))
        if ($record.Count -ne 1 -or $record[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
            $record[0].LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or
            $record[0].LicenseExpressionInterpretation -cne "UNRESOLVED_LEGACY_SLASH") {
            throw "Positive archive fixture failed exact checksum or legacy-expression preservation for $name."
        }
    }

    $badLock = Join-Path $temp "bad-Cargo.lock"
    $badText = $lockText -replace [regex]::Escape($aHash), ("0" * 64)
    Write-Utf8 $badLock $badText
    Invoke-ExpectedFailure {
        & $exporter -CargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory (Join-Path $temp "bad-output") -ExpectedChecksumsForFixture @{ "from_variants" = $aHash; "from_variants_impl" = $bHash }
    } "a lockfile checksum mismatch"

    $badSourceCache = Join-Path $temp "bad-source-cache"
    New-Item -ItemType Directory -Path $badSourceCache -Force | Out-Null
    $wrongLicenseRoot = Join-Path $temp "wrong-license"
    $wrong = New-PackageArchive $wrongLicenseRoot "from_variants" "MIT OR Apache-2.0" $repository "" $badSourceCache
    Copy-Item -LiteralPath $b -Destination (Join-Path $badSourceCache "from_variants_impl-1.0.2.crate")
    $wrongHash = Get-Sha256 $wrong
    $badLicenseLock = Join-Path $temp "bad-license-Cargo.lock"
    $badLicenseText = @"
[[package]]
name = "from_variants"
version = "1.0.2"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$wrongHash"

[[package]]
name = "from_variants_impl"
version = "1.0.2"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "$bHash"

"@
    Write-Utf8 $badLicenseLock $badLicenseText
    Invoke-ExpectedFailure {
        & $exporter -CargoLockPath $badLicenseLock -RegistryCacheRoot $badSourceCache -OutputDirectory (Join-Path $temp "bad-license-output") -ExpectedChecksumsForFixture @{ "from_variants" = $wrongHash; "from_variants_impl" = $bHash }
    } "a changed license metadata string"

    Write-Host "[PASS] Positive fixtures capture both exact registry package identities."
    Write-Host "[PASS] Legacy slash metadata is preserved verbatim and left unresolved."
    Write-Host "[PASS] Negative fixtures reject lockfile checksum and metadata drift."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
