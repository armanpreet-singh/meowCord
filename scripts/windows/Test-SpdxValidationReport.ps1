[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "SpdxValidationReport.psm1") -Force
$script:Assertions = 0

function Assert-Equal {
    param([string]$Name,[AllowNull()][object]$Expected,[AllowNull()][object]$Actual)
    if ([string]$Expected -cne [string]$Actual) { throw "$Name failed: expected '$Expected', got '$Actual'." }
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
        if ($_.Exception.Message -notlike "*$ExpectedMessage*") { throw "$Name failed with unexpected error: $($_.Exception.Message)" }
        $script:Assertions++
        return
    }
    throw "$Name did not throw the expected error containing '$ExpectedMessage'."
}

$validationRows = @(
    [pscustomobject]@{ Project="demo"; Name="valid-one"; LicenseExpression="MIT"; ValidationStatus="VALID" },
    [pscustomobject]@{ Project="demo"; Name="invalid-one"; LicenseExpression="MIT AND"; ValidationStatus="INVALID_SYNTAX" },
    [pscustomobject]@{ Project="demo"; Name="unknown-one"; LicenseExpression="Not-A-Real-SPDX-License"; ValidationStatus="UNKNOWN_IDENTIFIER" },
    [pscustomobject]@{ Project="demo"; Name="deprecated-one"; LicenseExpression="AGPL-1.0"; ValidationStatus="DEPRECATED_IDENTIFIER" },
    [pscustomobject]@{ Project="demo"; Name="custom-one"; LicenseExpression="LicenseRef-vendor"; ValidationStatus="VALID_WITH_CUSTOM_REFERENCE" },
    [pscustomobject]@{ Project="demo"; Name="slash-one"; LicenseExpression="MIT/Apache-2.0"; ValidationStatus="NON_STANDARD_SEPARATOR" },
    [pscustomobject]@{ Project="demo"; Name="none-one"; LicenseExpression=""; ValidationStatus="NO_LICENSE_DECLARATION" },
    [pscustomobject]@{ Project="demo"; Name="valid-two"; LicenseExpression="Apache-2.0"; ValidationStatus="VALID" },
    [pscustomobject]@{ Project="demo"; Name="invalid-two"; LicenseExpression="(MIT OR Apache-2.0) WITH LLVM-exception"; ValidationStatus="INVALID_SYNTAX" }
)
$groups = @(Get-SpdxValidationStatusGroups -ValidationRows $validationRows)
$expectedCounts = @{
    DEPRECATED_IDENTIFIER=1; INVALID_SYNTAX=2; UNKNOWN_IDENTIFIER=1; VALID=2
    VALID_WITH_CUSTOM_REFERENCE=1; NON_STANDARD_SEPARATOR=1; NO_LICENSE_DECLARATION=1
}
$expectedStatusNames = @($expectedCounts.Keys | Sort-Object)
Assert-Sequence -Name "status groups are sorted by status name" -Expected $expectedStatusNames -Actual @($groups | ForEach-Object { $_.Name })
foreach ($group in $groups) {
    Assert-Equal -Name "status count for $($group.Name)" -Expected $expectedCounts[$group.Name] -Actual $group.Count
}

