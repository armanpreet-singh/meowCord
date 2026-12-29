Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$script:SpdxInventoryCsvColumns = @(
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

$script:SpdxPackageIdentityColumns = @(
    "Project",
    "Kind",
    "Name",
    "Version",
    "PackageId",
    "LicenseExpression"
)

$script:SpdxParserResultColumns = @(
    "ValidationStatus",
    "UsedLicenseIds",
    "UsedExceptionIds",
    "CustomLicenseRefs",
    "CustomExceptionRefs",
    "Diagnostics"
)

function Get-SpdxInventoryCsvColumns {
    [CmdletBinding()]
    param()

    return [string[]]$script:SpdxInventoryCsvColumns.Clone()
}

function New-SpdxInventoryValidationRow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$PackageRow,

        [Parameter(Mandatory = $true)]
        [psobject]$ParserResult
    )

    foreach ($column in $script:SpdxPackageIdentityColumns) {
        if ($null -eq $PackageRow.PSObject.Properties[$column]) {
            throw "SPDX inventory package row is missing required column '$column'."
        }
    }

    foreach ($column in $script:SpdxParserResultColumns) {
        if ($null -eq $ParserResult.PSObject.Properties[$column]) {
            throw "SPDX parser result is missing required field '$column'."
        }
    }

    # Ordered properties preserve the established twelve-column CSV contract.
    $values = [ordered]@{}
    foreach ($column in $script:SpdxPackageIdentityColumns) {
        $values[$column] = $PackageRow.PSObject.Properties[$column].Value
    }
    foreach ($column in $script:SpdxParserResultColumns) {
        $values[$column] = $ParserResult.PSObject.Properties[$column].Value
    }

    return [pscustomobject]$values
}

Export-ModuleMember -Function Get-SpdxInventoryCsvColumns, New-SpdxInventoryValidationRow
