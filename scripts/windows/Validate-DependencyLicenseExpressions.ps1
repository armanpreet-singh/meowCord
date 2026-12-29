[CmdletBinding()]
param(
    [string]$InventoryCsvPath,

    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Import-Module (Join-Path $PSScriptRoot "SpdxValidatorOrchestration.psm1") -Force

Invoke-SpdxDependencyLicenseValidation -InventoryCsvPath $InventoryCsvPath -OutputDirectory $OutputDirectory
