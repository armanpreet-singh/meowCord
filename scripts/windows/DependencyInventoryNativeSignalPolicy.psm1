Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Assert-DependencyInventoryNativeSignalPolicy {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ProjectName,

        [Parameter(Mandatory = $true)]
        [ValidateSet("Required", "NotRequired")]
        [string]$Requirement,

        [Parameter(Mandatory = $true)]
        [ValidateRange(0, [int]::MaxValue)]
        [int]$ResolvedPackageCount,

        [Parameter(Mandatory = $true)]
        [ValidateRange(0, [int]::MaxValue)]
        [int]$NativeRecordCount
    )

    if ($Requirement -eq "Required" -and $NativeRecordCount -eq 0) {
        throw "No native build/link metadata signals were found in the Windows target-filtered graph for '$ProjectName'."
    }

    if ($Requirement -eq "NotRequired") {
        Write-Host "[INFO] Native build/link signals are not required for tooling target '$ProjectName': $ResolvedPackageCount resolved packages; $NativeRecordCount signal rows observed."
        return
    }

    Write-Host "[PASS] Target-filtered native inventory for $($ProjectName): $ResolvedPackageCount resolved packages; $NativeRecordCount native build/link signal rows."
}

Export-ModuleMember -Function Assert-DependencyInventoryNativeSignalPolicy
