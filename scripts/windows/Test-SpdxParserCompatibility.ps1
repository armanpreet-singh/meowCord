[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "SpdxParserCompatibility.psm1") -Force

$script:Assertions = 0
function Assert-Equal {
    param([string]$Name,[AllowNull()][object]$Expected,[AllowNull()][object]$Actual)
    if ([string]$Expected -cne [string]$Actual) {
        throw "$Name failed: expected '$Expected', got '$Actual'."
    }
    $script:Assertions++
}
function Assert-Sequence {
    param([string]$Name,[string[]]$Expected,[string[]]$Actual)
    $separator = [string][char]31
    if (($Expected -join $separator) -cne ($Actual -join $separator)) {
        throw "$Name failed: expected [$($Expected -join ', ')], got [$($Actual -join ', ')]."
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

$expectedFields = @(
    "ValidationStatus",
    "UsedLicenseIds",
    "UsedExceptionIds",
    "CustomLicenseRefs",
    "CustomExceptionRefs",
    "Diagnostics"
)
Assert-Sequence -Name "fixed six-field result schema" -Expected $expectedFields -Actual @(Get-SpdxParserResultFields)

$goldenCases = @(Get-SpdxParserGoldenCases)
Assert-Equal -Name "twenty golden cases retained" -Expected 20 -Actual $goldenCases.Count
Assert-Sequence -Name "golden IDs remain ordered G01-G20" -Expected @(
    "G01","G02","G03","G04","G05","G06","G07","G08","G09","G10",
    "G11","G12","G13","G14","G15","G16","G17","G18","G19","G20"
) -Actual @($goldenCases | ForEach-Object { $_.Id })

foreach ($case in $goldenCases) {
    foreach ($field in $expectedFields) {
        if ($null -eq $case.PSObject.Properties[$field]) {
            throw "Golden case $($case.Id) is missing required result field '$field'."
        }
    }

    $actualValues = [ordered]@{}
    foreach ($field in $expectedFields) {
        $actualValues[$field] = $case.$field
    }
    $syntheticActual = [pscustomobject]$actualValues
    Assert-SpdxParserResult -Actual $syntheticActual -Expected $case -Context PowerShellGolden -GoldenCase $case
    Assert-SpdxParserResult -Actual $syntheticActual -Expected $case -Context RustGolden -GoldenCase $case
    $script:Assertions++
}

$sample = $goldenCases | Where-Object { $_.Id -eq "G03" } | Select-Object -First 1
$changedActual = [pscustomobject]@{
    ValidationStatus = $sample.ValidationStatus
    UsedLicenseIds = $sample.UsedLicenseIds
    UsedExceptionIds = $sample.UsedExceptionIds
    CustomLicenseRefs = $sample.CustomLicenseRefs
    CustomExceptionRefs = $sample.CustomExceptionRefs
    Diagnostics = "changed diagnostic"
}
Assert-Throws -Name "PowerShell golden mismatch retains exact context" -ExpectedMessage "SPDX parser golden G03 failed for 'MIT OR Apache-2.0' field 'Diagnostics': expected 'SPDX expression syntax and identifiers match the pinned SPDX License List.', got 'changed diagnostic'." -Action {
    Assert-SpdxParserResult -Actual $changedActual -Expected $sample -Context PowerShellGolden -GoldenCase $sample
}
Assert-Throws -Name "Rust golden mismatch retains exact context" -ExpectedMessage "Rust SPDX parser golden G03 failed for 'MIT OR Apache-2.0' field 'Diagnostics': expected 'SPDX expression syntax and identifiers match the pinned SPDX License List.', got 'changed diagnostic'." -Action {
    Assert-SpdxParserResult -Actual $changedActual -Expected $sample -Context RustGolden -GoldenCase $sample
}

$packageExpected = [pscustomobject]@{
    ValidationStatus = "VALID"
    UsedLicenseIds = "MIT"
    UsedExceptionIds = ""
    CustomLicenseRefs = ""
    CustomExceptionRefs = ""
    Diagnostics = "expected"
}
$packageActual = [pscustomobject]@{
    ValidationStatus = "VALID"
    UsedLicenseIds = "MIT"
    UsedExceptionIds = ""
    CustomLicenseRefs = ""
    CustomExceptionRefs = ""
    Diagnostics = "actual"
}
Assert-Throws -Name "inventory parity mismatch retains exact context" -ExpectedMessage "Rust/PowerShell SPDX parser parity failed for package 'registry+https://example.invalid#demo@1.0.0' field 'Diagnostics': PowerShell='expected', Rust='actual'." -Action {
    Assert-SpdxParserResult -Actual $packageActual -Expected $packageExpected -Context InventoryParity -PackageId "registry+https://example.invalid#demo@1.0.0"
}
Assert-Throws -Name "inventory parity requires package identity" -ExpectedMessage "requires a package ID" -Action {
    Assert-SpdxParserResult -Actual $packageExpected -Expected $packageExpected -Context InventoryParity
}
Assert-Throws -Name "golden comparison requires case context" -ExpectedMessage "requires a golden case" -Action {
    Assert-SpdxParserResult -Actual $packageExpected -Expected $packageExpected -Context RustGolden
}

Write-Host "[PASS] SPDX parser compatibility tests passed ($script:Assertions assertions; no parser or Rust executable required)."
