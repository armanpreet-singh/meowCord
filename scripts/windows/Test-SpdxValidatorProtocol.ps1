[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Import-Module (Join-Path $PSScriptRoot "SpdxValidatorProtocol.psm1") -Force
$script:Utf8 = [System.Text.UTF8Encoding]::new($false, $true)
$script:Assertions = 0

function Assert-Equal {
    param(
        [string]$Name,
        [AllowNull()]
        [object]$Expected,
        [AllowNull()]
        [object]$Actual
    )

    if ([string]$Expected -cne [string]$Actual) {
        throw "$Name failed: expected '$Expected', got '$Actual'."
    }
    $script:Assertions++
}

function Assert-Throws {
    param(
        [string]$Name,
        [scriptblock]$Action,
        [string]$ExpectedMessage
    )

    try {
        & $Action
    }
    catch {
        if ($_.Exception.Message -notlike "*$ExpectedMessage*") {
            throw "$Name failed with unexpected error: $($_.Exception.Message)"
        }
        $script:Assertions++
        return
    }

    throw "$Name did not throw the expected error containing '$ExpectedMessage'."
}

function New-FrameBytes {
    param([AllowEmptyString()][string]$Value)

    $stream = New-Object System.IO.MemoryStream
    try {
        Write-SpdxRustFrame -Stream $stream -Value $Value -Encoding $script:Utf8
        return ,$stream.ToArray()
    }
    finally {
        $stream.Dispose()
    }
}

function Add-FrameToStream {
    param(
        [System.IO.Stream]$Stream,
        [AllowEmptyString()][string]$Value
    )

    Write-SpdxRustFrame -Stream $Stream -Value $Value -Encoding $script:Utf8
}

function New-RecordFrames {
    param([pscustomobject]$Record)

    $stream = New-Object System.IO.MemoryStream
    try {
        foreach ($field in @(
            "ValidationStatus",
            "UsedLicenseIds",
            "UsedExceptionIds",
            "CustomLicenseRefs",
            "CustomExceptionRefs",
            "Diagnostics"
        )) {
            Add-FrameToStream -Stream $stream -Value ([string]$Record.$field)
        }
        return ,$stream.ToArray()
    }
    finally {
        $stream.Dispose()
    }
}

# Empty and ordinary UTF-8 expression frames round-trip without a delimiter.
$emptyFrame = New-FrameBytes -Value ""
$emptyStream = New-Object System.IO.MemoryStream(,$emptyFrame)
try {
    $emptyValue = Read-SpdxRustFrame -Stream $emptyStream -Encoding $script:Utf8 -FieldName "test expression" -MaximumBytes 1048576
    Assert-Equal -Name "zero-length input frame" -Expected "" -Actual $emptyValue
    Assert-Equal -Name "zero-length frame consumes exactly four bytes" -Expected 4 -Actual $emptyStream.Position
}
finally {
    $emptyStream.Dispose()
}

$utf8Value = "MIT OR Apache-2.0; 许可证 🔒"
$utf8Frame = New-FrameBytes -Value $utf8Value
$utf8Stream = New-Object System.IO.MemoryStream(,$utf8Frame)
try {
    $actual = Read-SpdxRustFrame -Stream $utf8Stream -Encoding $script:Utf8 -FieldName "UTF-8 expression" -MaximumBytes 1048576
    Assert-Equal -Name "UTF-8 expression round-trip" -Expected $utf8Value -Actual $actual
}
finally {
    $utf8Stream.Dispose()
}

# Multiple records/frames are consumed sequentially and preserve exact order.
$multiStream = New-Object System.IO.MemoryStream
try {
    Add-FrameToStream -Stream $multiStream -Value "first"
    Add-FrameToStream -Stream $multiStream -Value ""
    Add-FrameToStream -Stream $multiStream -Value "third"
    $multiStream.Position = 0
    Assert-Equal -Name "first frame order" -Expected "first" -Actual (Read-SpdxRustFrame -Stream $multiStream -Encoding $script:Utf8 -FieldName "first")
    Assert-Equal -Name "empty frame order" -Expected "" -Actual (Read-SpdxRustFrame -Stream $multiStream -Encoding $script:Utf8 -FieldName "second")
    Assert-Equal -Name "third frame order" -Expected "third" -Actual (Read-SpdxRustFrame -Stream $multiStream -Encoding $script:Utf8 -FieldName "third")
    Assert-Equal -Name "all frames consumed" -Expected $multiStream.Length -Actual $multiStream.Position
}
finally {
    $multiStream.Dispose()
}

# The production record reader must map all six fields by contract name and order.
$expectedRecord = [pscustomobject]@{
    ValidationStatus = "VALID_WITH_CUSTOM_REFERENCE"
    UsedLicenseIds = "MIT AND/OR Apache-2.0"
    UsedExceptionIds = "LLVM-exception"
    CustomLicenseRefs = "LicenseRef-vendor"
    CustomExceptionRefs = "AdditionRef-third-party"
    Diagnostics = "Custom reference requires source-text review."
}
$recordBytes = New-RecordFrames -Record $expectedRecord
$recordStream = New-Object System.IO.MemoryStream(,$recordBytes)
try {
    $actualRecord = Read-SpdxRustRecord -Stream $recordStream -Encoding $script:Utf8
    foreach ($field in @(
        "ValidationStatus",
        "UsedLicenseIds",
        "UsedExceptionIds",
        "CustomLicenseRefs",
        "CustomExceptionRefs",
        "Diagnostics"
    )) {
        Assert-Equal -Name "six-field record $field" -Expected $expectedRecord.$field -Actual $actualRecord.$field
    }
    Assert-Equal -Name "six-field record has no trailing bytes" -Expected $recordStream.Length -Actual $recordStream.Position
}
finally {
    $recordStream.Dispose()
}

# The frame reader fails closed on incomplete, invalid, or oversized values.
$truncatedHeader = [byte[]]@(0x03, 0x00)
$headerStream = New-Object System.IO.MemoryStream(,$truncatedHeader)
try {
    Assert-Throws -Name "truncated header" -ExpectedMessage "truncated output field length prefix" -Action {
        Read-SpdxRustFrame -Stream $headerStream -Encoding $script:Utf8 -FieldName "output field"
    }
}
finally {
    $headerStream.Dispose()
}

$truncatedPayload = [byte[]]@(0x05, 0x00, 0x00, 0x00, 0x4D, 0x49)
$payloadStream = New-Object System.IO.MemoryStream(,$truncatedPayload)
try {
    Assert-Throws -Name "truncated payload" -ExpectedMessage "truncated output field payload" -Action {
        Read-SpdxRustFrame -Stream $payloadStream -Encoding $script:Utf8 -FieldName "output field"
    }
}
finally {
    $payloadStream.Dispose()
}

$invalidUtf8 = [byte[]]@(0x01, 0x00, 0x00, 0x00, 0xFF)
$invalidStream = New-Object System.IO.MemoryStream(,$invalidUtf8)
try {
    Assert-Throws -Name "invalid UTF-8" -ExpectedMessage "not valid UTF-8" -Action {
        Read-SpdxRustFrame -Stream $invalidStream -Encoding $script:Utf8 -FieldName "output field"
    }
}
finally {
    $invalidStream.Dispose()
}

$oversizedHeader = [System.BitConverter]::GetBytes([uint32]11)
$oversizedStream = New-Object System.IO.MemoryStream(,$oversizedHeader)
try {
    Assert-Throws -Name "oversized output field" -ExpectedMessage "exceeds the 10-byte safety limit" -Action {
        Read-SpdxRustFrame -Stream $oversizedStream -Encoding $script:Utf8 -FieldName "output field" -MaximumBytes 10
    }
}
finally {
    $oversizedStream.Dispose()
}

# Writers enforce caller-specific byte limits before touching the destination.
$limitStream = New-Object System.IO.MemoryStream
try {
    Assert-Throws -Name "oversized input expression" -ExpectedMessage "exceeds the 3-byte safety limit" -Action {
        Write-SpdxRustFrame -Stream $limitStream -Value "MIT!" -Encoding $script:Utf8 -MaximumBytes 3
    }
    Assert-Equal -Name "oversized write leaves stream untouched" -Expected 0 -Actual $limitStream.Length
}
finally {
    $limitStream.Dispose()
}

# The record reader rejects unknown status values before the caller consumes them.
$invalidStatusRecord = [pscustomobject]@{
    ValidationStatus = "NOT_A_STATUS"
    UsedLicenseIds = ""
    UsedExceptionIds = ""
    CustomLicenseRefs = ""
    CustomExceptionRefs = ""
    Diagnostics = "test"
}
$invalidStatusBytes = New-RecordFrames -Record $invalidStatusRecord
$invalidStatusStream = New-Object System.IO.MemoryStream(,$invalidStatusBytes)
try {
    Assert-Throws -Name "unsupported status" -ExpectedMessage "unsupported status 'NOT_A_STATUS'" -Action {
        Read-SpdxRustRecord -Stream $invalidStatusStream -Encoding $script:Utf8
    }
}
finally {
    $invalidStatusStream.Dispose()
}

Write-Host "[PASS] SPDX validator protocol adapter tests passed ($script:Assertions assertions; no Rust executable required)."
