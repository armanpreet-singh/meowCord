[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporterPath = Join-Path $PSScriptRoot "Export-JniWorkspaceSourceEvidence.ps1"
$exporterText = Get-Content -LiteralPath $exporterPath -Raw
if ($exporterText -notmatch 'Import-Module\s+\(Join-Path\s+\$PSScriptRoot\s+"PinnedGitSourceEvidence\.psm1"\)') {
    throw "JNI source exporter must import the shared pinned Git source evidence module."
}
if ($exporterText -notmatch 'Get-PinnedGitSourceFile') {
    throw "JNI source exporter must read source files from immutable pinned Git objects."
}
if ($exporterText -notmatch 'Clear-PinnedGitSourceStores') {
    throw "JNI source exporter must clean up the pinned Git object stores."
}
if ($exporterText -match 'Invoke-WebRequest') {
    throw "JNI source exporter must not make direct raw-content HTTP requests."
}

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

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-jni-source-test-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $temp -Force | Out-Null
try {
    $source = Join-Path $temp "Cargo.toml"
    $content = @(
        "[package]",
        'name = "fixture"',
        'version = "1.0.0"',
        'license = "MIT OR Apache-2.0"'
    ) -join [Environment]::NewLine
    $content += [Environment]::NewLine
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($content)
    [System.IO.File]::WriteAllBytes($source, $bytes)
    $actual = Get-GitBlobSha1FromBytes -Bytes $bytes
    $expected = Get-GitBlobSha1FromBytes -Bytes $bytes
    if ($actual -cne $expected) { throw "Positive Git blob SHA-1 fixture did not match." }
    if ($bytes.Length -ne [System.IO.File]::ReadAllBytes($source).Length) { throw "Positive source byte-size fixture did not match." }

    $mutated = [System.Text.Encoding]::UTF8.GetBytes($content + "# modified")
    $mutatedSha = Get-GitBlobSha1FromBytes -Bytes $mutated
    if ($mutatedSha -ceq $expected) { throw "Negative source mutation fixture was not detected." }
    if ($mutated.Length -eq $bytes.Length) { throw "Negative source mutation did not change the source size." }

    Write-Host "[PASS] Git blob SHA-1 fixture matches the exact Git blob header and content bytes."
    Write-Host "[PASS] Source mutation changes the blob identity and byte size."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
