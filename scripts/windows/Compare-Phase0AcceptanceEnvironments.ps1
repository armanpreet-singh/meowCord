[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$ClientAPath,

    [Parameter(Mandatory = $true)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$ClientBPath,

    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Import-Module (Join-Path $PSScriptRoot "Phase0AcceptanceEnvironment.psm1") -Force

$clientA = Get-Content -LiteralPath $ClientAPath -Raw | ConvertFrom-Json -ErrorAction Stop
$clientB = Get-Content -LiteralPath $ClientBPath -Raw | ConvertFrom-Json -ErrorAction Stop
$comparison = Compare-Phase0AcceptanceEnvironmentManifests -ClientA $clientA -ClientB $clientB

if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowcord-phase0-pair-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}

$resolvedOutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$repositoryRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$repositoryPrefix = $repositoryRoot.TrimEnd([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)) + [System.IO.Path]::DirectorySeparatorChar
if ($resolvedOutputDirectory.StartsWith($repositoryPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Write client comparison reports outside the repository working tree."
}

New-Item -ItemType Directory -Path $resolvedOutputDirectory -Force | Out-Null
$jsonPath = Join-Path $resolvedOutputDirectory "phase0-client-environment-comparison.json"
$markdownPath = Join-Path $resolvedOutputDirectory "phase0-client-environment-comparison.md"

$comparison | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $jsonPath -Encoding UTF8

$markdown = New-Object System.Collections.Generic.List[string]
$markdown.Add("# meowCord Client A/B Environment Comparison")
$markdown.Add("")
$markdown.Add("- Compared (UTC): $($comparison.ComparedAtUtc)")
$markdown.Add("- Overall status: **$($comparison.OverallStatus)**")
$markdown.Add("- Client A commit: $($comparison.ClientACommit)")
$markdown.Add("- Client B commit: $($comparison.ClientBCommit)")
$markdown.Add("- Environment consistent: $($comparison.EnvironmentConsistent)")
$markdown.Add("")
$markdown.Add("| Check | Status | Details |")
$markdown.Add("|---|---|---|")
foreach ($check in $comparison.Checks) {
    $safeDetails = ([string]$check.Details).Replace("|", "\|").Replace([Environment]::NewLine, " ")
    $markdown.Add("| $($check.Name) | $($check.Status) | $safeDetails |")
}
$markdown.Add("")
$markdown.Add("This report compares build/source environment metadata only. It does not prove device enumeration, room connectivity, audible audio, mute behavior, or any other physical acceptance criterion.")
$markdown.Add("No LiveKit URL, token, API secret, machine name, user name, or audio device identifier is read or recorded.")
$markdown | Set-Content -LiteralPath $markdownPath -Encoding UTF8

Write-Host "Client A/B environment comparison: $($comparison.OverallStatus)"
Write-Host "JSON: $jsonPath"
Write-Host "Markdown: $markdownPath"

if ($comparison.OverallStatus -eq "REJECTED") {
    exit 2
}
if ($comparison.OverallStatus -eq "REVIEW_REQUIRED") {
    exit 3
}
exit 0
