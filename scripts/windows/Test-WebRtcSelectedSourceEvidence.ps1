[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

trap {
    Write-Host "[FAIL] $($_.Exception.ToString())"
    Write-Host "[FAIL] Position: $($_.InvocationInfo.PositionMessage)"
    Write-Host "[FAIL] Stack: $($_.ScriptStackTrace)"
    throw
}

$exporter = Join-Path $PSScriptRoot "Export-WebRtcSelectedSourceEvidence.ps1"
$exporterText = Get-Content -LiteralPath $exporter -Raw
if ($exporterText -match '(?im)^\s*Invoke-WebRequest\b') {
    throw "Selected WebRTC source exporter must not fetch source files through direct HTTP."
}
if ($exporterText -notmatch 'Get-PinnedGitSourceFile') {
    throw "Selected WebRTC source exporter must read exact source blobs through PinnedGitSourceEvidence."
}
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) {
    throw "Selected source evidence exporter not found: $exporter"
}

function Assert-Equal {
    param([object]$Actual, [object]$Expected, [string]$Description)
    if ([string]$Actual -cne [string]$Expected) {
        throw "$Description failed. Expected '$Expected', got '$Actual'."
    }
}

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-selected-source-evidence-" + [guid]::NewGuid().ToString("N"))
$sourceRoot = Join-Path $tempRoot "source-root"
$outputRoot = Join-Path $tempRoot "output"
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null

$sourcePaths = @(
    "modules/desktop_capture/cropping_window_capturer_win.cc",
    "modules/desktop_capture/win/dxgi_duplicator_controller.cc",
    "modules/desktop_capture/win/full_screen_win_application_handler.cc",
    "modules/desktop_capture/win/dxgi_desktop_frame.cc",
    "modules/desktop_capture/win/wgc_capture_session.cc"
)
$archiveMembers = @(
    "obj/modules/desktop_capture/desktop_capture/cropping_window_capturer_win.obj",
    "obj/modules/desktop_capture/desktop_capture/dxgi_duplicator_controller.obj",
    "obj/modules/desktop_capture/desktop_capture/full_screen_win_application_handler.obj",
    "obj/modules/desktop_capture/desktop_capture/dxgi_desktop_frame.obj",
    "obj/modules/desktop_capture/desktop_capture/wgc_capture_session.obj"
)
$symbolCounts = @(1, 1, 1, 3, 1)

