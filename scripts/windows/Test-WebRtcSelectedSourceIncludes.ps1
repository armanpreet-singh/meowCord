[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-WebRtcSelectedSourceIncludes.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) {
    throw "Selected source include exporter not found: $exporter"
}

$exporterText = Get-Content -LiteralPath $exporter -Raw
if ($exporterText -notmatch 'Get-PinnedGitSourceFile' -or
    $exporterText -notmatch 'PinnedGitSourceEvidence\.psm1' -or
    $exporterText -match 'Invoke-WebRequest\s+-Uri') {
    throw "Selected source include exporter must use the shared pinned-Git object-store reader, not raw-content HTTP."
}

function Assert-Equal {
    param([object]$Actual, [object]$Expected, [string]$Description)
    if ([string]$Actual -cne [string]$Expected) {
        throw "$Description failed. Expected '$Expected'; got '$Actual'."
    }
}

function ConvertTo-HexString {
    param([Parameter(Mandatory = $true)][byte[]]$Bytes)
    return [System.BitConverter]::ToString($Bytes).Replace("-", "").ToLowerInvariant()
}

function Get-GitBlobSha1 {
    param([Parameter(Mandatory = $true)][byte[]]$ContentBytes)
    $prefix = [System.Text.Encoding]::ASCII.GetBytes(("blob {0}" -f $ContentBytes.Length) + [char]0)
    $stream = [System.IO.MemoryStream]::new()
    try {
        $stream.Write($prefix, 0, $prefix.Length)
        $stream.Write($ContentBytes, 0, $ContentBytes.Length)
        $sha1 = [System.Security.Cryptography.SHA1]::Create()
        try { return ConvertTo-HexString -Bytes ($sha1.ComputeHash($stream.ToArray())) }
        finally { $sha1.Dispose() }
    }
    finally { $stream.Dispose() }
}

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-selected-source-includes-test-" + [guid]::NewGuid().ToString("N"))
$sourceRoot = Join-Path $tempRoot "source-root"
$outputRoot = Join-Path $tempRoot "output"
$negativeOutput = Join-Path $tempRoot "negative-output"
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null

$sourcePaths = @(
    "modules/desktop_capture/cropping_window_capturer_win.cc",
    "modules/desktop_capture/win/dxgi_duplicator_controller.cc",
    "modules/desktop_capture/win/full_screen_win_application_handler.cc",
    "modules/desktop_capture/win/dxgi_desktop_frame.cc",
    "modules/desktop_capture/win/wgc_capture_session.cc"
)
$commit = "a545de45259b47dfac5f3635863e47cb601f1bb2"
$sourceRows = New-Object System.Collections.Generic.List[object]
$utf8 = [System.Text.UTF8Encoding]::new($false)

