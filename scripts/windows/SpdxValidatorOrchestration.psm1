Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# Compose the existing single-responsibility modules once at import time.
Import-Module (Join-Path $PSScriptRoot "SpdxRustBatchAdapter.psm1") -Force
Import-Module (Join-Path $PSScriptRoot "SpdxInventoryMapping.psm1") -Force
Import-Module (Join-Path $PSScriptRoot "SpdxValidationReport.psm1") -Force
Import-Module (Join-Path $PSScriptRoot "SpdxPowerShellReferenceParser.psm1") -Force
Import-Module (Join-Path $PSScriptRoot "SpdxParserCompatibility.psm1") -Force

function Invoke-SpdxDependencyLicenseValidation {
    [CmdletBinding()]
    param(
        [AllowNull()]
        [string]$InventoryCsvPath,

        [AllowNull()]
        [string]$OutputDirectory
    )

    $RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
    $DataPath = Join-Path $PSScriptRoot "data\spdx-license-list-3.29.0.json"
    
    if ([string]::IsNullOrWhiteSpace($InventoryCsvPath)) {
        throw "InventoryCsvPath is required. Run Export-DependencyLicenseInventory.ps1 first."
    }
    
    $InventoryCsvPath = [System.IO.Path]::GetFullPath($InventoryCsvPath)
    if (-not (Test-Path -LiteralPath $InventoryCsvPath -PathType Leaf)) {
        throw "Dependency inventory CSV not found: $InventoryCsvPath"
    }
    
    if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
        $OutputDirectory = Split-Path -Parent $InventoryCsvPath
    }
    $OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
    New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
    
    if (-not (Test-Path -LiteralPath $DataPath -PathType Leaf)) {
        throw "Pinned SPDX identifier data not found: $DataPath"
    }
    
    $spdxData = Get-Content -LiteralPath $DataPath -Raw | ConvertFrom-Json
    Initialize-SpdxPowerShellReferenceParser -SpdxData $spdxData
    
    # Frozen full-result goldens and six-field comparison behavior live in the compatibility module.
    $testCases = @(Get-SpdxParserGoldenCases)
    $expectedFields = @(Get-SpdxParserResultFields)
    foreach ($testCase in $testCases) {
        $testResult = Invoke-SpdxExpressionValidation -Expression $testCase.Expression
        Assert-SpdxParserResult -Actual $testResult -Expected $testCase -Context PowerShellGolden -GoldenCase $testCase
    }
    Write-Host "[PASS] SPDX expression parser full-result golden cases passed ($($testCases.Count) cases, $($expectedFields.Count) fields each)."
    $packageRows = @(Import-Csv -LiteralPath $InventoryCsvPath)
    if ($packageRows.Count -eq 0) {
        throw "Dependency inventory CSV is empty: $InventoryCsvPath"
    }
    
    $rustExpressions = New-Object System.Collections.Generic.List[string]
    foreach ($testCase in $testCases) {
        [void]$rustExpressions.Add([string]$testCase.Expression)
    }
    foreach ($package in $packageRows) {
        [void]$rustExpressions.Add([string]$package.LicenseExpression)
    }
    
    $rustValidatorPath = Join-Path $RepoRoot "tools\spdx-validator\target\release\spdx-validator.exe"
    $rustResults = @(Invoke-SpdxRustValidationBatch -Expressions $rustExpressions.ToArray() -ExecutablePath $rustValidatorPath -WorkingDirectory $RepoRoot)
    $expectedResultCount = $testCases.Count + $packageRows.Count
    if ($rustResults.Count -ne $expectedResultCount) {
        throw "Rust SPDX validator returned $($rustResults.Count) records; expected $expectedResultCount."
    }
    
    foreach ($testCaseIndex in 0..($testCases.Count - 1)) {
        $testCase = $testCases[$testCaseIndex]
        $rustResult = $rustResults[$testCaseIndex]
        Assert-SpdxParserResult -Actual $rustResult -Expected $testCase -Context RustGolden -GoldenCase $testCase
    }
    Write-Host "[PASS] Rust SPDX parser matched all $($testCases.Count) full-result golden cases (six fields each)."
    
    $validationRows = New-Object System.Collections.Generic.List[object]
    for ($packageIndex = 0; $packageIndex -lt $packageRows.Count; $packageIndex++) {
        $package = $packageRows[$packageIndex]
        $result = $rustResults[$testCases.Count + $packageIndex]
        $referenceResult = Invoke-SpdxExpressionValidation -Expression ([string]$package.LicenseExpression)
    
        Assert-SpdxParserResult -Actual $result -Expected $referenceResult -Context InventoryParity -PackageId ([string]$package.PackageId)
    
        [void]$validationRows.Add((New-SpdxInventoryValidationRow -PackageRow $package -ParserResult $result))
    }
    Write-Host "[PASS] Rust SPDX parser matched the retained PowerShell reference for all $($packageRows.Count) inventory rows (six fields each)."
    
    $expectedCsvColumns = @(Get-SpdxInventoryCsvColumns)
    $actualCsvColumns = @($validationRows[0].PSObject.Properties.Name)
    if ($actualCsvColumns.Count -ne $expectedCsvColumns.Count) {
        throw "SPDX validation row contains $($actualCsvColumns.Count) columns; expected exactly $($expectedCsvColumns.Count)."
    }
    for ($columnIndex = 0; $columnIndex -lt $expectedCsvColumns.Count; $columnIndex++) {
        if ($actualCsvColumns[$columnIndex] -cne $expectedCsvColumns[$columnIndex]) {
            throw "SPDX validation CSV column contract mismatch at index ${columnIndex}: expected '$($expectedCsvColumns[$columnIndex])', found '$($actualCsvColumns[$columnIndex])'."
        }
    }
    
    $csvPath = Join-Path $OutputDirectory "spdx-license-expression-validation.csv"
    $validationRows.ToArray() | Export-Csv -LiteralPath $csvPath -NoTypeInformation -Encoding UTF8
    
    $groups = @(Get-SpdxValidationStatusGroups -ValidationRows $validationRows.ToArray())
    $reportLines = @(New-SpdxValidationMarkdownReportLines -ValidationRows $validationRows.ToArray() -SpdxData $spdxData)
    Set-Content -LiteralPath (Join-Path $OutputDirectory "spdx-license-expression-validation.md") -Value $reportLines -Encoding UTF8
    
    $strictFailures = @(Get-SpdxStrictFailureRows -ValidationRows $validationRows.ToArray())
    Write-Host "[PASS] Exported SPDX validation results for $($validationRows.Count) package rows."
    foreach ($group in $groups) {
        Write-Host "[INFO] $($group.Name): $($group.Count)"
    }
    
    if ($strictFailures.Count -gt 0) {
        $examples = @(Format-SpdxStrictFailureExamples -StrictFailures $strictFailures -MaximumExamples 10) -join "; "
        throw "SPDX license-expression validation found $($strictFailures.Count) strict failure(s): $examples. Inspect '$csvPath'."
    }
    
}

Export-ModuleMember -Function Invoke-SpdxDependencyLicenseValidation
