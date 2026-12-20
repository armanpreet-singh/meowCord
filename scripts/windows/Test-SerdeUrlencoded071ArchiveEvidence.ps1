[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$exporter=Join-Path $PSScriptRoot "Export-SerdeUrlencoded071ArchiveEvidence.ps1"
$tar=Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required for serde_urlencoded archive fixtures." }
function Write-Utf8([string]$Path,[string]$Text) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force | Out-Null
    [System.IO.File]::WriteAllText($Path,$Text,([System.Text.UTF8Encoding]::new($false)))
}
function Get-Sha256([string]$Path) { return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function New-SerdeUrlencoded071Fixture([string]$Root,[string]$Output,[string]$License="MIT/Apache-2.0",[bool]$IncludeVcs=$true,[bool]$IncludeApache=$true,[bool]$IncludeMit=$true,[bool]$IncludeOriginalManifest=$true) {
    $packageDirectory=Join-Path $Root "serde_urlencoded-0.7.1"
    $manifest=@("[package]",'name = "serde_urlencoded"','version = "0.7.1"','repository = "https://github.com/nox/serde_urlencoded"',('license = "'+$License+'"')) -join [Environment]::NewLine
    $manifest += [Environment]::NewLine
    Write-Utf8 (Join-Path $packageDirectory "Cargo.toml") $manifest
    if ($IncludeOriginalManifest) { Write-Utf8 (Join-Path $packageDirectory "Cargo.toml.orig") $manifest }
    if ($IncludeApache) { Write-Utf8 (Join-Path $packageDirectory "LICENSE-APACHE") "Apache-2.0 fixture license text." }
    if ($IncludeMit) { Write-Utf8 (Join-Path $packageDirectory "LICENSE-MIT") "MIT fixture license text." }
    Write-Utf8 (Join-Path $packageDirectory "README.md") "Licensed under either Apache-2.0 or MIT, at your option."
    Write-Utf8 (Join-Path $packageDirectory ".gitignore") "target/"
    Write-Utf8 (Join-Path $packageDirectory "src/lib.rs") "pub fn fixture() {}"
    if ($IncludeVcs) {
        $vcs=@{git=@{sha1="0123456789abcdef0123456789abcdef01234567"};path_in_vcs=""}
        Write-Utf8 (Join-Path $packageDirectory ".cargo_vcs_info.json") (($vcs | ConvertTo-Json -Depth 4)+[Environment]::NewLine)
    }
    $archivePath=Join-Path $Output "serde_urlencoded-0.7.1.crate"
    New-Item -ItemType Directory -Path (Split-Path -Parent $archivePath) -Force | Out-Null
    & $tar.Source -czf $archivePath -C $Root "serde_urlencoded-0.7.1" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not create serde_urlencoded fixture archive." }
    return $archivePath
}
function New-LockFile([string]$Path,[string]$Checksum) {
    $text=@("[[package]]",'name = "serde_urlencoded"','version = "0.7.1"','source = "registry+https://github.com/rust-lang/crates.io-index"',('checksum = "'+$Checksum+'"')) -join [Environment]::NewLine
    Write-Utf8 $Path ($text+[Environment]::NewLine)
}
function Invoke-ExporterFailure([scriptblock]$Action,[string]$FailureName) {
    $failed=$false
    try { & $Action } catch { $failed=$true }
    if (-not $failed) { throw "Expected serde_urlencoded negative fixture to fail: $FailureName" }
}
$temporary=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-serde_urlencoded-fixtures-"+[guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $temporary -Force | Out-Null
try {
    $positiveRoot=Join-Path $temporary "positive"; $positiveCache=Join-Path $positiveRoot "cache\registry"; $positiveOutput=Join-Path $positiveRoot "output"; $positiveLock=Join-Path $positiveRoot "Cargo.lock"
    New-Item -ItemType Directory -Path $positiveRoot,$positiveCache -Force | Out-Null
    $positiveArchive=New-SerdeUrlencoded071Fixture -Root (Join-Path $positiveRoot "package") -Output $positiveCache
    $positiveHash=Get-Sha256 $positiveArchive
    New-LockFile -Path $positiveLock -Checksum $positiveHash
    & $exporter -CargoLockPath $positiveLock -RegistryCacheRoot $positiveCache -OutputDirectory $positiveOutput -ExpectedChecksumForFixture @{serde_urlencoded=$positiveHash}
    if ($LASTEXITCODE -ne 0) { throw "Positive serde_urlencoded fixture failed." }
    $row=Import-Csv (Join-Path $positiveOutput "serde_urlencoded-crate-archive.csv")
    if ($row.Package -cne "serde_urlencoded" -or $row.Version -cne "0.7.1" -or $row.ArchiveChecksumMatchesCargoLock -cne "True" -or
        $row.LicenseExpressionOriginal -cne "MIT/Apache-2.0" -or $row.CargoVcsMetadataPresent -cne "True" -or
        $row.LicenseNoticeCandidateCount -ne "2" -or $row.LicenseNoticeCandidatePaths -cne "LICENSE-APACHE;LICENSE-MIT") {
        throw "Positive serde_urlencoded fixture produced unexpected archive evidence."
    }

    $badLockRoot=Join-Path $temporary "bad-lock"; $badLockCache=Join-Path $badLockRoot "cache\registry"
    New-Item -ItemType Directory -Path $badLockRoot,$badLockCache -Force | Out-Null
    $badLockArchive=New-SerdeUrlencoded071Fixture -Root (Join-Path $badLockRoot "package") -Output $badLockCache
    $badLockHash=Get-Sha256 $badLockArchive
    $wrongHash=if ($badLockHash.EndsWith("0")) {$badLockHash.Substring(0,63)+"1"} else {$badLockHash.Substring(0,63)+"0"}
    New-LockFile -Path (Join-Path $badLockRoot "Cargo.lock") -Checksum $wrongHash
    Invoke-ExporterFailure { & $exporter -CargoLockPath (Join-Path $badLockRoot "Cargo.lock") -RegistryCacheRoot $badLockCache -OutputDirectory (Join-Path $badLockRoot "out") -ExpectedChecksumForFixture @{serde_urlencoded=$badLockHash} } "lock checksum drift"

    $badLicenseRoot=Join-Path $temporary "bad-license"; $badLicenseCache=Join-Path $badLicenseRoot "cache\registry"
    New-Item -ItemType Directory -Path $badLicenseRoot,$badLicenseCache -Force | Out-Null
    $badLicenseArchive=New-SerdeUrlencoded071Fixture -Root (Join-Path $badLicenseRoot "package") -Output $badLicenseCache -License "MIT OR Apache-2.0"
    $badLicenseHash=Get-Sha256 $badLicenseArchive
    New-LockFile -Path (Join-Path $badLicenseRoot "Cargo.lock") -Checksum $badLicenseHash
    Invoke-ExporterFailure { & $exporter -CargoLockPath (Join-Path $badLicenseRoot "Cargo.lock") -RegistryCacheRoot $badLicenseCache -OutputDirectory (Join-Path $badLicenseRoot "out") -ExpectedChecksumForFixture @{serde_urlencoded=$badLicenseHash} } "raw license drift"

    $missingApacheRoot=Join-Path $temporary "missing-apache"; $missingApacheCache=Join-Path $missingApacheRoot "cache\registry"
    New-Item -ItemType Directory -Path $missingApacheRoot,$missingApacheCache -Force | Out-Null
    $missingApacheArchive=New-SerdeUrlencoded071Fixture -Root (Join-Path $missingApacheRoot "package") -Output $missingApacheCache -IncludeApache $false
    $missingApacheHash=Get-Sha256 $missingApacheArchive
    New-LockFile -Path (Join-Path $missingApacheRoot "Cargo.lock") -Checksum $missingApacheHash
    Invoke-ExporterFailure { & $exporter -CargoLockPath (Join-Path $missingApacheRoot "Cargo.lock") -RegistryCacheRoot $missingApacheCache -OutputDirectory (Join-Path $missingApacheRoot "out") -ExpectedChecksumForFixture @{serde_urlencoded=$missingApacheHash} } "missing Apache license text"

    $missingVcsRoot=Join-Path $temporary "missing-vcs"; $missingVcsCache=Join-Path $missingVcsRoot "cache\registry"
    New-Item -ItemType Directory -Path $missingVcsRoot,$missingVcsCache -Force | Out-Null
    $missingVcsArchive=New-SerdeUrlencoded071Fixture -Root (Join-Path $missingVcsRoot "package") -Output $missingVcsCache -IncludeVcs $false
    $missingVcsHash=Get-Sha256 $missingVcsArchive
    New-LockFile -Path (Join-Path $missingVcsRoot "Cargo.lock") -Checksum $missingVcsHash
    Invoke-ExporterFailure { & $exporter -CargoLockPath (Join-Path $missingVcsRoot "Cargo.lock") -RegistryCacheRoot $missingVcsCache -OutputDirectory (Join-Path $missingVcsRoot "out") -ExpectedChecksumForFixture @{serde_urlencoded=$missingVcsHash} } "missing Cargo VCS metadata"

    $missingManifestRoot=Join-Path $temporary "missing-manifest"; $missingManifestCache=Join-Path $missingManifestRoot "cache\registry"
    New-Item -ItemType Directory -Path $missingManifestRoot,$missingManifestCache -Force | Out-Null
    $missingManifestArchive=New-SerdeUrlencoded071Fixture -Root (Join-Path $missingManifestRoot "package") -Output $missingManifestCache -IncludeOriginalManifest $false
    $missingManifestHash=Get-Sha256 $missingManifestArchive
    New-LockFile -Path (Join-Path $missingManifestRoot "Cargo.lock") -Checksum $missingManifestHash
    Invoke-ExporterFailure { & $exporter -CargoLockPath (Join-Path $missingManifestRoot "Cargo.lock") -RegistryCacheRoot $missingManifestCache -OutputDirectory (Join-Path $missingManifestRoot "out") -ExpectedChecksumForFixture @{serde_urlencoded=$missingManifestHash} } "missing Cargo.toml.orig"
}
finally { if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Recurse -Force } }
Write-Host "[PASS] serde_urlencoded 0.7.1 archive fixtures: positive, lock drift, raw license drift, missing license, missing VCS and missing original manifest."
