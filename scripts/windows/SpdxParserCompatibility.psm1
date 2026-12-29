Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$script:SpdxParserResultFields = @(
    "ValidationStatus",
    "UsedLicenseIds",
    "UsedExceptionIds",
    "CustomLicenseRefs",
    "CustomExceptionRefs",
    "Diagnostics"
)

function Get-SpdxParserResultFields {
    [CmdletBinding()]
    param()

    return [string[]]$script:SpdxParserResultFields.Clone()
}

function Get-SpdxParserGoldenCases {
    [CmdletBinding()]
    param()

    $cases = @(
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

    return $cases
}

function Assert-SpdxParserResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$Actual,

        [Parameter(Mandatory = $true)]
        [psobject]$Expected,

        [Parameter(Mandatory = $true)]
        [ValidateSet("PowerShellGolden", "RustGolden", "InventoryParity")]
        [string]$Context,

        [psobject]$GoldenCase,

        [string]$PackageId
    )

    if ($Context -in @("PowerShellGolden", "RustGolden") -and $null -eq $GoldenCase) {
        throw "Golden-case context '$Context' requires a golden case."
    }
    if ($Context -eq "InventoryParity" -and [string]::IsNullOrWhiteSpace($PackageId)) {
        throw "Inventory parity context requires a package ID."
    }

    foreach ($field in $script:SpdxParserResultFields) {
        $actualValue = [string]$Actual.$field
        $expectedValue = [string]$Expected.$field
        if ($actualValue -cne $expectedValue) {
            switch ($Context) {
                "PowerShellGolden" {
                    throw "SPDX parser golden $($GoldenCase.Id) failed for '$($GoldenCase.Expression)' field '$field': expected '$expectedValue', got '$actualValue'."
                }
                "RustGolden" {
                    throw "Rust SPDX parser golden $($GoldenCase.Id) failed for '$($GoldenCase.Expression)' field '$field': expected '$expectedValue', got '$actualValue'."
                }
                "InventoryParity" {
                    throw "Rust/PowerShell SPDX parser parity failed for package '$PackageId' field '$field': PowerShell='$expectedValue', Rust='$actualValue'."
                }
            }
        }
    }
}

Export-ModuleMember -Function Get-SpdxParserGoldenCases, Get-SpdxParserResultFields, Assert-SpdxParserResult
