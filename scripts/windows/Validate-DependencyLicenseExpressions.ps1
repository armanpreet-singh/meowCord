[CmdletBinding()]
param(
    [string]$InventoryCsvPath,

    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Import-Module (Join-Path $PSScriptRoot "SpdxValidatorProtocol.psm1") -Force
Import-Module (Join-Path $PSScriptRoot "SpdxInventoryMapping.psm1") -Force
Import-Module (Join-Path $PSScriptRoot "SpdxValidationReport.psm1") -Force
Import-Module (Join-Path $PSScriptRoot "SpdxPowerShellReferenceParser.psm1") -Force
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

function Invoke-SpdxRustValidationBatch {
    param(
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [string[]]$Expressions,

        [Parameter(Mandatory = $true)]
        [string]$ExecutablePath
    )

    if (-not (Test-Path -LiteralPath $ExecutablePath -PathType Leaf)) {
        throw "Rust SPDX validator executable not found: $ExecutablePath. Build it with cargo build --release --locked --manifest-path tools/spdx-validator/Cargo.toml."
    }
    if (-not [System.BitConverter]::IsLittleEndian) {
        throw "The SPDX validator framing protocol requires a little-endian host."
    }

    $utf8 = [System.Text.UTF8Encoding]::new($false, $true)
    $startInfo = New-Object System.Diagnostics.ProcessStartInfo
    $startInfo.FileName = $ExecutablePath
    $startInfo.WorkingDirectory = $RepoRoot
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.RedirectStandardInput = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true

    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $startInfo
    $records = New-Object System.Collections.Generic.List[object]

    try {
        if (-not $process.Start()) {
            throw "The Rust SPDX validator process could not be started."
        }

        $inputStream = $process.StandardInput.BaseStream
        $outputStream = $process.StandardOutput.BaseStream
        foreach ($expression in $Expressions) {
            if ($null -eq $expression) {
                $expression = ""
            }

            Write-SpdxRustFrame -Stream $inputStream -Value ([string]$expression) -Encoding $utf8 -MaximumBytes 1048576 -FieldName "input expression"
            $inputStream.Flush()

            $record = Read-SpdxRustRecord -Stream $outputStream -Encoding $utf8 -MaximumFieldBytes 4194304
            [void]$records.Add($record)
        }

        $process.StandardInput.Close()
        $trailingByte = $outputStream.ReadByte()
        if ($trailingByte -ne -1) {
            throw "Rust SPDX validator returned unexpected bytes after the final six-field record."
        }

        $process.WaitForExit()
        $standardError = $process.StandardError.ReadToEnd()
        if ($process.ExitCode -ne 0) {
            throw "Rust SPDX validator exited with code $($process.ExitCode). $standardError"
        }

        return $records.ToArray()
    }
    catch {
        $failureMessage = $_.Exception.Message
        $standardError = ""
        try {
            if (-not $process.HasExited) {
                $process.Kill()
                $process.WaitForExit()
            }
        }
        catch {
        }
        try {
            $standardError = $process.StandardError.ReadToEnd()
        }
        catch {
        }

        if ([string]::IsNullOrWhiteSpace($standardError)) {
            throw "Rust SPDX validator failed: $failureMessage"
        }
        throw "Rust SPDX validator failed: $failureMessage Stderr: $standardError"
    }
    finally {
        $process.Dispose()
    }
}

# Full-result golden tests are derived from docs/architecture/SPDX_VALIDATOR_RUST_PORT_SPEC.md.
# Keep the frozen golden assertions here so the Rust parser is checked against every result field.
# The legacy PowerShell parser remains the per-inventory-row parity oracle.
$testCases = @(
    [pscustomobject]@{ Id = "G01"; Expression = ""; ValidationStatus = "NO_LICENSE_DECLARATION"; UsedLicenseIds = ""; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "Cargo metadata does not declare a license expression." },
    [pscustomobject]@{ Id = "G02"; Expression = ("  " + [string][char]9 + " "); ValidationStatus = "NO_LICENSE_DECLARATION"; UsedLicenseIds = ""; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "Cargo metadata does not declare a license expression." },
    [pscustomobject]@{ Id = "G03"; Expression = "MIT OR Apache-2.0"; ValidationStatus = "VALID"; UsedLicenseIds = "MIT AND/OR Apache-2.0"; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "SPDX expression syntax and identifiers match the pinned SPDX License List." },
    [pscustomobject]@{ Id = "G04"; Expression = "(MIT OR Apache-2.0) AND Unicode-3.0"; ValidationStatus = "VALID"; UsedLicenseIds = "MIT AND/OR Apache-2.0 AND/OR Unicode-3.0"; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "SPDX expression syntax and identifiers match the pinned SPDX License List." },
    [pscustomobject]@{ Id = "G05"; Expression = "Apache-2.0 WITH LLVM-exception"; ValidationStatus = "VALID"; UsedLicenseIds = "Apache-2.0"; UsedExceptionIds = "LLVM-exception"; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "SPDX expression syntax and identifiers match the pinned SPDX License List." },
    [pscustomobject]@{ Id = "G06"; Expression = "LicenseRef-Slint-Royalty-free-2.0 OR MIT"; ValidationStatus = "VALID_WITH_CUSTOM_REFERENCE"; UsedLicenseIds = "MIT"; UsedExceptionIds = ""; CustomLicenseRefs = "LicenseRef-Slint-Royalty-free-2.0"; CustomExceptionRefs = ""; Diagnostics = "Custom LicenseRef/AdditionRef identifiers are syntactically permitted but must be matched to the package's actual license text." },
    [pscustomobject]@{ Id = "G07"; Expression = "MIT WITH AdditionRef-third-party"; ValidationStatus = "VALID_WITH_CUSTOM_REFERENCE"; UsedLicenseIds = "MIT"; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = "AdditionRef-third-party"; Diagnostics = "Custom LicenseRef/AdditionRef identifiers are syntactically permitted but must be matched to the package's actual license text." },
    [pscustomobject]@{ Id = "G08"; Expression = "MIT WITH LicenseRef-exception"; ValidationStatus = "VALID_WITH_CUSTOM_REFERENCE"; UsedLicenseIds = "MIT"; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = "LicenseRef-exception"; Diagnostics = "Custom LicenseRef/AdditionRef identifiers are syntactically permitted but must be matched to the package's actual license text." },
    [pscustomobject]@{ Id = "G09"; Expression = "AGPL-1.0"; ValidationStatus = "DEPRECATED_IDENTIFIER"; UsedLicenseIds = "AGPL-1.0"; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "Deprecated SPDX identifiers: AGPL-1.0." },
    [pscustomobject]@{ Id = "G10"; Expression = "Apache-2.0 WITH Nokia-Qt-exception-1.1"; ValidationStatus = "DEPRECATED_IDENTIFIER"; UsedLicenseIds = "Apache-2.0"; UsedExceptionIds = "Nokia-Qt-exception-1.1"; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "Deprecated SPDX identifiers: Nokia-Qt-exception-1.1." },
    [pscustomobject]@{ Id = "G11"; Expression = "Not-A-Real-SPDX-License"; ValidationStatus = "UNKNOWN_IDENTIFIER"; UsedLicenseIds = ""; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "Unknown SPDX identifiers: Not-A-Real-SPDX-License." },
    [pscustomobject]@{ Id = "G12"; Expression = "mit"; ValidationStatus = "UNKNOWN_IDENTIFIER"; UsedLicenseIds = ""; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "Unknown SPDX identifiers: mit." },
    [pscustomobject]@{ Id = "G13"; Expression = "Apache-2.0 AND"; ValidationStatus = "INVALID_SYNTAX"; UsedLicenseIds = "Apache-2.0"; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "Expected a license identifier or opening parenthesis." },
    [pscustomobject]@{ Id = "G14"; Expression = "(MIT OR Apache-2.0) WITH LLVM-exception"; ValidationStatus = "INVALID_SYNTAX"; UsedLicenseIds = "MIT AND/OR Apache-2.0"; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "WITH may only follow a single license identifier, not a parenthesized expression." },
    [pscustomobject]@{ Id = "G15"; Expression = "MIT/Apache-2.0"; ValidationStatus = "NON_STANDARD_SEPARATOR"; UsedLicenseIds = ""; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "The expression contains '/'. Cargo package metadata commonly uses this legacy separator, but it is not SPDX AND/OR syntax and requires source-text review." },
    [pscustomobject]@{ Id = "G16"; Expression = "MIT OR MIT"; ValidationStatus = "VALID"; UsedLicenseIds = "MIT"; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "SPDX expression syntax and identifiers match the pinned SPDX License List." },
    [pscustomobject]@{ Id = "G17"; Expression = "MIT:Apache-2.0"; ValidationStatus = "INVALID_SYNTAX"; UsedLicenseIds = ""; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "Unexpected character sequence ':'." },
    [pscustomobject]@{ Id = "G18"; Expression = "MIT OR OR Apache-2.0"; ValidationStatus = "INVALID_SYNTAX"; UsedLicenseIds = "MIT"; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "Expected a license identifier but found 'OR'." },
    [pscustomobject]@{ Id = "G19"; Expression = "AdditionRef-third-party"; ValidationStatus = "UNKNOWN_IDENTIFIER"; UsedLicenseIds = ""; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "Unknown SPDX identifiers: AdditionRef-third-party." },
    [pscustomobject]@{ Id = "G20"; Expression = "AGPL-1.0 OR Not-A-Real-SPDX-License"; ValidationStatus = "UNKNOWN_IDENTIFIER"; UsedLicenseIds = "AGPL-1.0"; UsedExceptionIds = ""; CustomLicenseRefs = ""; CustomExceptionRefs = ""; Diagnostics = "Unknown SPDX identifiers: Not-A-Real-SPDX-License. Deprecated SPDX identifiers: AGPL-1.0." }
)

$expectedFields = @(
    "ValidationStatus",
    "UsedLicenseIds",
    "UsedExceptionIds",
    "CustomLicenseRefs",
    "CustomExceptionRefs",
    "Diagnostics"
)
foreach ($testCase in $testCases) {
    $testResult = Invoke-SpdxExpressionValidation -Expression $testCase.Expression
    foreach ($field in $expectedFields) {
        $actual = [string]$testResult.$field
        $expected = [string]$testCase.$field
        if ($actual -cne $expected) {
            throw "SPDX parser golden $($testCase.Id) failed for '$($testCase.Expression)' field '$field': expected '$expected', got '$actual'."
        }
    }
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
$rustResults = @(Invoke-SpdxRustValidationBatch -Expressions $rustExpressions.ToArray() -ExecutablePath $rustValidatorPath)
$expectedResultCount = $testCases.Count + $packageRows.Count
if ($rustResults.Count -ne $expectedResultCount) {
    throw "Rust SPDX validator returned $($rustResults.Count) records; expected $expectedResultCount."
}

foreach ($testCaseIndex in 0..($testCases.Count - 1)) {
    $testCase = $testCases[$testCaseIndex]
    $rustResult = $rustResults[$testCaseIndex]
    foreach ($field in $expectedFields) {
        $actual = [string]$rustResult.$field
        $expected = [string]$testCase.$field
        if ($actual -cne $expected) {
            throw "Rust SPDX parser golden $($testCase.Id) failed for '$($testCase.Expression)' field '$field': expected '$expected', got '$actual'."
        }
    }
}
Write-Host "[PASS] Rust SPDX parser matched all $($testCases.Count) full-result golden cases (six fields each)."

$validationRows = New-Object System.Collections.Generic.List[object]
for ($packageIndex = 0; $packageIndex -lt $packageRows.Count; $packageIndex++) {
    $package = $packageRows[$packageIndex]
    $result = $rustResults[$testCases.Count + $packageIndex]
    $referenceResult = Invoke-SpdxExpressionValidation -Expression ([string]$package.LicenseExpression)

    foreach ($field in $expectedFields) {
        $rustValue = [string]$result.$field
        $referenceValue = [string]$referenceResult.$field
        if ($rustValue -cne $referenceValue) {
            throw "Rust/PowerShell SPDX parser parity failed for package '$($package.PackageId)' field '$field': PowerShell='$referenceValue', Rust='$rustValue'."
        }
    }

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
        throw "SPDX validation CSV column contract mismatch at index $columnIndex: expected '$($expectedCsvColumns[$columnIndex])', found '$($actualCsvColumns[$columnIndex])'."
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
