Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$script:SpdxRustAllowedStatuses = @(
    "VALID",
    "VALID_WITH_CUSTOM_REFERENCE",
    "DEPRECATED_IDENTIFIER",
    "UNKNOWN_IDENTIFIER",
    "INVALID_SYNTAX",
    "NON_STANDARD_SEPARATOR",
    "NO_LICENSE_DECLARATION"
)

function Read-SpdxRustExactBytes {
    param(
        [Parameter(Mandatory = $true)]
        [System.IO.Stream]$Stream,

        [Parameter(Mandatory = $true)]
        [int]$Count,

        [Parameter(Mandatory = $true)]
        [string]$FieldName
    )

    $bytes = New-Object byte[] $Count
    $offset = 0
    while ($offset -lt $Count) {
        $read = $Stream.Read($bytes, $offset, $Count - $offset)
        if ($read -le 0) {
            throw "Rust SPDX validator returned a truncated $FieldName."
        }
        $offset += $read
    }

    return ,$bytes
}

function Read-SpdxRustFrame {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [System.IO.Stream]$Stream,

        [Parameter(Mandatory = $true)]
        [System.Text.Encoding]$Encoding,

        [string]$FieldName = "output field",

        [uint32]$MaximumBytes = 4194304
    )

    $lengthBytes = Read-SpdxRustExactBytes -Stream $Stream -Count 4 -FieldName "$FieldName length prefix"
    $length = [System.BitConverter]::ToUInt32($lengthBytes, 0)
    if ($length -gt $MaximumBytes) {
        throw "Rust SPDX validator $FieldName exceeds the $MaximumBytes-byte safety limit."
    }

    if ($length -eq 0) {
        return ""
    }

    $payload = Read-SpdxRustExactBytes -Stream $Stream -Count ([int]$length) -FieldName "$FieldName payload"
    try {
        return $Encoding.GetString($payload)
    }
    catch [System.Text.DecoderFallbackException] {
        throw "Rust SPDX validator $FieldName is not valid UTF-8."
    }
}

function Write-SpdxRustFrame {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [System.IO.Stream]$Stream,

        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]$Value,

        [Parameter(Mandatory = $true)]
        [System.Text.Encoding]$Encoding,

        [uint32]$MaximumBytes = 4194304,

        [string]$FieldName = "input expression"
    )

    $payload = $Encoding.GetBytes($Value)
    if ($payload.Length -gt $MaximumBytes) {
        throw "SPDX validator $FieldName exceeds the $MaximumBytes-byte safety limit."
    }

    $lengthBytes = [System.BitConverter]::GetBytes([uint32]$payload.Length)
    $Stream.Write($lengthBytes, 0, $lengthBytes.Length)
    if ($payload.Length -gt 0) {
        $Stream.Write($payload, 0, $payload.Length)
    }
}

function Read-SpdxRustRecord {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [System.IO.Stream]$Stream,

        [Parameter(Mandatory = $true)]
        [System.Text.Encoding]$Encoding,

        [uint32]$MaximumFieldBytes = 4194304
    )

    $fieldNames = @(
        "ValidationStatus",
        "UsedLicenseIds",
        "UsedExceptionIds",
        "CustomLicenseRefs",
        "CustomExceptionRefs",
        "Diagnostics"
    )
    $fields = New-Object string[] 6
    for ($index = 0; $index -lt $fieldNames.Count; $index++) {
        $fields[$index] = Read-SpdxRustFrame -Stream $Stream -Encoding $Encoding -FieldName $fieldNames[$index] -MaximumBytes $MaximumFieldBytes
    }

    if ($script:SpdxRustAllowedStatuses -notcontains $fields[0]) {
        throw "Rust SPDX validator returned an unsupported status '$($fields[0])'."
    }

    return [pscustomobject]@{
        ValidationStatus = $fields[0]
        UsedLicenseIds = $fields[1]
        UsedExceptionIds = $fields[2]
        CustomLicenseRefs = $fields[3]
        CustomExceptionRefs = $fields[4]
        Diagnostics = $fields[5]
    }
}

Export-ModuleMember -Function Read-SpdxRustFrame, Write-SpdxRustFrame, Read-SpdxRustRecord
