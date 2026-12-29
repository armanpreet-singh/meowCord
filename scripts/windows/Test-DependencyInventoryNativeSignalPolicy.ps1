[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Import-Module (Join-Path $PSScriptRoot "DependencyInventoryNativeSignalPolicy.psm1") -Force

$script:Assertions = 0
function Assert-Equal {
    param([string]$Name,[AllowNull()][object]$Expected,[AllowNull()][object]$Actual)
    if ([string]$Expected -cne [string]$Actual) {
        throw "$Name failed: expected '$Expected', got '$Actual'."
    }
    $script:Assertions++
}
function Assert-Throws {
    param([string]$Name,[scriptblock]$Action,[string]$ExpectedMessage)
    try { & $Action }
    catch {
        if ($_.Exception.Message -notlike "*$ExpectedMessage*") {
            throw "$Name failed with unexpected error: $($_.Exception.Message)"
        }
        $script:Assertions++
        return
    }
    throw "$Name did not throw the expected error containing '$ExpectedMessage'."
}

$command = Get-Command Assert-DependencyInventoryNativeSignalPolicy -ErrorAction Stop
Assert-Equal -Name "one policy function is exported" -Expected "Assert-DependencyInventoryNativeSignalPolicy" -Actual $command.Name

Assert-Throws -Name "Windows PoC must expose native build/link signals" -ExpectedMessage "No native build/link metadata signals were found" -Action {
    Assert-DependencyInventoryNativeSignalPolicy -ProjectName "slint-tokio" -Requirement Required -ResolvedPackageCount 314 -NativeRecordCount 0
}

Assert-DependencyInventoryNativeSignalPolicy -ProjectName "slint-tokio" -Requirement Required -ResolvedPackageCount 314 -NativeRecordCount 56
$script:Assertions++
Assert-DependencyInventoryNativeSignalPolicy -ProjectName "livekit-windows" -Requirement Required -ResolvedPackageCount 234 -NativeRecordCount 36
$script:Assertions++
Assert-DependencyInventoryNativeSignalPolicy -ProjectName "spdx-validator" -Requirement NotRequired -ResolvedPackageCount 1 -NativeRecordCount 0
$script:Assertions++

Assert-Throws -Name "unknown policy value rejected" -ExpectedMessage "Cannot validate argument" -Action {
    Assert-DependencyInventoryNativeSignalPolicy -ProjectName "broken" -Requirement Optional -ResolvedPackageCount 1 -NativeRecordCount 0
}

Write-Host "[PASS] Dependency inventory native-signal policy tests passed ($script:Assertions assertions; no Cargo or metadata process required)."
