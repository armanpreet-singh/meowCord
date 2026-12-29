Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# Parser state is module-scoped so the retained reference implementation does
# not mutate the caller's script scope or collide with adapter variables.
$script:LicenseMap = @{}
$script:ExceptionMap = @{}
$script:Tokens = @()
$script:TokenIndex = 0
$script:UsedLicenseIds = @()
$script:UsedExceptionIds = @()
$script:CustomLicenseRefs = @()
$script:CustomExceptionRefs = @()
$script:UnknownIdentifiers = @()
$script:DeprecatedIdentifiers = @()

function Initialize-SpdxPowerShellReferenceParser {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$SpdxData
    )

    $requiredProperties = @("licenseListVersion", "licenses", "exceptions")
    foreach ($propertyName in $requiredProperties) {
        if ($null -eq $SpdxData.PSObject.Properties[$propertyName]) {
            throw "Pinned SPDX identifier data is missing required property '$propertyName'."
        }
    }

    if ($SpdxData.licenseListVersion -ne "3.29.0") {
        throw "Unexpected SPDX license list version '$($SpdxData.licenseListVersion)'. Expected 3.29.0."
    }

    $script:LicenseMap = @{}
    foreach ($entry in $SpdxData.licenses) {
        $script:LicenseMap[[string]$entry.id] = [pscustomobject]@{
            Id = [string]$entry.id
            Deprecated = [bool]$entry.deprecated
        }
    }

    $script:ExceptionMap = @{}
    foreach ($entry in $SpdxData.exceptions) {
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
}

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

Export-ModuleMember -Function Initialize-SpdxPowerShellReferenceParser, Invoke-SpdxExpressionValidation
