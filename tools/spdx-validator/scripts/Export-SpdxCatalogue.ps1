[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$SourceJsonPath,

    [Parameter(Mandatory = $true)]
    [string]$OutputTsvPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$SourceJsonPath = [System.IO.Path]::GetFullPath($SourceJsonPath)
$OutputTsvPath = [System.IO.Path]::GetFullPath($OutputTsvPath)

if (-not (Test-Path -LiteralPath $SourceJsonPath -PathType Leaf)) {
    throw "Pinned SPDX source JSON not found: $SourceJsonPath"
}

$data = Get-Content -LiteralPath $SourceJsonPath -Raw | ConvertFrom-Json
if ($data.licenseListVersion -cne "3.29.0") {
    throw "Unexpected SPDX license list version '$($data.licenseListVersion)'. Expected 3.29.0."
}
if ($data.licenses.Count -ne 740 -or $data.exceptions.Count -ne 86) {
    throw "Unexpected SPDX 3.29.0 catalogue counts: $($data.licenses.Count) licenses, $($data.exceptions.Count) exceptions."
}

$tab = [char]9
$newline = [char]10
$lines = [System.Collections.Generic.List[string]]::new()
[void]$lines.Add((@("SPDX-LICENSE-LIST", $data.licenseListVersion, $data.licenses.Count, $data.exceptions.Count) -join $tab))

foreach ($entry in $data.licenses) {
    $id = [string]$entry.id
    if ($id -cnotmatch "^[A-Za-z0-9][A-Za-z0-9.+-]*$") {
        throw "Invalid SPDX license identifier in pinned source: '$id'."
    }
    $deprecated = if ([bool]$entry.deprecated) { "true" } else { "false" }
    [void]$lines.Add((@("L", $id, $deprecated) -join $tab))
}

foreach ($entry in $data.exceptions) {
    $id = [string]$entry.id
    if ($id -cnotmatch "^[A-Za-z0-9][A-Za-z0-9.+-]*$") {
        throw "Invalid SPDX exception identifier in pinned source: '$id'."
    }
    $deprecated = if ([bool]$entry.deprecated) { "true" } else { "false" }
    [void]$lines.Add((@("E", $id, $deprecated) -join $tab))
}

$outputDirectory = Split-Path -Parent $OutputTsvPath
New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
$contents = ($lines -join $newline) + $newline
$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText($OutputTsvPath, $contents, $utf8NoBom)
Write-Host "[PASS] Exported SPDX $($data.licenseListVersion) compact catalogue: $($data.licenses.Count) licenses, $($data.exceptions.Count) exceptions."
