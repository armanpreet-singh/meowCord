Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-SpdxValidationStatusGroups {
    [CmdletBinding()]
    param([Parameter(Mandatory=$true)][AllowEmptyCollection()][object[]]$ValidationRows)

    foreach ($row in $ValidationRows) {
        if ($null -eq $row -or $null -eq $row.PSObject.Properties["ValidationStatus"]) {
            throw "SPDX validation row is missing required property 'ValidationStatus'."
        }
    }
    return @($ValidationRows | Group-Object -Property ValidationStatus | Sort-Object -Property Name)
}

function New-SpdxValidationMarkdownReportLines {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)][AllowEmptyCollection()][object[]]$ValidationRows,
        [Parameter(Mandatory=$true)][psobject]$SpdxData
    )

    foreach ($propertyName in @("licenseListVersion","licenses","exceptions","sourceRepository","sourceTag","sourceCommit")) {
        if ($null -eq $SpdxData.PSObject.Properties[$propertyName]) {
            throw "SPDX catalogue metadata is missing required property '$propertyName'."
        }
    }

    $groups = @(Get-SpdxValidationStatusGroups -ValidationRows $ValidationRows)
    $lines = [System.Collections.Generic.List[string]]::new()
    [void]$lines.Add("# SPDX license-expression validation")
    [void]$lines.Add("")
    [void]$lines.Add("- Packages examined: $($ValidationRows.Count)")
    [void]$lines.Add("- SPDX License List version: $($SpdxData.licenseListVersion)")
    [void]$lines.Add("- License identifiers: $($SpdxData.licenses.Count)")
    [void]$lines.Add("- Exception identifiers: $($SpdxData.exceptions.Count)")
    [void]$lines.Add("- Source: $($SpdxData.sourceRepository), tag $($SpdxData.sourceTag), commit $($SpdxData.sourceCommit)")
    [void]$lines.Add("- Results CSV: spdx-license-expression-validation.csv")
    [void]$lines.Add("")
    [void]$lines.Add("## Results by status")
    [void]$lines.Add("")
    foreach ($group in $groups) { [void]$lines.Add("- $($group.Name): $($group.Count)") }
    [void]$lines.Add("")
    [void]$lines.Add("## Interpretation")
    [void]$lines.Add("")
    [void]$lines.Add("- VALID: expression grammar and standard identifiers match the pinned SPDX data.")
    [void]$lines.Add("- VALID_WITH_CUSTOM_REFERENCE: grammar is valid, but LicenseRef/AdditionRef text must be manually matched to package evidence.")
    [void]$lines.Add("- DEPRECATED_IDENTIFIER: a listed SPDX identifier or exception is deprecated and requires review.")
    [void]$lines.Add("- UNKNOWN_IDENTIFIER: an identifier is not in the pinned SPDX License List and is not a permitted custom reference.")
    [void]$lines.Add("- INVALID_SYNTAX: the expression does not conform to the supported SPDX expression grammar.")
    [void]$lines.Add("- NON_STANDARD_SEPARATOR: slash-separated Cargo metadata is preserved for manual review; it is not silently rewritten as SPDX.")
    [void]$lines.Add("- NO_LICENSE_DECLARATION: Cargo metadata has no license expression.")
    [void]$lines.Add("")
    [void]$lines.Add("This check validates expression syntax and identifier spelling only. It does not establish which license text applies, that a custom LicenseRef has been resolved, that candidate source files are complete, or that licenses are compatible with one another or with a project distribution model. It is not legal approval.")
    return $lines.ToArray()
}

function Get-SpdxStrictFailureRows {
    [CmdletBinding()]
    param([Parameter(Mandatory=$true)][AllowEmptyCollection()][object[]]$ValidationRows)

    foreach ($row in $ValidationRows) {
        if ($null -eq $row -or $null -eq $row.PSObject.Properties["ValidationStatus"]) {
            throw "SPDX validation row is missing required property 'ValidationStatus'."
        }
    }
    return @($ValidationRows | Where-Object {
        $_.ValidationStatus -eq "INVALID_SYNTAX" -or $_.ValidationStatus -eq "UNKNOWN_IDENTIFIER"
    })
}

function Format-SpdxStrictFailureExamples {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)][AllowEmptyCollection()][object[]]$StrictFailures,
        [ValidateRange(1,1000)][int]$MaximumExamples = 10
    )

    foreach ($row in $StrictFailures) {
        foreach ($propertyName in @("Project","Name","LicenseExpression","ValidationStatus")) {
            if ($null -eq $row -or $null -eq $row.PSObject.Properties[$propertyName]) {
                throw "SPDX strict-failure row is missing required property '$propertyName'."
            }
        }
    }
    $examples = @($StrictFailures | Select-Object -First $MaximumExamples | ForEach-Object {
        "$($_.Project):$($_.Name) $($_.LicenseExpression) [$($_.ValidationStatus)]"
    })
    return [string[]]$examples
}

Export-ModuleMember -Function Get-SpdxValidationStatusGroups, New-SpdxValidationMarkdownReportLines, Get-SpdxStrictFailureRows, Format-SpdxStrictFailureExamples
