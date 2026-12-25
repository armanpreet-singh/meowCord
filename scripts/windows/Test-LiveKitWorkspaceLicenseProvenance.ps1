[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-LiveKitWorkspaceLicenseProvenance.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) {
    throw "LiveKit workspace provenance exporter not found: $exporter"
}
$exporterText = Get-Content -LiteralPath $exporter -Raw
if ($exporterText -notmatch 'PinnedGitSourceEvidence\\.psm1' -or
    $exporterText -notmatch 'Get-PinnedGitSourceFile' -or
    $exporterText -notmatch 'Clear-PinnedGitSourceStores') {
    throw "LiveKit workspace provenance exporter must use and clean up the shared pinned-Git source helper."
}
if ($exporterText -match 'Invoke-WebRequest') {
    throw "LiveKit workspace provenance exporter must not fetch each source file from raw.githubusercontent.com."
}

function Assert-Equal {
    param([object]$Actual, [object]$Expected, [string]$Description)
    if ([string]$Actual -cne [string]$Expected) {
        throw "$Description failed. Expected '$Expected'; got '$Actual'."
    }
}

function Get-GitBlobSha1 {
    param([Parameter(Mandatory = $true)][byte[]]$ContentBytes)
    $prefix = [System.Text.Encoding]::ASCII.GetBytes(("blob {0}" -f $ContentBytes.Length) + [char]0)
    $payload = New-Object byte[] ($prefix.Length + $ContentBytes.Length)
    [System.Buffer]::BlockCopy($prefix, 0, $payload, 0, $prefix.Length)
    [System.Buffer]::BlockCopy($ContentBytes, 0, $payload, $prefix.Length, $ContentBytes.Length)
    $algorithm = [System.Security.Cryptography.SHA1]::Create()
    try {
        return ([System.BitConverter]::ToString($algorithm.ComputeHash($payload))).Replace("-", "").ToLowerInvariant()
    }
    finally {
        $algorithm.Dispose()
    }
}

