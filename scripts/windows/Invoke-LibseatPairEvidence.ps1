[CmdletBinding()]
param(
    [string]$LiveKitCargoLockPath,
    [string]$SlintCargoLockPath,
    [string]$OutputRoot
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
if ([string]::IsNullOrWhiteSpace($LiveKitCargoLockPath)) { $LiveKitCargoLockPath = Join-Path $RepoRoot "poc\livekit-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($SlintCargoLockPath)) { $SlintCargoLockPath = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($OutputRoot)) { $OutputRoot = Join-Path ([System.IO.Path]::GetTempPath()) "meowCord-libseat-pair-evidence" }
$OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$archiveRoot = Join-Path $OutputRoot "libseat-pair-crate-archive-evidence"
$sourceRoot = Join-Path $OutputRoot "libseat-pair-upstream-source-evidence"

function Assert-FileManifest([string]$Root, [string]$ManifestPath, [string]$Label) {
    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) { throw "$Label SHA-256 manifest is missing." }
    $records = @(Import-Csv -LiteralPath $ManifestPath)
    if ($records.Count -eq 0) { throw "$Label SHA-256 manifest is empty." }
    $prefix = [System.IO.Path]::GetFullPath($Root).TrimEnd([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)) + [System.IO.Path]::DirectorySeparatorChar
    foreach ($record in $records) {
        $file = [System.IO.Path]::GetFullPath((Join-Path $Root $record.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)))
        if (-not $file.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $file -PathType Leaf)) {
            throw "$Label manifest path is missing or escapes its evidence root: $file"
        }
        $hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
        $size = [int64](Get-Item -LiteralPath $file).Length
        if ($hash -cne ([string]$record.Sha256).ToLowerInvariant() -or $size -ne [int64]$record.SizeBytes) {
            throw "$Label manifest hash/size mismatch: $file"
        }
    }
    return $records.Count
}