$spdxData = [pscustomobject]@{
    licenseListVersion="3.29.0"
    licenses=@([pscustomobject]@{id="MIT"},[pscustomobject]@{id="Apache-2.0"})
    exceptions=@([pscustomobject]@{id="LLVM-exception"})
    sourceRepository="https://github.com/spdx/license-list-data"
    sourceTag="v3.29.0"
    sourceCommit="abc123"
}
$expectedReportLines = @(
    "# SPDX license-expression validation","",
    "- Packages examined: 9",
    "- SPDX License List version: 3.29.0",
    "- License identifiers: 2",
    "- Exception identifiers: 1",
    "- Source: https://github.com/spdx/license-list-data, tag v3.29.0, commit abc123",
    "- Results CSV: spdx-license-expression-validation.csv","",
    "## Results by status",""
)
foreach ($statusName in $expectedStatusNames) {
    $expectedReportLines += "- $($statusName): $($expectedCounts[$statusName])"
}
$expectedReportLines += @(
    "","## Interpretation","",
    "- VALID: expression grammar and standard identifiers match the pinned SPDX data.",
    "- VALID_WITH_CUSTOM_REFERENCE: grammar is valid, but LicenseRef/AdditionRef text must be manually matched to package evidence.",
    "- DEPRECATED_IDENTIFIER: a listed SPDX identifier or exception is deprecated and requires review.",
    "- UNKNOWN_IDENTIFIER: an identifier is not in the pinned SPDX License List and is not a permitted custom reference.",
    "- INVALID_SYNTAX: the expression does not conform to the supported SPDX expression grammar.",
    "- NON_STANDARD_SEPARATOR: slash-separated Cargo metadata is preserved for manual review; it is not silently rewritten as SPDX.",
    "- NO_LICENSE_DECLARATION: Cargo metadata has no license expression.","",
    "This check validates expression syntax and identifier spelling only. It does not establish which license text applies, that a custom LicenseRef has been resolved, that candidate source files are complete, or that licenses are compatible with one another or with a project distribution model. It is not legal approval."
)
$reportLines = @(New-SpdxValidationMarkdownReportLines -ValidationRows $validationRows -SpdxData $spdxData)
Assert-Sequence -Name "Markdown report lines and wording remain exact" -Expected $expectedReportLines -Actual $reportLines

$strictFailures = @(Get-SpdxStrictFailureRows -ValidationRows $validationRows)
Assert-Equal -Name "only syntax and unknown-identifier rows are strict failures" -Expected 3 -Actual $strictFailures.Count
Assert-Sequence -Name "strict failure row order is preserved" -Expected @("invalid-one","unknown-one","invalid-two") -Actual @($strictFailures | ForEach-Object { $_.Name })
$strictExamples = @(Format-SpdxStrictFailureExamples -StrictFailures $strictFailures)
Assert-Sequence -Name "strict failure example format" -Expected @(
    "demo:invalid-one MIT AND [INVALID_SYNTAX]",
    "demo:unknown-one Not-A-Real-SPDX-License [UNKNOWN_IDENTIFIER]",
    "demo:invalid-two (MIT OR Apache-2.0) WITH LLVM-exception [INVALID_SYNTAX]"
) -Actual $strictExamples

$manyFailures = @(for ($index=1; $index -le 12; $index++) {
    [pscustomobject]@{ Project="demo"; Name="crate-$index"; LicenseExpression="bad-$index"; ValidationStatus="INVALID_SYNTAX" }
})
$limitedExamples = @(Format-SpdxStrictFailureExamples -StrictFailures $manyFailures)
Assert-Equal -Name "strict failure examples retain ten-row limit" -Expected 10 -Actual $limitedExamples.Count
Assert-Equal -Name "first example retained" -Expected "demo:crate-1 bad-1 [INVALID_SYNTAX]" -Actual $limitedExamples[0]
Assert-Equal -Name "tenth example retained" -Expected "demo:crate-10 bad-10 [INVALID_SYNTAX]" -Actual $limitedExamples[9]

$missingStatusRow = [pscustomobject]@{ Project="demo"; Name="missing-status" }
Assert-Throws -Name "grouping rejects missing status" -ExpectedMessage "missing required property 'ValidationStatus'" -Action {
    Get-SpdxValidationStatusGroups -ValidationRows @($missingStatusRow)
}
Assert-Throws -Name "strict selection rejects missing status" -ExpectedMessage "missing required property 'ValidationStatus'" -Action {
    Get-SpdxStrictFailureRows -ValidationRows @($missingStatusRow)
}
$missingMetadata = [pscustomobject]@{
    licenseListVersion="3.29.0"; licenses=@(); exceptions=@()
    sourceRepository="https://example.invalid"; sourceTag="v3.29.0"
}
Assert-Throws -Name "report rejects incomplete catalogue metadata" -ExpectedMessage "missing required property 'sourceCommit'" -Action {
    New-SpdxValidationMarkdownReportLines -ValidationRows $validationRows -SpdxData $missingMetadata
}
Write-Host "[PASS] SPDX validation report and strict-failure tests passed ($script:Assertions assertions; no Rust executable required)."