function Get-Sha256 {
    param([Parameter(Mandatory = $true)][string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-livekit-workspace-provenance-test-" + [guid]::NewGuid().ToString("N"))
$sourceRoot = Join-Path $tempRoot "source"
$outputRoot = Join-Path $tempRoot "output"
$negativeRoot = Join-Path $tempRoot "negative-output"
$manifestPath = Join-Path $tempRoot "expected-source-manifest.csv"
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null

try {
    $newline = [System.Environment]::NewLine
    $fixtureFiles = @(
        [pscustomobject]@{
            Path = "Cargo.toml"
            EvidenceType = "WORKSPACE_MANIFEST"
            PackageName = ""
            PackageVersion = ""
            Content = "[workspace]" + $newline + "[workspace.package]" + $newline + 'license = "Apache-2.0"' + $newline
        },
        [pscustomobject]@{
            Path = "LICENSE"
            EvidenceType = "WORKSPACE_LICENSE"
            PackageName = ""
            PackageVersion = ""
            Content = "Synthetic Apache-2.0 workspace license fixture." + $newline
        },
        [pscustomobject]@{
            Path = "NOTICE"
            EvidenceType = "WORKSPACE_NOTICE"
            PackageName = ""
            PackageVersion = ""
            Content = "Synthetic upstream notice fixture." + $newline
        },
        [pscustomobject]@{
            Path = "demo-member/Cargo.toml"
            EvidenceType = "PACKAGE_MANIFEST"
            PackageName = "demo-member"
            PackageVersion = "1.2.3"
            Content = "[package]" + $newline + 'name = "demo-member"' + $newline + 'version = "1.2.3"' + $newline + 'license.workspace = true' + $newline
        }
    )

    $expectedRows = New-Object System.Collections.Generic.List[object]
    $utf8 = [System.Text.UTF8Encoding]::new($false)
    foreach ($fixture in $fixtureFiles) {
        $path = Join-Path $sourceRoot $fixture.Path.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        New-Item -ItemType Directory -Path (Split-Path -Parent $path) -Force | Out-Null
        [System.IO.File]::WriteAllText($path, $fixture.Content, $utf8)
        $bytes = [System.IO.File]::ReadAllBytes($path)
        $expectedRows.Add([pscustomobject]@{
            Path = $fixture.Path
            EvidenceType = $fixture.EvidenceType
            ExpectedGitBlobSha1 = (Get-GitBlobSha1 -ContentBytes $bytes)
            ExpectedSizeBytes = [int64]$bytes.Length
            PackageName = $fixture.PackageName
            PackageVersion = $fixture.PackageVersion
        })
    }
    $expectedRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8

    & $exporter -SourceRoot $sourceRoot -ExpectedSourceManifestPath $manifestPath -OutputDirectory $outputRoot

    $recordsPath = Join-Path $outputRoot "livekit-workspace-source-evidence-files.csv"
    $summaryPath = Join-Path $outputRoot "livekit-workspace-source-summary.md"
    $hashPath = Join-Path $outputRoot "livekit-workspace-source-sha256.csv"
    foreach ($required in @($recordsPath, $summaryPath, $hashPath)) {
        if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
            throw "Required upstream workspace evidence output is missing: $required"
        }
    }

    $records = @(Import-Csv -LiteralPath $recordsPath)
    $hashRows = @(Import-Csv -LiteralPath $hashPath)
    Assert-Equal $records.Count 4 "Source evidence row count"
    Assert-Equal @($records | Where-Object { $_.EvidenceType -eq "WORKSPACE_MANIFEST" }).Count 1 "Workspace manifest row count"
    Assert-Equal @($records | Where-Object { $_.EvidenceType -eq "WORKSPACE_LICENSE" }).Count 1 "Workspace license row count"
    Assert-Equal @($records | Where-Object { $_.EvidenceType -eq "WORKSPACE_NOTICE" }).Count 1 "Workspace notice row count"
    Assert-Equal @($records | Where-Object { $_.EvidenceType -eq "PACKAGE_MANIFEST" -and $_.WorkspaceLicenseInherited -eq "True" }).Count 1 "Workspace-inheriting package manifest count"

    foreach ($row in $records) {
        $copied = Join-Path (Join-Path $outputRoot "livekit-workspace-source-evidence") $row.SourcePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $copied -PathType Leaf)) {
            throw "Copied workspace evidence file is missing: $copied"
        }
        Assert-Equal (Get-GitBlobSha1 -ContentBytes ([System.IO.File]::ReadAllBytes($copied))) $row.ActualGitBlobSha1 "Git blob identity for $($row.SourcePath)"
        Assert-Equal (Get-Sha256 -Path $copied) $row.Sha256 "SHA-256 for $($row.SourcePath)"
        Assert-Equal (Get-Item -LiteralPath $copied).Length ([int64]$row.SizeBytes) "Size for $($row.SourcePath)"
    }

    foreach ($row in $hashRows) {
        $path = Join-Path $outputRoot $row.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            throw "Evidence manifest references a missing file: $path"
        }
        Assert-Equal (Get-Sha256 -Path $path) $row.Sha256 "Manifest SHA-256 for $($row.RelativePath)"
        Assert-Equal (Get-Item -LiteralPath $path).Length ([int64]$row.SizeBytes) "Manifest size for $($row.RelativePath)"
    }

    $tamperPath = Join-Path $sourceRoot "demo-member/Cargo.toml"
    [System.IO.File]::AppendAllText($tamperPath, "# deliberate fixture mutation" + $newline, $utf8)
    $mutationRejected = $false
    try {
        & $exporter -SourceRoot $sourceRoot -ExpectedSourceManifestPath $manifestPath -OutputDirectory $negativeRoot
    }
    catch {
        $mutationRejected = $true
    }
    if (-not $mutationRejected) {
        throw "Exporter accepted a workspace source file that changed after the expected Git blob/SHA-256 evidence was created."
    }

    Write-Host "[PASS] Captured a synthetic workspace manifest, root LICENSE, root NOTICE and member Cargo manifest."
    Write-Host "[PASS] Verified Git blob identity, byte size and SHA-256 for every copied file."
    Write-Host "[PASS] Verified Apache-2.0 workspace declaration and package license.workspace inheritance."
    Write-Host "[PASS] Independently verified every compact evidence manifest hash and size."
    Write-Host "[PASS] Rejected source bytes mutated after the expected source manifest was created."
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}