& (Join-Path $PSScriptRoot "Export-LibseatPairCrateArchiveEvidence.ps1") -LiveKitCargoLockPath $LiveKitCargoLockPath -SlintCargoLockPath $SlintCargoLockPath -OutputDirectory $archiveRoot
if ($LASTEXITCODE -ne 0) { throw "libseat pair archive exporter failed with exit code $LASTEXITCODE." }
& (Join-Path $PSScriptRoot "Test-LibseatPairCrateArchiveEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "libseat pair archive fixture failed with exit code $LASTEXITCODE." }

$archiveCsv = Join-Path $archiveRoot "libseat-pair-crate-archives.csv"
$crosswalkCsv = Join-Path $archiveRoot "libseat-pair-project-lock-crosswalk.csv"
$archiveFilesCsv = Join-Path $archiveRoot "libseat-pair-crate-evidence-files.csv"
$packageFilesCsv = Join-Path $archiveRoot "libseat-pair-package-files.csv"
$archiveManifest = Join-Path $archiveRoot "libseat-pair-crate-evidence-sha256.csv"
foreach ($path in @($archiveCsv, $crosswalkCsv, $archiveFilesCsv, $packageFilesCsv, $archiveManifest)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required libseat archive evidence output is missing: $path" }
}
$archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
$archiveCrosswalk = @(Import-Csv -LiteralPath $crosswalkCsv)
$packageRows = @(Import-Csv -LiteralPath $packageFilesCsv)
if ($archiveRows.Count -ne 2 -or $archiveCrosswalk.Count -ne 2) { throw "Expected two distinct published crate archive/crosswalk rows." }
foreach ($identity in @(
    @{ Name = "libseat"; Version = "0.2.4"; Checksum = "6656c69b6e0366ffb83faa232f3e4fda5fc91161722d140f2c95ce2e90b1ef31"; Commit = "00a7f14ae1cac8e475ec90bfdfb05884f53e1d0c"; Path = "" },
    @{ Name = "libseat-sys"; Version = "0.2.0"; Checksum = "e8a484fa48be5f62a8d3ffed767779d0ab808cfead91de98ef4362d469097dfb"; Commit = "cfc67eeb449b5a034a192a2fa8d23ca44d59832d"; Path = "libseat-sys" }
)) {
    $identityRows = @($archiveRows | Where-Object { $_.Package -ceq $identity.Name -and $_.Version -ceq $identity.Version })
    if ($identityRows.Count -ne 1 -or $identityRows[0].CargoLockChecksumSha256 -cne $identity.Checksum -or
        $identityRows[0].ArchiveSha256 -cne $identity.Checksum -or $identityRows[0].ArchiveChecksumMatchesCargoLock -cne "True" -or
        $identityRows[0].VcsCommit -cne $identity.Commit -or $identityRows[0].ExpectedUpstreamPackagePath -cne $identity.Path -or
        $identityRows[0].NormalizedManifestLicense -cne "MIT" -or $identityRows[0].NativeBuildSignal -cne "YES") {
        throw "Archive identity, checksum or separate source pin mismatch for $($identity.Name)."
    }
}
$archiveFileCount = Assert-FileManifest $archiveRoot $archiveManifest "Published libseat crate archives"

& (Join-Path $PSScriptRoot "Export-LibseatPairUpstreamSourceEvidence.ps1") -ArchiveEvidenceDirectory $archiveRoot -OutputDirectory $sourceRoot
if ($LASTEXITCODE -ne 0) { throw "libseat pair source exporter failed with exit code $LASTEXITCODE." }
& (Join-Path $PSScriptRoot "Test-LibseatPairUpstreamSourceEvidence.ps1")
if ($LASTEXITCODE -ne 0) { throw "libseat pair source fixture failed with exit code $LASTEXITCODE." }

$sourceCrosswalkPath = Join-Path $sourceRoot "libseat-pair-source-crosswalk.csv"
$sourceEvidencePath = Join-Path $sourceRoot "libseat-pair-source-evidence.csv"
$sourceProbesPath = Join-Path $sourceRoot "libseat-pair-source-license-path-probes.csv"
$packageContextPath = Join-Path $sourceRoot "libseat-pair-package-context-probes.csv"
$sourceManifest = Join-Path $sourceRoot "libseat-pair-source-sha256.csv"
foreach ($path in @($sourceCrosswalkPath, $sourceEvidencePath, $sourceProbesPath, $packageContextPath, $sourceManifest)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required libseat source evidence output is missing: $path" }
}
$sourceCrosswalk = @(Import-Csv -LiteralPath $sourceCrosswalkPath)
$sourceRecords = @(Import-Csv -LiteralPath $sourceEvidencePath)
$probes = @(Import-Csv -LiteralPath $sourceProbesPath)
$packageContext = @(Import-Csv -LiteralPath $packageContextPath)
$libseatRows = @($sourceCrosswalk | Where-Object Package -eq "libseat")
$sysRows = @($sourceCrosswalk | Where-Object Package -eq "libseat-sys")
if ($libseatRows.Count -eq 0 -or $sysRows.Count -eq 0 -or
    @($sourceCrosswalk | Where-Object ArchiveMatchesPinnedSource -ne "True").Count -ne 0) {
    throw "Both package source crosswalks must be non-empty and every archive/source byte comparison must pass."
}
if ($probes.Count -ne 28) { throw "Expected 28 root and libseat-sys license/notice source-path probes; found $($probes.Count)." }
if ($packageContext.Count -ne 2 -or @($packageContext | Where-Object ContextType -ne "PACKAGE_GENERATED_LOCKFILE_CONTEXT").Count -ne 0 -or
    @($packageContext | Where-Object UpstreamGitTreeStatus -ne "NOT_TRACKED_IN_UPSTREAM_TREE").Count -ne 0) {
    throw "Expected two package Cargo.lock context records, both absent from their exact pinned upstream Git trees."
}
if (@($packageContext | Where-Object Package -eq "libseat").Count -ne 1 -or
    @($packageContext | Where-Object Package -eq "libseat-sys").Count -ne 1) {
    throw "Generated Cargo.lock context must be recorded separately for each published package."
}
$sourceFileCount = Assert-FileManifest $sourceRoot $sourceManifest "Pinned libseat upstream source"
Write-Host "[PASS] Two exact Cargo.lock archive rows and embedded Cargo VCS commit pins are distinct and verified."
Write-Host "[PASS] Both package archives were reconciled against immutable upstream files by Git blob and SHA-256."
Write-Host "[PASS] Native build scripts, source package boundaries and 28 root/subcrate license path probes are recorded."
Write-Host "[PASS] Two published Cargo.lock files are captured as package context and confirmed untracked in the pinned source trees."
Write-Host "[PASS] Archive manifest entries=$archiveFileCount; source manifest entries=$sourceFileCount; source crosswalk rows=$($sourceCrosswalk.Count); package context records=$($packageContext.Count)."
Write-Host "[PASS] P0.17 libseat rows remain OPEN; evidence collection is not legal clearance."
