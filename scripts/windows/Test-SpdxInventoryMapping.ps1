[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Import-Module (Join-Path $PSScriptRoot "SpdxInventoryMapping.psm1") -Force
$script:Assertions = 0

function Assert-Equal {
    param(
        [string]$Name,
        [AllowNull()]
        [object]$Expected,
        [AllowNull()]
        [object]$Actual
    )

    if ([string]$Expected -cne [string]$Actual) {
        throw "$Name failed: expected '$Expected', got '$Actual'."
    }
    $script:Assertions++
}

function Assert-Sequence {
    param(
        [string]$Name,
        [string[]]$Expected,
        [string[]]$Actual
    )

    $separator = [string][char]31
    $expectedValue = $Expected -join $separator
    $actualValue = $Actual -join $separator
    if ($expectedValue -cne $actualValue) {
        throw "$Name failed: expected [$($Expected -join ', ')], got [$($Actual -join ', ')]."
    }
    $script:Assertions++
}

function Assert-Throws {
    param(
        [string]$Name,
        [scriptblock]$Action,
        [string]$ExpectedMessage
    )

    try {
        & $Action
    }
    catch {
        if ($_.Exception.Message -notlike "*$ExpectedMessage*") {
            throw "$Name failed with unexpected error: $($_.Exception.Message)"
        }
        $script:Assertions++
        return
    }

    throw "$Name did not throw the expected error containing '$ExpectedMessage'."
}

$expectedColumns = @(
    "Project",
    "Kind",
    "Name",
    "Version",
    "PackageId",
    "LicenseExpression",
    "ValidationStatus",
    "UsedLicenseIds",
    "UsedExceptionIds",
    "CustomLicenseRefs",
    "CustomExceptionRefs",
    "Diagnostics"
)
$actualColumns = @(Get-SpdxInventoryCsvColumns)
Assert-Sequence -Name "fixed twelve-column contract" -Expected $expectedColumns -Actual $actualColumns

$packages = @(
    [pscustomobject]@{
        Project = "slint-tokio"
        Kind = "registry"
        Name = "crate-alpha"
        Version = "1.2.3"
        PackageId = "registry+https://example.invalid#crate-alpha@1.2.3"
        LicenseExpression = "MIT OR Apache-2.0"
    },
    [pscustomobject]@{
        Project = "livekit-windows"
        Kind = "git"
        Name = "crate-beta"
        Version = "0.4.5"
        PackageId = "git+https://example.invalid/repo#crate-beta@0.4.5"
        LicenseExpression = "LicenseRef-vendor"
    }
)

$parserResults = @(
    [pscustomobject]@{
        ValidationStatus = "VALID"
        UsedLicenseIds = "MIT AND/OR Apache-2.0"
        UsedExceptionIds = ""
        CustomLicenseRefs = ""
        CustomExceptionRefs = ""
        Diagnostics = "SPDX expression syntax and identifiers match the pinned SPDX License List."
    },
    [pscustomobject]@{
        ValidationStatus = "VALID_WITH_CUSTOM_REFERENCE"
        UsedLicenseIds = ""
        UsedExceptionIds = "LLVM-exception"
        CustomLicenseRefs = "LicenseRef-vendor"
        CustomExceptionRefs = "AdditionRef-third-party"
        Diagnostics = 'Custom reference requires review, including "quoted" and comma, values.'
    }
)

$mappedRows = New-Object System.Collections.Generic.List[object]
for ($index = 0; $index -lt $packages.Count; $index++) {
    [void]$mappedRows.Add((New-SpdxInventoryValidationRow -PackageRow $packages[$index] -ParserResult $parserResults[$index]))
}

Assert-Equal -Name "mapped row count" -Expected 2 -Actual $mappedRows.Count
Assert-Sequence -Name "mapped row property order" -Expected $expectedColumns -Actual @($mappedRows[0].PSObject.Properties.Name)

foreach ($field in @("Project", "Kind", "Name", "Version", "PackageId", "LicenseExpression")) {
    Assert-Equal -Name "first package identity field $field" -Expected $packages[0].$field -Actual $mappedRows[0].$field
    Assert-Equal -Name "second package identity field $field" -Expected $packages[1].$field -Actual $mappedRows[1].$field
}
foreach ($field in @("ValidationStatus", "UsedLicenseIds", "UsedExceptionIds", "CustomLicenseRefs", "CustomExceptionRefs", "Diagnostics")) {
    Assert-Equal -Name "first parser result field $field" -Expected $parserResults[0].$field -Actual $mappedRows[0].$field
    Assert-Equal -Name "second parser result field $field" -Expected $parserResults[1].$field -Actual $mappedRows[1].$field
}

# Empty parser fields remain empty strings and are not shifted or dropped.
$emptyParserResult = [pscustomobject]@{
    ValidationStatus = "NO_LICENSE_DECLARATION"
    UsedLicenseIds = ""
    UsedExceptionIds = ""
    CustomLicenseRefs = ""
    CustomExceptionRefs = ""
    Diagnostics = "Cargo metadata does not declare a license expression."
}
$emptyMappedRow = New-SpdxInventoryValidationRow -PackageRow $packages[0] -ParserResult $emptyParserResult
foreach ($field in @("UsedLicenseIds", "UsedExceptionIds", "CustomLicenseRefs", "CustomExceptionRefs")) {
    Assert-Equal -Name "empty field preserved: $field" -Expected "" -Actual $emptyMappedRow.$field
}

# CSV serialization must retain the exact fixed header, row count, order, and escaped content.
$csv = @($mappedRows.ToArray() | ConvertTo-Csv -NoTypeInformation)
$expectedHeader = '"' + ($expectedColumns -join '","') + '"'
Assert-Equal -Name "CSV header exact order" -Expected $expectedHeader -Actual $csv[0]
Assert-Equal -Name "CSV contains one header and two data rows" -Expected 3 -Actual $csv.Count

$roundTripRows = @($csv | ConvertFrom-Csv)
Assert-Equal -Name "CSV round-trip row count" -Expected 2 -Actual $roundTripRows.Count
Assert-Equal -Name "CSV round-trip first package order" -Expected $packages[0].PackageId -Actual $roundTripRows[0].PackageId
Assert-Equal -Name "CSV round-trip second package order" -Expected $packages[1].PackageId -Actual $roundTripRows[1].PackageId
Assert-Equal -Name "CSV round-trip comma and quotes" -Expected $parserResults[1].Diagnostics -Actual $roundTripRows[1].Diagnostics

# Missing source columns are rejected instead of silently producing a malformed CSV row.
$missingPackageField = [pscustomobject]@{
    Project = "slint-tokio"
    Kind = "registry"
    Name = "broken"
    Version = "0.0.1"
    PackageId = "broken-id"
}
Assert-Throws -Name "missing package license expression" -ExpectedMessage "missing required column 'LicenseExpression'" -Action {
    New-SpdxInventoryValidationRow -PackageRow $missingPackageField -ParserResult $parserResults[0]
}

$missingParserField = [pscustomobject]@{
    ValidationStatus = "VALID"
    UsedLicenseIds = "MIT"
    UsedExceptionIds = ""
    CustomLicenseRefs = ""
    CustomExceptionRefs = ""
}
Assert-Throws -Name "missing parser diagnostics" -ExpectedMessage "missing required field 'Diagnostics'" -Action {
    New-SpdxInventoryValidationRow -PackageRow $packages[0] -ParserResult $missingParserField
}

Write-Host "[PASS] SPDX inventory mapping tests passed ($script:Assertions assertions; no Rust executable required)."
