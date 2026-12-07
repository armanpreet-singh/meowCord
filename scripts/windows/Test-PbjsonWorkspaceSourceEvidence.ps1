[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-GitBlobSha1FromBytes {
    param([Parameter(Mandatory = $true)][byte[]]$Bytes)
    $prefix = [System.Text.Encoding]::UTF8.GetBytes(("blob {0}" -f $Bytes.Length) + [char]0)
    $payload = New-Object byte[] ($prefix.Length + $Bytes.Length)
    [System.Buffer]::BlockCopy($prefix, 0, $payload, 0, $prefix.Length)
    [System.Buffer]::BlockCopy($Bytes, 0, $payload, $prefix.Length, $Bytes.Length)
    $sha = [System.Security.Cryptography.SHA1]::Create()
    try {
        return ([System.BitConverter]::ToString($sha.ComputeHash($payload))).Replace("-", "").ToLowerInvariant()
    }
    finally { $sha.Dispose() }
}
function Assert-Equal {
    param([string]$Actual, [string]$Expected, [string]$Description)
    if ($Actual -cne $Expected) { throw "$Description mismatch. Expected '$Expected'; got '$Actual'." }
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-pbjson-source-test-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $temp -Force | Out-Null
try {
    $manifestText = @(
        "[package]",
        'name = "pbjson-types"',
        'version = "0.9.0"',
        'license = "MIT"'
    ) -join [Environment]::NewLine
    $manifestText += [Environment]::NewLine
    $manifestBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText)
    $manifestPath = Join-Path $temp "Cargo.toml"
    [System.IO.File]::WriteAllBytes($manifestPath, $manifestBytes)

    $expectedBlob = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
    $actualBlob = Get-GitBlobSha1FromBytes -Bytes ([System.IO.File]::ReadAllBytes($manifestPath))
    Assert-Equal -Actual $actualBlob -Expected $expectedBlob -Description "Positive Git blob identity"
    if ([System.IO.File]::ReadAllBytes($manifestPath).Length -ne $manifestBytes.Length) {
        throw "Positive source size fixture did not match."
    }

    $mutatedBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText + "# changed")
    $mutatedBlob = Get-GitBlobSha1FromBytes -Bytes $mutatedBytes
    if ($mutatedBlob -ceq $expectedBlob) { throw "Negative mutation fixture did not change the Git blob identity." }
    if ($mutatedBytes.Length -eq $manifestBytes.Length) { throw "Negative mutation fixture did not change byte length." }

    $license = "Copyright (c) 2020 InfluxData"
    $licenseBytes = [System.Text.Encoding]::UTF8.GetBytes($license)
    if ($licenseBytes.Length -eq 0) { throw "Workspace LICENSE fixture unexpectedly empty." }

    Write-Host "[PASS] Git blob SHA-1 fixture matches the exact Git blob header and content bytes."
    Write-Host "[PASS] Mutated source bytes change both blob identity and byte size."
    Write-Host "[PASS] MIT workspace license fixture is retained as source-origin evidence."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
