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

function Assert-Rejected {
    param(
        [hashtable]$Overrides,
        [string]$Name
    )

    $parameters = @{}
    foreach ($key in $script:base.Keys) {
        $parameters[$key] = $script:base[$key]
    }
    foreach ($key in $Overrides.Keys) {
        $parameters[$key] = $Overrides[$key]
    }

    $rejected = $false
    try {
        $null = New-Phase0AcceptanceEnvironmentManifest @parameters
    }
    catch {
        $rejected = $true
    }

    if (-not $rejected) {
        throw "Expected environment manifest validation to reject: $Name."
    }
    Write-Host "[PASS] Rejected $Name."
}

$manifest = New-Phase0AcceptanceEnvironmentManifest @base
if ($manifest.Source.RepositoryCommit -ne $commit -or
    $manifest.Source.ExpectedMainCommit -ne $commit -or
    $manifest.Source.WorktreeClean -ne $true -or
    $manifest.ClientLabel -ne "A") {
    throw "The valid environment manifest did not preserve its source identity."
}
if ($manifest.Source.TargetTriple -ne "x86_64-pc-windows-msvc" -or
    $manifest.Rust.InstalledTargets -notcontains "x86_64-pc-windows-msvc") {
    throw "The valid environment manifest omitted the MSVC target."
}
Write-Host "[PASS] Accepted a matching, clean Windows 11 client manifest."

$clientB = @{}
foreach ($key in $base.Keys) { $clientB[$key] = $base[$key] }
$clientB.ClientLabel = "B"
$clientB.WindowsCaption = "Microsoft Windows 10 Enterprise"
$clientB.WindowsBuild = "19045"
$manifestB = New-Phase0AcceptanceEnvironmentManifest @clientB
if ($manifestB.ClientLabel -ne "B") {
    throw "Client B label was not preserved."
}
Write-Host "[PASS] Accepted a matching Windows 10 client manifest."

$ci = @{}
foreach ($key in $base.Keys) { $ci[$key] = $base[$key] }
$ci.ClientLabel = "CI"
$ci.WindowsCaption = "Microsoft Windows Server 2025 Datacenter"
$manifestCi = New-Phase0AcceptanceEnvironmentManifest @ci
if ($manifestCi.ClientLabel -ne "CI") {
    throw "CI label was not preserved."
}
Write-Host "[PASS] Accepted a Windows Server CI manifest without treating it as a physical client."

Assert-Rejected -Overrides @{ RepositoryCommit = ("c" * 40) } -Name "a commit different from the expected main commit"
Assert-Rejected -Overrides @{ WorktreeClean = $false } -Name "a dirty repository worktree"
Assert-Rejected -Overrides @{ WindowsCaption = "Microsoft Windows Server 2025 Datacenter" } -Name "Windows Server as a physical client"
Assert-Rejected -Overrides @{ OSArchitecture = "32-bit" } -Name "32-bit Windows as a physical client"
Assert-Rejected -Overrides @{ RustcVersion = "rustc 1.94.0 (test)" } -Name "Rust older than 1.95.0"
Assert-Rejected -Overrides @{ CargoVersion = "cargo 1.94.0 (test)" } -Name "Cargo older than 1.95.0"
Assert-Rejected -Overrides @{ InstalledTargets = @("aarch64-pc-windows-msvc") } -Name "missing x86_64-pc-windows-msvc target"
Assert-Rejected -Overrides @{ WindowsBuild = "" } -Name "missing Windows build metadata"

Write-Host "[PASS] Phase 0 acceptance environment manifest tests completed."