try {
    $sourceHeader = @"
/*
 * Copyright (c) 2026 The WebRTC project authors. All Rights Reserved.
 * Use of this source code is governed by a BSD-style license
 * that can be found in the LICENSE file. An additional intellectual
 * property rights grant can be found in PATENTS. All project authors
 * may be found in AUTHORS.
 */
int selected_source_fixture() { return 1; }
"@
    for ($index = 0; $index -lt $sourcePaths.Count; $index++) {
        $destination = Join-Path $sourceRoot $sourcePaths[$index].Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
        Set-Content -LiteralPath $destination -Value $sourceHeader -Encoding utf8
    }

    Set-Content -LiteralPath (Join-Path $sourceRoot "LICENSE") -Value @"
Copyright (c) 2011, The WebRTC project authors. All rights reserved.
Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met.
Neither the name of Google nor the names of its contributors may be used.
THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS".
"@ -Encoding utf8
    Set-Content -LiteralPath (Join-Path $sourceRoot "PATENTS") -Value @"
Additional IP Rights Grant (Patents)
Google hereby grants to you a perpetual, worldwide, non-exclusive patent license to use and propagate this implementation.
"@ -Encoding utf8
    Set-Content -LiteralPath (Join-Path $sourceRoot "AUTHORS") -Value @"
# Names should be added to this file with this pattern:
#   Name <email address>
"@ -Encoding utf8

    $crosswalkPath = Join-Path $tempRoot "crosswalk.csv"
    $crosswalkRows = New-Object System.Collections.Generic.List[object]
    for ($index = 0; $index -lt $sourcePaths.Count; $index++) {
        $crosswalkRows.Add([pscustomobject]@{
            ArchiveMember = $archiveMembers[$index]
            SourceCandidateKind = "EXACT_SOURCE_PATH_CANDIDATE"
            ExactSourceEdgeMatchCount = 1
            CandidateSourceInputs = "../" + $sourcePaths[$index]
            MapEvidenceStatus = "MAP_SYMBOL_REFERENCE_UNIQUE_BASENAME"
            MapSymbolReferenceCount = $symbolCounts[$index]
        })
    }
    $crosswalkRows | Export-Csv -LiteralPath $crosswalkPath -NoTypeInformation -Encoding UTF8

    $symbolPath = Join-Path $tempRoot "symbols.csv"
    $symbols = New-Object System.Collections.Generic.List[object]
    $line = 1000
    for ($index = 0; $index -lt $sourcePaths.Count; $index++) {
        for ($number = 0; $number -lt $symbolCounts[$index]; $number++) {
            $line++
            $symbolName = "?SelectedFixture{0}_{1}" -f $index, $number
            $symbols.Add([pscustomobject]@{
                MapLineNumber = $line
                MapSymbol = $symbolName
                MatchKind = "UNIQUE_ARCHIVE_MEMBER_BASENAME"
                MatchedArchiveMember = $archiveMembers[$index]
                SourceCandidateKind = "EXACT_SOURCE_PATH_CANDIDATE"
            })
        }
    }
    $symbols | Export-Csv -LiteralPath $symbolPath -NoTypeInformation -Encoding UTF8

    & $exporter -CrosswalkPath $crosswalkPath -SymbolPath $symbolPath -OutputDirectory $outputRoot -SourceRoot $sourceRoot

    Write-Host "[TEST] Validate the eight evidence records and hashes."
    $evidencePath = Join-Path $outputRoot "webrtc-selected-source-file-evidence.csv"
    $evidence = @(Import-Csv -LiteralPath $evidencePath)
    $sourceRecords = @($evidence | Where-Object { $_.EvidenceType -eq "SELECTED_SOURCE_FILE" })
    $rootReferenceRecords = @($evidence | Where-Object { $_.EvidenceType -ne "SELECTED_SOURCE_FILE" })
    $fixtureBlobRecords = @($evidence | Where-Object { $_.GitBlobVerification -eq "FIXTURE_GIT_BLOB_HASH_CALCULATED" })
    $invalidSha256Records = @($evidence | Where-Object { $_.Sha256 -notmatch "^[0-9a-f]{64}$" })
    $invalidGitBlobRecords = @($evidence | Where-Object { $_.GitBlobSha1 -notmatch "^[0-9a-f]{40}$" })
    Assert-Equal $evidence.Count 8 "Selected source and root-reference evidence row count"
    Assert-Equal $sourceRecords.Count 5 "Selected source-file count"
    Assert-Equal $rootReferenceRecords.Count 3 "Root legal/attribution reference count"
    Assert-Equal $fixtureBlobRecords.Count 8 "Fixture Git blob calculation count"
    Assert-Equal $invalidSha256Records.Count 0 "SHA-256 output shape"
    Assert-Equal $invalidGitBlobRecords.Count 0 "Git blob SHA-1 output shape"

    $dxgiRecords = @($evidence | Where-Object { $_.SourcePath -eq "modules/desktop_capture/win/dxgi_desktop_frame.cc" })
    Assert-Equal $dxgiRecords.Count 1 "DXGI desktop frame source row count"
    $dxgi = $dxgiRecords[0]
    Assert-Equal $dxgi.MapSymbolReferenceCount 3 "Three map symbol rows for DXGI desktop frame source"
    Assert-Equal $dxgi.HeaderClassification "WEBRTC_BSD_STYLE_LICENSE_AND_PATENTS_AUTHORS_REFERENCES" "Source header license classification"

    Write-Host "[TEST] Validate the P0.24 compact manifest entries."
    $reviewDirectory = Join-Path $outputRoot "review-package"
    $manifestPath = Join-Path $reviewDirectory "review-package-sha256.csv"
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        throw "Updated compact review-package manifest was not generated."
    }
    $manifest = @(Import-Csv -LiteralPath $manifestPath)
    Assert-Equal $manifest.Count 2 "P0.24 fixture manifest file count"
    $csvManifestRows = @($manifest | Where-Object { $_.RelativePath -eq "webrtc-selected-source-file-evidence.csv" })
    $summaryManifestRows = @($manifest | Where-Object { $_.RelativePath -eq "webrtc-selected-source-file-evidence-summary.md" })
    Assert-Equal $csvManifestRows.Count 1 "P0.24 fixture CSV manifest row"
    Assert-Equal $summaryManifestRows.Count 1 "P0.24 fixture summary manifest row"
    Write-Host "[TEST] Verify every manifest path, file size and SHA-256."
    foreach ($entry in $manifest) {
        $relativeWindowsPath = ([string]$entry.RelativePath) -replace "/", [string][System.IO.Path]::DirectorySeparatorChar
        $filePath = Join-Path $reviewDirectory $relativeWindowsPath
        if (-not (Test-Path -LiteralPath $filePath -PathType Leaf)) {
            throw "Manifest path is missing from review package: $($entry.RelativePath)"
        }
        $fileInfo = Get-Item -LiteralPath $filePath
        $fileHash = (Get-FileHash -LiteralPath $filePath -Algorithm SHA256).Hash.ToLowerInvariant()
        Assert-Equal $fileInfo.Length $entry.SizeBytes "Review-package size for $($entry.RelativePath)"
        Assert-Equal $fileHash $entry.Sha256 "Review-package SHA-256 for $($entry.RelativePath)"
    }

    Write-Host "[TEST] Verify traversal source paths are rejected."
    $badCrosswalkPath = Join-Path $tempRoot "bad-crosswalk.csv"
    $badRows = New-Object System.Collections.Generic.List[object]
    foreach ($row in $crosswalkRows) {
        $badRows.Add([pscustomobject]@{
            ArchiveMember = $row.ArchiveMember
            SourceCandidateKind = $row.SourceCandidateKind
            ExactSourceEdgeMatchCount = $row.ExactSourceEdgeMatchCount
            CandidateSourceInputs = $row.CandidateSourceInputs
            MapEvidenceStatus = $row.MapEvidenceStatus
            MapSymbolReferenceCount = $row.MapSymbolReferenceCount
        })
    }
    $badRows[0].CandidateSourceInputs = "../../../outside/modules/desktop_capture/cropping_window_capturer_win.cc"
    $badRows | Export-Csv -LiteralPath $badCrosswalkPath -NoTypeInformation -Encoding UTF8
    $rejected = $false
    try {
        & $exporter -CrosswalkPath $badCrosswalkPath -SymbolPath $symbolPath -OutputDirectory (Join-Path $tempRoot "bad-output") -SourceRoot $sourceRoot
    }
    catch {
        $rejected = $true
    }
    if (-not $rejected) {
        throw "Traversal source path was not rejected."
    }

    Write-Host "[PASS] Selected WebRTC source evidence fixture verified five file records and three root references."
    Write-Host "[PASS] SHA-256, Git blob hashing, symbol-count reconciliation and review-package manifest checks passed."
    Write-Host "[PASS] Traversal source path was rejected."
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}