try {
    for ($index = 0; $index -lt $sourcePaths.Count; $index++) {
        $path = $sourcePaths[$index]
        $destination = Join-Path $sourceRoot $path.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
        $lines = @(
            "/* include parser fixture $index */",
            ('#include "fixture_' + $index + '.h"'),
            "#include <windows.h>",
            "#if defined(TEST_CONDITION_$index)",
            "# include <conditional_$index.h>",
            "#else",
            "# include HEADER_MACRO_$index",
            "#endif"
        )
        if ($index -eq 0) {
            $lines += '#include_next "next_fixture.h"'
        }
        $content = ($lines -join [System.Environment]::NewLine) + [System.Environment]::NewLine
        [System.IO.File]::WriteAllText($destination, $content, $utf8)
        $bytes = [System.IO.File]::ReadAllBytes($destination)
        $sourceRows.Add([pscustomobject]@{
            EvidenceType = "SELECTED_SOURCE_FILE"
            SourcePath = $path
            SourceRepository = "livekit/libwebrtc"
            SourceCommit = $commit
            SourceUrl = "https://raw.githubusercontent.com/livekit/libwebrtc/$commit/$path"
            SizeBytes = [int64]$bytes.Length
            Sha256 = (ConvertTo-HexString -Bytes ([System.Security.Cryptography.SHA256]::HashData($bytes)))
            GitBlobSha1 = (Get-GitBlobSha1 -ContentBytes $bytes)
        })
    }

    $rootPaths = @("LICENSE", "PATENTS", "AUTHORS")
    $rootTypes = @("ROOT_LICENSE", "PATENT_GRANT_REFERENCE", "AUTHORS_INDEX")
    for ($index = 0; $index -lt 3; $index++) {
        $sourceRows.Add([pscustomobject]@{
            EvidenceType = $rootTypes[$index]
            SourcePath = $rootPaths[$index]
            SourceRepository = "livekit/libwebrtc"
            SourceCommit = $commit
            SourceUrl = "https://raw.githubusercontent.com/livekit/libwebrtc/$commit/$($rootPaths[$index])"
            SizeBytes = 1
            Sha256 = "fixture"
            GitBlobSha1 = "fixture"
        })
    }

    $evidencePath = Join-Path $tempRoot "source-evidence.csv"
    $sourceRows | Export-Csv -LiteralPath $evidencePath -NoTypeInformation -Encoding UTF8
    & $exporter -SourceEvidencePath $evidencePath -SourceRoot $sourceRoot -OutputDirectory $outputRoot

    $includePath = Join-Path $outputRoot "webrtc-selected-source-includes.csv"
    $summaryCsvPath = Join-Path $outputRoot "webrtc-selected-source-include-summary.csv"
    $manifestPath = Join-Path $outputRoot "review-package/review-package-sha256.csv"
    foreach ($required in @($includePath, $summaryCsvPath, $manifestPath)) {
        if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
            throw "Expected include inventory output is missing: $required"
        }
    }

    $includes = @(Import-Csv -LiteralPath $includePath)
    $perFile = @(Import-Csv -LiteralPath $summaryCsvPath)
    $manifest = @(Import-Csv -LiteralPath $manifestPath)
    $quotedCount = @($includes | Where-Object { $_.IncludeForm -eq "QUOTED" }).Count
    $angleCount = @($includes | Where-Object { $_.IncludeForm -eq "ANGLE" }).Count
    $macroCount = @($includes | Where-Object { $_.IncludeForm -eq "MACRO_OR_UNRESOLVED" }).Count
    $includeNextCount = @($includes | Where-Object { $_.Directive -eq "INCLUDE_NEXT" }).Count
    $conditionalCount = @($includes | Where-Object { [int]$_.ConditionalDepth -gt 0 }).Count
    $resolvedCount = @($includes | Where-Object { $_.ResolutionStatus -ne "NOT_RESOLVED" }).Count
    $lineNumberCount = @($includes | Where-Object { $_.SourcePath -eq $sourcePaths[0] -and $_.LineNumber -eq "9" }).Count

    Assert-Equal $includes.Count 21 "Textual include directive occurrence count"
    Assert-Equal $perFile.Count 5 "Per-source summary row count"
    Assert-Equal $quotedCount 6 "Quoted include count"
    Assert-Equal $angleCount 10 "Angle include count"
    Assert-Equal $macroCount 5 "Macro/unresolved include count"
    Assert-Equal $includeNextCount 1 "include_next count"
    Assert-Equal $conditionalCount 10 "Conditional include count"
    Assert-Equal $resolvedCount 0 "Unresolved evidence boundary"
    Assert-Equal $lineNumberCount 1 "Source line number capture"
    Assert-Equal $manifest.Count 3 "Compact include package manifest row count"

    foreach ($row in $manifest) {
        $path = Join-Path (Join-Path $outputRoot "review-package") $row.RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        $actualHash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
        Assert-Equal $actualHash $row.Sha256 "Manifest hash for $($row.RelativePath)"
        Assert-Equal (Get-Item -LiteralPath $path).Length ([int64]$row.SizeBytes) "Manifest size for $($row.RelativePath)"
    }

    $tamperTarget = Join-Path $sourceRoot $sourcePaths[0].Replace("/", [System.IO.Path]::DirectorySeparatorChar)
    [System.IO.File]::AppendAllText($tamperTarget, "// deliberate fixture mutation" + [System.Environment]::NewLine, $utf8)
    $negativeRejected = $false
    try {
        & $exporter -SourceEvidencePath $evidencePath -SourceRoot $sourceRoot -OutputDirectory $negativeOutput
    }
    catch {
        $negativeRejected = $true
    }
    if (-not $negativeRejected) {
        throw "Exporter accepted source bytes that do not match the P0.24 evidence hashes."
    }

    Write-Host "[PASS] Parsed 21 textual include directives across five synthetic source files."
    Write-Host "[PASS] Verified quoted, angle, macro, include_next and nested-condition context handling."
    Write-Host "[PASS] Independently verified all compact include-package manifest hashes and sizes."
    Write-Host "[PASS] Rejected mutated source bytes against P0.24 evidence hashes."
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}
