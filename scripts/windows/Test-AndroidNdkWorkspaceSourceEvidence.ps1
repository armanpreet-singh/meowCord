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
    try { return ([System.BitConverter]::ToString($sha.ComputeHash($payload))).Replace("-", "").ToLowerInvariant() }
    finally { $sha.Dispose() }
}
function Assert-Equal {
    param([string]$Actual, [string]$Expected, [string]$Description)
    if ($Actual -cne $Expected) { throw "$Description mismatch. Expected '$Expected'; got '$Actual'." }
}
function Assert-SafeVcsPath {
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "Unsafe VCS source path: '$Path'."
    }
    return $normalized.Trim("/")
}

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-android-ndk-source-test-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $temp -Force | Out-Null
try {
    $manifestText = @(
        "[package]",
        'name = "ndk-sys"',
        'version = "0.6.0+11769913"',
        'license = "MIT OR Apache-2.0"'
    ) -join [Environment]::NewLine
    $manifestText += [Environment]::NewLine
    $manifestBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText)
    $manifestPath = Join-Path $temp "Cargo.toml"
    [System.IO.File]::WriteAllBytes($manifestPath, $manifestBytes)

    $expectedBlob = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
    $actualBlob = Get-GitBlobSha1FromBytes -Bytes ([System.IO.File]::ReadAllBytes($manifestPath))
    Assert-Equal -Actual $actualBlob -Expected $expectedBlob -Description "Positive Git blob identity"
    if ([System.IO.File]::ReadAllBytes($manifestPath).Length -ne $manifestBytes.Length) { throw "Positive source size fixture did not match." }

    $vcsJson = '{"git":{"sha1":"' + ("a" * 40) + '"},"path_in_vcs":"ndk-sys"}'
    $vcs = $vcsJson | ConvertFrom-Json
    if ([string]$vcs.git.sha1 -notmatch '^[0-9a-f]{40}$') { throw "Positive Cargo VCS commit fixture failed." }
    Assert-Equal -Actual (Assert-SafeVcsPath -Path $vcs.path_in_vcs) -Expected "ndk-sys" -Description "Positive Cargo VCS source path"

    $mutatedBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText + "# changed")
    $mutatedBlob = Get-GitBlobSha1FromBytes -Bytes $mutatedBytes
    if ($mutatedBlob -ceq $expectedBlob) { throw "Negative source mutation fixture did not change Git blob identity." }
    if ($mutatedBytes.Length -eq $manifestBytes.Length) { throw "Negative source mutation fixture did not change byte length." }

    $rejected = $false
    try { [void](Assert-SafeVcsPath -Path "../outside") } catch { $rejected = $true }
    if (-not $rejected) { throw "Negative VCS path fixture did not reject path traversal." }

    Write-Host "[PASS] Git blob SHA-1 fixture uses the exact Git object header and source bytes."
    Write-Host "[PASS] Valid 40-character Cargo VCS commit and repository-relative package path are parsed."
    Write-Host "[PASS] Mutated source bytes change blob identity and byte length."
    Write-Host "[PASS] Path traversal in Cargo VCS metadata is rejected."
}
finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
