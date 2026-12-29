[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Import-Module (Join-Path $PSScriptRoot "SpdxValidatorOrchestration.psm1") -Force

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

$exportedCommands = @(Get-Command -Module SpdxValidatorOrchestration)
Assert-Equal -Name "single public orchestration command" -Expected 1 -Actual $exportedCommands.Count
Assert-Equal -Name "public command name" -Expected "Invoke-SpdxDependencyLicenseValidation" -Actual $exportedCommands[0].Name

$orchestrationModuleText = Get-Content -LiteralPath (Join-Path $PSScriptRoot "SpdxValidatorOrchestration.psm1") -Raw
$expectedComponentImports = @(
    "SpdxRustBatchAdapter.psm1",
    "SpdxInventoryMapping.psm1",
    "SpdxValidationReport.psm1",
    "SpdxPowerShellReferenceParser.psm1",
    "SpdxParserCompatibility.psm1"
)
foreach ($componentModule in $expectedComponentImports) {
    Assert-Equal -Name "component imported by orchestration module: $componentModule" -Expected $true -Actual $orchestrationModuleText.Contains($componentModule)
}
$topLevelImportCount = [regex]::Matches($orchestrationModuleText, "(?m)^Import-Module ").Count
Assert-Equal -Name "component imports are declared once at module scope" -Expected 5 -Actual $topLevelImportCount
$exportStatementCount = [regex]::Matches($orchestrationModuleText, "(?m)^Export-ModuleMember ").Count
Assert-Equal -Name "module declares one explicit export statement" -Expected 1 -Actual $exportStatementCount

Assert-Throws -Name "missing inventory argument" -ExpectedMessage "InventoryCsvPath is required" -Action {
    Invoke-SpdxDependencyLicenseValidation
}

$testRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowcord-spdx-orchestration-" + [Guid]::NewGuid().ToString("N"))
[void](New-Item -ItemType Directory -Path $testRoot -Force)
try {
    $missingCsv = Join-Path $testRoot "missing.csv"
    Assert-Throws -Name "missing inventory file" -ExpectedMessage "Dependency inventory CSV not found" -Action {
        Invoke-SpdxDependencyLicenseValidation -InventoryCsvPath $missingCsv
    }

    $emptyCsv = Join-Path $testRoot "empty.csv"
    Set-Content -LiteralPath $emptyCsv -Value "Project,Kind,Name,Version,PackageId,LicenseExpression" -Encoding UTF8
    $emptyOutput = Join-Path $testRoot "output"
    Assert-Throws -Name "empty inventory rejected before Rust execution" -ExpectedMessage "Dependency inventory CSV is empty" -Action {
        Invoke-SpdxDependencyLicenseValidation -InventoryCsvPath $emptyCsv -OutputDirectory $emptyOutput
    }
    Assert-Equal -Name "output directory initialized before inventory processing" -Expected $true -Actual (Test-Path -LiteralPath $emptyOutput -PathType Container)

    $entrypointText = Get-Content -LiteralPath (Join-Path $PSScriptRoot "Validate-DependencyLicenseExpressions.ps1") -Raw
    Assert-Equal -Name "entrypoint delegates to orchestration module" -Expected $true -Actual ($entrypointText.Contains("SpdxValidatorOrchestration.psm1") -and $entrypointText.Contains("Invoke-SpdxDependencyLicenseValidation"))
    Assert-Equal -Name "entrypoint does not import component modules" -Expected $false -Actual ($entrypointText -match "Spdx(RustBatchAdapter|InventoryMapping|ValidationReport|PowerShellReferenceParser|ParserCompatibility)\.psm1")
    Assert-Equal -Name "entrypoint does not own validation pipeline" -Expected $false -Actual ($entrypointText -match "Get-SpdxParserGoldenCases|Invoke-SpdxRustValidationBatch|Export-Csv|New-SpdxValidationMarkdownReportLines")
}
finally {
    Remove-Item -LiteralPath $testRoot -Recurse -Force
}

Write-Host "[PASS] SPDX validator orchestration tests passed ($script:Assertions assertions; no Cargo or Rust process required)."
