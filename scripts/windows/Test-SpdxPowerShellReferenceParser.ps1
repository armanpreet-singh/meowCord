[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Import-Module (Join-Path $PSScriptRoot "SpdxPowerShellReferenceParser.psm1") -Force

$dataPath = Join-Path $PSScriptRoot "data\spdx-license-list-3.29.0.json"
if (-not (Test-Path -LiteralPath $dataPath -PathType Leaf)) {
    throw "Pinned SPDX identifier data not found: $dataPath"
}
$spdxData = Get-Content -LiteralPath $dataPath -Raw | ConvertFrom-Json
Initialize-SpdxPowerShellReferenceParser -SpdxData $spdxData

$script:Assertions = 0
function Assert-Equal {
    param([string]$Name,[AllowNull()][object]$Expected,[AllowNull()][object]$Actual)
    if ([string]$Expected -cne [string]$Actual) {
        throw "$Name failed: expected '$Expected', got '$Actual'."
    }
    $script:Assertions++
}
function Assert-Result {
    param([string]$Name,[string]$Expression,[psobject]$Expected)
    $actual = Invoke-SpdxExpressionValidation -Expression $Expression
    foreach ($field in @(
        "ValidationStatus",
        "UsedLicenseIds",
        "UsedExceptionIds",
        "CustomLicenseRefs",
        "CustomExceptionRefs",
        "Diagnostics"
    )) {
        Assert-Equal -Name "$Name field $field" -Expected $Expected.$field -Actual $actual.$field
    }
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

Assert-Result -Name "empty expression" -Expression "" -Expected ([pscustomobject]@{
    ValidationStatus="NO_LICENSE_DECLARATION"; UsedLicenseIds=""; UsedExceptionIds=""
    CustomLicenseRefs=""; CustomExceptionRefs=""
    Diagnostics="Cargo metadata does not declare a license expression."
})
Assert-Result -Name "standard OR expression" -Expression "MIT OR Apache-2.0" -Expected ([pscustomobject]@{
    ValidationStatus="VALID"; UsedLicenseIds="MIT AND/OR Apache-2.0"; UsedExceptionIds=""
    CustomLicenseRefs=""; CustomExceptionRefs=""
    Diagnostics="SPDX expression syntax and identifiers match the pinned SPDX License List."
})
Assert-Result -Name "standard WITH exception" -Expression "Apache-2.0 WITH LLVM-exception" -Expected ([pscustomobject]@{
    ValidationStatus="VALID"; UsedLicenseIds="Apache-2.0"; UsedExceptionIds="LLVM-exception"
    CustomLicenseRefs=""; CustomExceptionRefs=""
    Diagnostics="SPDX expression syntax and identifiers match the pinned SPDX License List."
})
Assert-Result -Name "custom license reference" -Expression "LicenseRef-vendor OR MIT" -Expected ([pscustomobject]@{
    ValidationStatus="VALID_WITH_CUSTOM_REFERENCE"; UsedLicenseIds="MIT"; UsedExceptionIds=""
    CustomLicenseRefs="LicenseRef-vendor"; CustomExceptionRefs=""
    Diagnostics="Custom LicenseRef/AdditionRef identifiers are syntactically permitted but must be matched to the package's actual license text."
})
Assert-Result -Name "custom exception reference" -Expression "MIT WITH AdditionRef-third-party" -Expected ([pscustomobject]@{
    ValidationStatus="VALID_WITH_CUSTOM_REFERENCE"; UsedLicenseIds="MIT"; UsedExceptionIds=""
    CustomLicenseRefs=""; CustomExceptionRefs="AdditionRef-third-party"
    Diagnostics="Custom LicenseRef/AdditionRef identifiers are syntactically permitted but must be matched to the package's actual license text."
})
Assert-Result -Name "deprecated identifier" -Expression "AGPL-1.0" -Expected ([pscustomobject]@{
    ValidationStatus="DEPRECATED_IDENTIFIER"; UsedLicenseIds="AGPL-1.0"; UsedExceptionIds=""
    CustomLicenseRefs=""; CustomExceptionRefs=""
    Diagnostics="Deprecated SPDX identifiers: AGPL-1.0."
})
Assert-Result -Name "exact-case unknown identifier" -Expression "mit" -Expected ([pscustomobject]@{
    ValidationStatus="UNKNOWN_IDENTIFIER"; UsedLicenseIds=""; UsedExceptionIds=""
    CustomLicenseRefs=""; CustomExceptionRefs=""
    Diagnostics="Unknown SPDX identifiers: mit."
})
Assert-Result -Name "syntax error partial result" -Expression "Apache-2.0 AND" -Expected ([pscustomobject]@{
    ValidationStatus="INVALID_SYNTAX"; UsedLicenseIds="Apache-2.0"; UsedExceptionIds=""
    CustomLicenseRefs=""; CustomExceptionRefs=""
    Diagnostics="Expected a license identifier or opening parenthesis."
})
Assert-Result -Name "slash precedence" -Expression "MIT/Apache-2.0" -Expected ([pscustomobject]@{
    ValidationStatus="NON_STANDARD_SEPARATOR"; UsedLicenseIds=""; UsedExceptionIds=""
    CustomLicenseRefs=""; CustomExceptionRefs=""
    Diagnostics="The expression contains '/'. Cargo package metadata commonly uses this legacy separator, but it is not SPDX AND/OR syntax and requires source-text review."
})
Assert-Result -Name "identifier de-duplication" -Expression "MIT OR MIT" -Expected ([pscustomobject]@{
    ValidationStatus="VALID"; UsedLicenseIds="MIT"; UsedExceptionIds=""
    CustomLicenseRefs=""; CustomExceptionRefs=""
    Diagnostics="SPDX expression syntax and identifiers match the pinned SPDX License List."
})
Assert-Result -Name "unknown status precedence retains deprecated diagnostic" -Expression "AGPL-1.0 OR Not-A-Real-SPDX-License" -Expected ([pscustomobject]@{
    ValidationStatus="UNKNOWN_IDENTIFIER"; UsedLicenseIds="AGPL-1.0"; UsedExceptionIds=""
    CustomLicenseRefs=""; CustomExceptionRefs=""
    Diagnostics="Unknown SPDX identifiers: Not-A-Real-SPDX-License. Deprecated SPDX identifiers: AGPL-1.0."
})

# A failed parse must not leak token/identifier state into the next invocation.
[void](Invoke-SpdxExpressionValidation -Expression "MIT AND")
Assert-Result -Name "parser state resets between calls" -Expression "MIT" -Expected ([pscustomobject]@{
    ValidationStatus="VALID"; UsedLicenseIds="MIT"; UsedExceptionIds=""
    CustomLicenseRefs=""; CustomExceptionRefs=""
    Diagnostics="SPDX expression syntax and identifiers match the pinned SPDX License List."
})

$wrongVersion = [pscustomobject]@{
    licenseListVersion="3.28.0"
    licenses=@()
    exceptions=@()
}
Assert-Throws -Name "catalogue version guard" -ExpectedMessage "Expected 3.29.0" -Action {
    Initialize-SpdxPowerShellReferenceParser -SpdxData $wrongVersion
}

Write-Host "[PASS] SPDX PowerShell reference parser tests passed ($script:Assertions assertions; no Rust executable required)."
