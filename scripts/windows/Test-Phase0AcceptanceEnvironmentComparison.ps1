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

    switch ($Expected) {
        "READY" {
            if ($Actual.Summary.Failed -ne 0 -or $Actual.Summary.ReviewRequired -ne 0) {
                throw "$Name returned READY with failure or review-required checks."
            }
        }
        "REVIEW_REQUIRED" {
            if ($Actual.Summary.Failed -ne 0 -or $Actual.Summary.ReviewRequired -lt 1) {
                throw "$Name did not report a consistent review-required summary."
            }
        }
        "REJECTED" {
            if ($Actual.Summary.Failed -lt 1) {
                throw "$Name did not report at least one failed invariant."
            }
        }
    }

    if ($Expected -ne "READY" -and $Actual.EnvironmentConsistent) {
        throw "$Name must not mark a non-ready result as environment-consistent."
    }
    Write-Host "[PASS] $Name returned $Expected with a consistent summary."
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

$wrongSchema = Copy-Manifest $clientB
$wrongSchema.SchemaVersion = 2
$rejectedSchema = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $wrongSchema
Assert-Status -Actual $rejectedSchema -Expected "REJECTED" -Name "unsupported manifest schema"

$invalidExpectedCommit = Copy-Manifest $clientB
$invalidExpectedCommit.Source.ExpectedMainCommit = "not-a-full-commit-sha"
$rejectedExpectedCommit = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $invalidExpectedCommit
Assert-Status -Actual $rejectedExpectedCommit -Expected "REJECTED" -Name "invalid expected main commit"

$unsupportedWindows = Copy-Manifest $clientB
$unsupportedWindows.Windows.Caption = "Microsoft Windows Server 2025"
$rejectedWindows = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $unsupportedWindows
Assert-Status -Actual $rejectedWindows -Expected "REJECTED" -Name "unsupported Windows host"

$invalidHash = Copy-Manifest $clientB
$invalidHash.Source.CargoConfigSha256 = "g" * 64
$rejectedHashFormat = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $invalidHash
Assert-Status -Actual $rejectedHashFormat -Expected "REJECTED" -Name "malformed Cargo config SHA-256"

$manifestHashMismatch = Copy-Manifest $clientB
$manifestHashMismatch.Source.LiveKitManifestSha256 = "e" * 64
$rejectedManifestHash = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $manifestHashMismatch
Assert-Status -Actual $rejectedManifestHash -Expected "REJECTED" -Name "different LiveKit manifest content"

$configHashMismatch = Copy-Manifest $clientB
$configHashMismatch.Source.CargoConfigSha256 = "f" * 64
$rejectedConfigHash = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $configHashMismatch
Assert-Status -Actual $rejectedConfigHash -Expected "REJECTED" -Name "different Cargo config content"

$wrongTarget = Copy-Manifest $clientB
$wrongTarget.Source.TargetTriple = "aarch64-pc-windows-msvc"
$rejectedTarget = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $wrongTarget
Assert-Status -Actual $rejectedTarget -Expected "REJECTED" -Name "unsupported MSVC target triple"

$cargoMismatch = Copy-Manifest $clientB
$cargoMismatch.Rust.CargoVersion = "cargo 1.96.0 (test)"
$reviewCargo = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $cargoMismatch
Assert-Status -Actual $reviewCargo -Expected "REVIEW_REQUIRED" -Name "different Cargo versions"

$activeToolchainMismatch = Copy-Manifest $clientB
$activeToolchainMismatch.Rust.ActiveToolchain = "1.96.0-x86_64-pc-windows-msvc"
$reviewActiveToolchain = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $activeToolchainMismatch
Assert-Status -Actual $reviewActiveToolchain -Expected "REVIEW_REQUIRED" -Name "different active rustup toolchains"

$missingVisualStudio = Copy-Manifest $clientB
$missingVisualStudio.VisualStudioVersion = "not detected"
$reviewMissingVisualStudio = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $missingVisualStudio
Assert-Status -Actual $reviewMissingVisualStudio -Expected "REVIEW_REQUIRED" -Name "missing Visual Studio toolset version"

$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$rootOutputRejected = $false
try {
    Resolve-Phase0ComparisonOutputDirectory -OutputDirectory $repositoryRoot -RepositoryRoot $repositoryRoot | Out-Null
}
catch {
    $rootOutputRejected = $_.Exception.Message -like "*outside the repository working tree*"
}
if (-not $rootOutputRejected) {
    throw "The comparison report writer must reject the repository root itself."
}
Write-Host "[PASS] comparison output equal to the repository root is rejected."

$nestedOutput = Join-Path $repositoryRoot "phase0-comparison-test-output"
$nestedOutputRejected = $false
try {
    Resolve-Phase0ComparisonOutputDirectory -OutputDirectory $nestedOutput -RepositoryRoot $repositoryRoot | Out-Null
}
catch {
    $nestedOutputRejected = $_.Exception.Message -like "*outside the repository working tree*"
}
if (-not $nestedOutputRejected) {
    throw "The comparison report writer must reject directories nested in the repository."
}
Write-Host "[PASS] comparison output nested in the repository is rejected."

$safeOutput = Join-Path ([System.IO.Path]::GetTempPath()) ("meowcord-phase0-safe-output-" + [guid]::NewGuid().ToString("N"))
$resolvedSafeOutput = Resolve-Phase0ComparisonOutputDirectory -OutputDirectory $safeOutput -RepositoryRoot $repositoryRoot
$expectedSafeOutput = [System.IO.Path]::GetFullPath($safeOutput)
if ($resolvedSafeOutput -ne $expectedSafeOutput) {
    throw "An external comparison output directory should be accepted and normalized."
}
if (Test-Path -LiteralPath $safeOutput) {
    throw "Path validation must not create the external output directory."
}
Write-Host "[PASS] comparison output outside the repository is accepted without creating it."

Write-Host "[PASS] Phase 0 client A/B environment comparison tests completed."
