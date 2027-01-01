Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Import-Module (Join-Path $PSScriptRoot "Phase0AcceptanceEnvironment.psm1") -Force

$commit = "a" * 40
$hash = "b" * 64
$base = @{
    ClientLabel = "A"
    ExpectedCommit = $commit
    RepositoryCommit = $commit
    WorktreeClean = $true
    WindowsCaption = "Microsoft Windows 11 Pro"
    WindowsVersion = "10.0.26100"
    WindowsBuild = "26100"
    OSArchitecture = "64-bit"
    PowerShellVersion = "7.4.1"
    RustcVersion = "rustc 1.95.0 (test)"
    CargoVersion = "cargo 1.95.0 (test)"
    RustupActiveToolchain = "1.95.0-x86_64-pc-windows-msvc"
    InstalledTargets = @("x86_64-pc-windows-msvc")
    LiveKitManifestSha256 = $hash
    LiveKitLockfileSha256 = $hash
    CargoConfigSha256 = $hash
    VisualStudioVersion = "17.14.0"
}

function Copy-Manifest {
    param([object]$Manifest)
    return (ConvertFrom-Json -InputObject ($Manifest | ConvertTo-Json -Depth 10))
}

function Assert-Status {
    param(
        [object]$Actual,
        [string]$Expected,
        [string]$Name
    )

    if ($Actual.OverallStatus -ne $Expected) {
        throw "$Name returned '$($Actual.OverallStatus)' instead of '$Expected'."
    }
    Write-Host "[PASS] $Name returned $Expected."
}

$clientA = New-Phase0AcceptanceEnvironmentManifest @base
$clientBParameters = @{}
foreach ($key in $base.Keys) { $clientBParameters[$key] = $base[$key] }
$clientBParameters.ClientLabel = "B"
$clientBParameters.WindowsCaption = "Microsoft Windows 10 Enterprise"
$clientBParameters.WindowsVersion = "10.0.19045"
$clientBParameters.WindowsBuild = "19045"
$clientB = New-Phase0AcceptanceEnvironmentManifest @clientBParameters

try {
    $matched = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $clientB
}
catch {
    Write-Host "Comparison diagnostic: $($_.Exception.ToString())"
    Write-Host "Comparison stack: $($_.ScriptStackTrace)"
    throw
}
Assert-Status -Actual $matched -Expected "READY" -Name "matching clients with different supported Windows builds"
if (-not $matched.EnvironmentConsistent) {
    throw "Matching client manifests should be marked ready for the later physical test."
}
if ($matched.Summary.Informational -lt 1) {
    throw "Different Windows builds must be explicitly recorded as informational."
}

$wrongCommit = Copy-Manifest $clientB
$wrongCommit.Source.ExpectedMainCommit = "c" * 40
$wrongCommit.Source.RepositoryCommit = "c" * 40
$rejectedCommit = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $wrongCommit
Assert-Status -Actual $rejectedCommit -Expected "REJECTED" -Name "different main commits"

$dirty = Copy-Manifest $clientB
$dirty.Source.WorktreeClean = $false
$rejectedDirty = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $dirty
Assert-Status -Actual $rejectedDirty -Expected "REJECTED" -Name "dirty client checkout"

$hashMismatch = Copy-Manifest $clientB
$hashMismatch.Source.LiveKitLockfileSha256 = "d" * 64
$rejectedHash = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $hashMismatch
Assert-Status -Actual $rejectedHash -Expected "REJECTED" -Name "different LiveKit lockfile content"

$toolchainMismatch = Copy-Manifest $clientB
$toolchainMismatch.Rust.RustcVersion = "rustc 1.96.0 (test)"
$reviewToolchain = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $toolchainMismatch
Assert-Status -Actual $reviewToolchain -Expected "REVIEW_REQUIRED" -Name "different Rust toolchains"
if ($reviewToolchain.EnvironmentConsistent) {
    throw "A toolchain mismatch must not be marked ready."
}

$visualStudioMismatch = Copy-Manifest $clientB
$visualStudioMismatch.VisualStudioVersion = "17.15.0"
$reviewVisualStudio = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $visualStudioMismatch
Assert-Status -Actual $reviewVisualStudio -Expected "REVIEW_REQUIRED" -Name "different Visual Studio toolsets"

$wrongLabel = Copy-Manifest $clientB
$wrongLabel.ClientLabel = "CI"
$rejectedLabel = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $wrongLabel
Assert-Status -Actual $rejectedLabel -Expected "REJECTED" -Name "incorrect client label"

$wrongArchitecture = Copy-Manifest $clientB
$wrongArchitecture.Windows.Architecture = "32-bit"
$rejectedArchitecture = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $wrongArchitecture
Assert-Status -Actual $rejectedArchitecture -Expected "REJECTED" -Name "32-bit client architecture"

Write-Host "[PASS] Phase 0 client A/B environment comparison tests completed."
