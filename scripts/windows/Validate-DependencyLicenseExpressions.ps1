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


function Read-SpdxRustFrame {
    param(
        [Parameter(Mandatory = $true)]
        [System.IO.Stream]$Stream,

        [Parameter(Mandatory = $true)]
        [System.Text.Encoding]$Encoding,

        [Parameter(Mandatory = $true)]
        [string]$FieldName
    )

    $lengthBytes = New-Object byte[] 4
    $offset = 0
    while ($offset -lt 4) {
        $read = $Stream.Read($lengthBytes, $offset, 4 - $offset)
        if ($read -le 0) {
            throw "Rust SPDX validator ended before output field '$FieldName'."
        }
        $offset += $read
    }

    $length = [System.BitConverter]::ToUInt32($lengthBytes, 0)
    if ($length -gt 4194304) {
        throw "Rust SPDX validator output field '$FieldName' exceeds the 4 MiB safety limit."
    }

    if ($length -eq 0) {
        return ""
    }

    $payload = New-Object byte[] ([int]$length)
    $offset = 0
    while ($offset -lt $payload.Length) {
        $read = $Stream.Read($payload, $offset, $payload.Length - $offset)
        if ($read -le 0) {
            throw "Rust SPDX validator returned a truncated output field '$FieldName'."
        }
        $offset += $read
    }

    try {
        return $Encoding.GetString($payload)
    }
    catch {
        throw "Rust SPDX validator output field '$FieldName' is not valid UTF-8."
    }
}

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
        $fieldNames = @(
            "ValidationStatus",
            "UsedLicenseIds",
            "UsedExceptionIds",
            "CustomLicenseRefs",
            "CustomExceptionRefs",
            "Diagnostics"
        )
        $allowedStatuses = @(
            "VALID",
            "VALID_WITH_CUSTOM_REFERENCE",
            "DEPRECATED_IDENTIFIER",
            "UNKNOWN_IDENTIFIER",
            "INVALID_SYNTAX",
            "NON_STANDARD_SEPARATOR",
            "NO_LICENSE_DECLARATION"
        )

        foreach ($expression in $Expressions) {
            if ($null -eq $expression) {
                $expression = ""
            }

            $payload = $utf8.GetBytes([string]$expression)
            if ($payload.Length -gt 1048576) {
                throw "An SPDX expression exceeds the Rust validator's 1 MiB input limit."
            }

            $lengthBytes = [System.BitConverter]::GetBytes([uint32]$payload.Length)
            $inputStream.Write($lengthBytes, 0, $lengthBytes.Length)
            if ($payload.Length -gt 0) {
                $inputStream.Write($payload, 0, $payload.Length)
            }
            $inputStream.Flush()

            [string[]]$fields = New-Object string[] 6
            for ($fieldIndex = 0; $fieldIndex -lt 6; $fieldIndex++) {
                $fields[$fieldIndex] = Read-SpdxRustFrame -Stream $outputStream -Encoding $utf8 -FieldName $fieldNames[$fieldIndex]
            }

            if ($allowedStatuses -notcontains $fields[0]) {
                throw "Rust SPDX validator returned an unsupported status '$($fields[0])'."
            }

            [void]$records.Add([pscustomobject]@{
                ValidationStatus = $fields[0]
                UsedLicenseIds = $fields[1]
                UsedExceptionIds = $fields[2]
                CustomLicenseRefs = $fields[3]
                CustomExceptionRefs = $fields[4]
                Diagnostics = $fields[5]
            })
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
# Keep the field assertions here so the Windows inventory/regression workflows validate the
# PowerShell reference implementation before it is replaced by the Rust parser.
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
Write-Host "[PASS] Rust SPDX parser matched the retained PowerShell reference for all $($packageRows.Count) inventory rows (six fields each)."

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
