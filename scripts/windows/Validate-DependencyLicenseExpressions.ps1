[CmdletBinding()]
param(
    [string]$InventoryCsvPath,

    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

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
if ($spdxData.licenseListVersion -ne "3.29.0") {
    throw "Unexpected SPDX license list version '$($spdxData.licenseListVersion)'. Expected 3.29.0."
}

$script:LicenseMap = @{}
foreach ($entry in $spdxData.licenses) {
    $script:LicenseMap[[string]$entry.id] = [pscustomobject]@{
        Id = [string]$entry.id
        Deprecated = [bool]$entry.deprecated
    }
}

$script:ExceptionMap = @{}
foreach ($entry in $spdxData.exceptions) {
    $script:ExceptionMap[[string]$entry.id] = [pscustomobject]@{
        Id = [string]$entry.id
        Deprecated = [bool]$entry.deprecated
    }
}

$script:Tokens = @()
$script:TokenIndex = 0
$script:UsedLicenseIds = @()
$script:UsedExceptionIds = @()
$script:CustomLicenseRefs = @()
$script:CustomExceptionRefs = @()
$script:UnknownIdentifiers = @()
$script:DeprecatedIdentifiers = @()

function Get-CurrentToken {
    if ($script:TokenIndex -ge $script:Tokens.Count) {
        return $null
    }
    return [string]$script:Tokens[$script:TokenIndex]
}

function Consume-Token {
    $token = Get-CurrentToken
    if ($null -eq $token) {
        throw "Unexpected end of expression."
    }
    $script:TokenIndex++
    return $token
}

function Read-SpdxPrimary {
    $token = Get-CurrentToken
    if ($null -eq $token) {
        throw "Expected a license identifier or opening parenthesis."
    }

    if ($token -ceq "(") {
        [void](Consume-Token)
        Read-SpdxOrExpression
        $closing = Consume-Token
        if ($closing -cne ")") {
            throw "Expected ')' but found '$closing'."
        }
        return "group"
    }

    $identifier = Consume-Token
    if ($identifier -ceq "AND" -or $identifier -ceq "OR" -or $identifier -ceq "WITH" -or $identifier -ceq ")") {
        throw "Expected a license identifier but found '$identifier'."
    }

    if ($identifier -cmatch "^LicenseRef-[A-Za-z0-9.-]+$") {
        $script:CustomLicenseRefs += $identifier
        return "license"
    }

    $known = $script:LicenseMap[$identifier]
    if ($null -eq $known -or $known.Id -cne $identifier) {
        $script:UnknownIdentifiers += $identifier
    }
    else {
        $script:UsedLicenseIds += $identifier
        if ($known.Deprecated) {
            $script:DeprecatedIdentifiers += $identifier
        }
    }

    return "license"
}

function Read-SpdxWithExpression {
    $primaryKind = Read-SpdxPrimary
    if ((Get-CurrentToken) -ceq "WITH") {
        if ($primaryKind -cne "license") {
            throw "WITH may only follow a single license identifier, not a parenthesized expression."
        }

        [void](Consume-Token)
        $exceptionId = Consume-Token
        if ($exceptionId -ceq "AND" -or $exceptionId -ceq "OR" -or $exceptionId -ceq "WITH" -or $exceptionId -ceq "(" -or $exceptionId -ceq ")") {
            throw "Expected a license exception identifier after WITH."
        }

        if ($exceptionId -cmatch "^LicenseRef-[A-Za-z0-9.-]+$" -or $exceptionId -cmatch "^AdditionRef-[A-Za-z0-9.-]+$") {
            $script:CustomExceptionRefs += $exceptionId
        }
        else {
            $known = $script:ExceptionMap[$exceptionId]
            if ($null -eq $known -or $known.Id -cne $exceptionId) {
                $script:UnknownIdentifiers += $exceptionId
            }
            else {
                $script:UsedExceptionIds += $exceptionId
                if ($known.Deprecated) {
                    $script:DeprecatedIdentifiers += $exceptionId
                }
            }
        }
        return "license-with"
    }

    return $primaryKind
}

function Read-SpdxAndExpression {
    [void](Read-SpdxWithExpression)
    while ((Get-CurrentToken) -ceq "AND") {
        [void](Consume-Token)
        [void](Read-SpdxWithExpression)
    }
}

function Read-SpdxOrExpression {
    Read-SpdxAndExpression
    while ((Get-CurrentToken) -ceq "OR") {
        [void](Consume-Token)
        Read-SpdxAndExpression
    }
}

function Invoke-SpdxExpressionValidation {
    param(
        [string]$Expression
    )

    $script:Tokens = @()
    $script:TokenIndex = 0
    $script:UsedLicenseIds = @()
    $script:UsedExceptionIds = @()
    $script:CustomLicenseRefs = @()
    $script:CustomExceptionRefs = @()
    $script:UnknownIdentifiers = @()
    $script:DeprecatedIdentifiers = @()

    if ([string]::IsNullOrWhiteSpace($Expression)) {
        return [pscustomobject]@{
            ValidationStatus = "NO_LICENSE_DECLARATION"
            UsedLicenseIds = ""
            UsedExceptionIds = ""
            CustomLicenseRefs = ""
            CustomExceptionRefs = ""
            Diagnostics = "Cargo metadata does not declare a license expression."
        }
    }

    if ($Expression.Contains("/")) {
        return [pscustomobject]@{
            ValidationStatus = "NON_STANDARD_SEPARATOR"
            UsedLicenseIds = ""
            UsedExceptionIds = ""
            CustomLicenseRefs = ""
            CustomExceptionRefs = ""
            Diagnostics = "The expression contains '/'. Cargo package metadata commonly uses this legacy separator, but it is not SPDX AND/OR syntax and requires source-text review."
        }
    }

    try {
        $matches = [regex]::Matches($Expression, "\(|\)|[A-Za-z0-9][A-Za-z0-9.+-]*")
        if ($matches.Count -eq 0) {
            throw "No SPDX tokens were found."
        }

        $cursor = 0
        foreach ($match in $matches) {
            $gapLength = $match.Index - $cursor
            if ($gapLength -gt 0) {
                $gap = $Expression.Substring($cursor, $gapLength)
                if ($gap -notmatch "^\s+$") {
                    throw "Unexpected character sequence '$gap'."
                }
            }
            $script:Tokens += $match.Value
            $cursor = $match.Index + $match.Length
        }

        if ($cursor -lt $Expression.Length) {
            $tail = $Expression.Substring($cursor)
            if ($tail -notmatch "^\s+$") {
                throw "Unexpected trailing character sequence '$tail'."
            }
        }

        Read-SpdxOrExpression
        if ($script:TokenIndex -ne $script:Tokens.Count) {
            throw "Unexpected token '$((Get-CurrentToken))' after a complete SPDX expression."
        }

        if ($script:UnknownIdentifiers.Count -gt 0) {
            $status = "UNKNOWN_IDENTIFIER"
        }
        elseif ($script:DeprecatedIdentifiers.Count -gt 0) {
            $status = "DEPRECATED_IDENTIFIER"
        }
        elseif ($script:CustomLicenseRefs.Count -gt 0 -or $script:CustomExceptionRefs.Count -gt 0) {
            $status = "VALID_WITH_CUSTOM_REFERENCE"
        }
        else {
            $status = "VALID"
        }

        $diagnostics = @()
        if ($script:UnknownIdentifiers.Count -gt 0) {
            $diagnostics += "Unknown SPDX identifiers: $(@($script:UnknownIdentifiers | Select-Object -Unique) -join ', ')."
        }
        if ($script:DeprecatedIdentifiers.Count -gt 0) {
            $diagnostics += "Deprecated SPDX identifiers: $(@($script:DeprecatedIdentifiers | Select-Object -Unique) -join ', ')."
        }
        if ($script:CustomLicenseRefs.Count -gt 0 -or $script:CustomExceptionRefs.Count -gt 0) {
            $diagnostics += "Custom LicenseRef/AdditionRef identifiers are syntactically permitted but must be matched to the package's actual license text."
        }
        if ($diagnostics.Count -eq 0) {
            $diagnostics = @("SPDX expression syntax and identifiers match the pinned SPDX License List.")
        }

        return [pscustomobject]@{
            ValidationStatus = $status
            UsedLicenseIds = @($script:UsedLicenseIds | Select-Object -Unique) -join " AND/OR "
            UsedExceptionIds = @($script:UsedExceptionIds | Select-Object -Unique) -join ";"
            CustomLicenseRefs = @($script:CustomLicenseRefs | Select-Object -Unique) -join ";"
            CustomExceptionRefs = @($script:CustomExceptionRefs | Select-Object -Unique) -join ";"
            Diagnostics = $diagnostics -join " "
        }
    }
    catch {
        return [pscustomobject]@{
            ValidationStatus = "INVALID_SYNTAX"
            UsedLicenseIds = @($script:UsedLicenseIds | Select-Object -Unique) -join " AND/OR "
            UsedExceptionIds = @($script:UsedExceptionIds | Select-Object -Unique) -join ";"
            CustomLicenseRefs = @($script:CustomLicenseRefs | Select-Object -Unique) -join ";"
            CustomExceptionRefs = @($script:CustomExceptionRefs | Select-Object -Unique) -join ";"
            Diagnostics = $_.Exception.Message
        }
    }
}

# Parser smoke tests cover precedence, grouping, WITH exceptions, custom references,
# unknown identifiers, malformed expressions and legacy slash-separated values.
$testCases = @(
    [pscustomobject]@{ Expression = "MIT OR Apache-2.0"; Expected = "VALID" },
    [pscustomobject]@{ Expression = "(MIT OR Apache-2.0) AND Unicode-3.0"; Expected = "VALID" },
    [pscustomobject]@{ Expression = "Apache-2.0 WITH LLVM-exception"; Expected = "VALID" },
    [pscustomobject]@{ Expression = "LicenseRef-Slint-Royalty-free-2.0 OR MIT"; Expected = "VALID_WITH_CUSTOM_REFERENCE" },
    [pscustomobject]@{ Expression = "Apache-2.0 AND"; Expected = "INVALID_SYNTAX" },
    [pscustomobject]@{ Expression = "Not-A-Real-SPDX-License"; Expected = "UNKNOWN_IDENTIFIER" },
    [pscustomobject]@{ Expression = "MIT/Apache-2.0"; Expected = "NON_STANDARD_SEPARATOR" }
)
foreach ($testCase in $testCases) {
    $testResult = Invoke-SpdxExpressionValidation -Expression $testCase.Expression
    if ($testResult.ValidationStatus -ne $testCase.Expected) {
        throw "SPDX parser smoke test failed for '$($testCase.Expression)': expected '$($testCase.Expected)', got '$($testResult.ValidationStatus)'."
    }
}
Write-Host "[PASS] SPDX expression parser smoke tests passed."

$packageRows = @(Import-Csv -LiteralPath $InventoryCsvPath)
if ($packageRows.Count -eq 0) {
    throw "Dependency inventory CSV is empty: $InventoryCsvPath"
}

$validationRows = New-Object System.Collections.Generic.List[object]
foreach ($package in $packageRows) {
    $result = Invoke-SpdxExpressionValidation -Expression ([string]$package.LicenseExpression)
    [void]$validationRows.Add([pscustomobject]@{
        Project = $package.Project
        Kind = $package.Kind
        Name = $package.Name
        Version = $package.Version
        PackageId = $package.PackageId
        LicenseExpression = $package.LicenseExpression
        ValidationStatus = $result.ValidationStatus
        UsedLicenseIds = $result.UsedLicenseIds
        UsedExceptionIds = $result.UsedExceptionIds
        CustomLicenseRefs = $result.CustomLicenseRefs
        CustomExceptionRefs = $result.CustomExceptionRefs
        Diagnostics = $result.Diagnostics
    })
}

$csvPath = Join-Path $OutputDirectory "spdx-license-expression-validation.csv"
$validationRows.ToArray() | Export-Csv -LiteralPath $csvPath -NoTypeInformation -Encoding UTF8

$groups = @($validationRows.ToArray() | Group-Object ValidationStatus | Sort-Object Name)
$reportLines = @(
    "# SPDX license-expression validation",
    "",
    "- Packages examined: $($validationRows.Count)",
    "- SPDX License List version: $($spdxData.licenseListVersion)",
    "- License identifiers: $($spdxData.licenses.Count)",
    "- Exception identifiers: $($spdxData.exceptions.Count)",
    "- Source: $($spdxData.sourceRepository), tag $($spdxData.sourceTag), commit $($spdxData.sourceCommit)",
    "- Results CSV: spdx-license-expression-validation.csv",
    "",
    "## Results by status",
    ""
)
foreach ($group in $groups) {
    $reportLines += "- $($group.Name): $($group.Count)"
}
$reportLines += @(
    "",
    "## Interpretation",
    "",
    "- VALID: expression grammar and standard identifiers match the pinned SPDX data.",
    "- VALID_WITH_CUSTOM_REFERENCE: grammar is valid, but LicenseRef/AdditionRef text must be manually matched to package evidence.",
    "- DEPRECATED_IDENTIFIER: a listed SPDX identifier or exception is deprecated and requires review.",
    "- UNKNOWN_IDENTIFIER: an identifier is not in the pinned SPDX License List and is not a permitted custom reference.",
    "- INVALID_SYNTAX: the expression does not conform to the supported SPDX expression grammar.",
    "- NON_STANDARD_SEPARATOR: slash-separated Cargo metadata is preserved for manual review; it is not silently rewritten as SPDX.",
    "- NO_LICENSE_DECLARATION: Cargo metadata has no license expression.",
    "",
    "This check validates expression syntax and identifier spelling only. It does not establish which license text applies, that a custom LicenseRef has been resolved, that candidate source files are complete, or that licenses are compatible with one another or with a project distribution model. It is not legal approval."
)
Set-Content -LiteralPath (Join-Path $OutputDirectory "spdx-license-expression-validation.md") -Value $reportLines -Encoding UTF8

$strictFailures = @($validationRows.ToArray() | Where-Object {
    $_.ValidationStatus -eq "INVALID_SYNTAX" -or $_.ValidationStatus -eq "UNKNOWN_IDENTIFIER"
})
Write-Host "[PASS] Exported SPDX validation results for $($validationRows.Count) package rows."
foreach ($group in $groups) {
    Write-Host "[INFO] $($group.Name): $($group.Count)"
}

if ($strictFailures.Count -gt 0) {
    $examples = @($strictFailures | Select-Object -First 10 | ForEach-Object {
        "$($_.Project):$($_.Name) $($_.LicenseExpression) [$($_.ValidationStatus)]"
    }) -join "; "
    throw "SPDX license-expression validation found $($strictFailures.Count) strict failure(s): $examples. Inspect '$csvPath'."
}
