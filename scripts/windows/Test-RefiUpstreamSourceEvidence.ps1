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
function Assert-R-efiAuthorsLicenseText {
    param([string]$Text)
    $required = @(
        '(?i)triple-licensed',
        '(?i)MIT License',
        '(?i)Apache\s+License',
        '(?i)GNU Lesser General Public License',
        '(?m)^AUTHORS-MIT:',
        '(?m)^AUTHORS-ASL:',
        '(?m)^AUTHORS-LGPL:'
    )
    foreach ($pattern in $required) {
        if (-not [regex]::IsMatch($Text, $pattern)) { throw "Missing required r-efi license section: $pattern" }
    }
}
function Assert-SafeVcsPath {
    param([string]$Path)
    $normalized = ([string]$Path).Replace("\", "/")
    if ($normalized.Trim("/") -eq ".") { return "" }
    if ($normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "Unsafe VCS source path: '$Path'."
    }
    return $normalized.Trim("/")
}

$manifestText = @(
    "[package]",
    'name = "r-efi"',
    'version = "5.3.0"',
    'license = "MIT OR Apache-2.0 OR LGPL-2.1-or-later"',
    'repository = "https://github.com/r-efi/r-efi"'
) -join [Environment]::NewLine
$manifestBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText + [Environment]::NewLine)
$blobA = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
$blobB = Get-GitBlobSha1FromBytes -Bytes $manifestBytes
if ($blobA -cne $blobB) { throw "Positive Git blob identity fixture failed." }
$changedBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestText + "# modified" + [Environment]::NewLine)
if ((Get-GitBlobSha1FromBytes -Bytes $changedBytes) -ceq $blobA) { throw "Negative source mutation did not change the Git blob identity." }

$authors = @(
    "LICENSE:",
    "This project is triple-licensed under the MIT License, the Apache License, Version 2.0, and the GNU Lesser General Public License, Version 2.1+.",
    "",
    "AUTHORS-MIT:",
    "MIT terms",
    "",
    "AUTHORS-ASL:",
    "Apache terms",
    "",
    "AUTHORS-LGPL:",
    "GNU Lesser General Public License terms"
) -join [Environment]::NewLine
Assert-R-efiAuthorsLicenseText -Text $authors
$missingL gpl = $authors -replace '(?m)^AUTHORS-LGPL:.*(\r?\n)?', ''
$rejected = $false
try { Assert-R-efiAuthorsLicenseText -Text $missingL gpl } catch { $rejected = $true }
if (-not $rejected) { throw "Negative license fixture did not reject AUTHORS without the LGPL alternative." }

$path = Assert-SafeVcsPath -Path "."
if ($path -ne "") { throw "Repository-root Cargo VCS path should normalize to empty." }
$path = Assert-SafeVcsPath -Path "crates/r-efi"
if ($path -cne "crates/r-efi") { throw "Valid repository-relative Cargo VCS path fixture failed." }
$rejected = $false
try { [void](Assert-SafeVcsPath -Path "../outside") } catch { $rejected = $true }
if (-not $rejected) { throw "Negative VCS path fixture did not reject path traversal." }

Write-Host "[PASS] Git blob SHA-1 is stable for identical bytes and changes after source mutation."
Write-Host "[PASS] r-efi AUTHORS source requires MIT, Apache-2.0 and LGPL-2.1+ alternatives."
Write-Host "[PASS] Repository-root and nested Cargo VCS paths are normalized safely."
Write-Host "[PASS] Path traversal and missing LGPL license evidence are rejected."
