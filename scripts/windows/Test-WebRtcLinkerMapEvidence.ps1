[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-WebRtcLinkerMapEvidence.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) {
    throw "Linker-map evidence exporter not found: $exporter"
}

function Assert-Equal {
    param([object]$Actual, [object]$Expected, [string]$Description)
    if ([string]$Actual -cne [string]$Expected) {
        throw "$Description failed. Expected '$Expected', got '$Actual'."
    }
}

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-linker-map-smoke-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null

try {
    $membersPath = Join-Path $tempRoot "webrtc-static-library-members.txt"
    @(
        "obj/modules/example/foo.obj",
        "obj/modules/example/bar.obj",
        "obj/one/baz.obj",
        "obj/two/baz.obj"
    ) | Set-Content -LiteralPath $membersPath -Encoding UTF8

    $staticInfoPath = Join-Path $tempRoot "webrtc-static-library-info.csv"
    [pscustomobject]@{
        ReleaseTag = "fixture"
        AssetName = "fixture.zip"
        SizeBytes = 1234
        Sha256 = ("a" * 64)
        ArchiveMemberCount = 4
    } | Export-Csv -LiteralPath $staticInfoPath -NoTypeInformation -Encoding UTF8

    $mapPath = Join-Path $tempRoot "fixture.map"
    @(
        "Fixture.exe Timestamp is 00000000 Preferred load address is 0000000140000000",
        " Start         Length     Name                   Class",
        " 0001:00000000 00000020H .text                   CODE",
        " Address         Publics by Value              Rva+Base             Lib:Object",
        " 0001:00000000   ?foo@@YAXXZ                   0000000140001000     libwebrtc_sys-0123456789abcdef:obj/modules/example/foo.obj",
        " 0001:00000010   ?bar@@YAXXZ                   0000000140001010     libwebrtc_sys-0123456789abcdef:bar.obj",
        " Static symbols",
        " 0001:00000018   ?baz@@YAXXZ                   0000000140001018     libwebrtc_sys-0123456789abcdef:baz.obj",
        " 0001:0000001C   ?other@@YAXXZ                  000000014000101C     otherlib:other.obj"
    ) | Set-Content -LiteralPath $mapPath -Encoding UTF8

    $linkLogPath = Join-Path $tempRoot "linker.log"
    @(
        "Compiling meowcord-livekit-windows-poc v0.1.0",
        "Finished `release` profile [optimized] target(s) in 35.52s"
    ) | Set-Content -LiteralPath $linkLogPath -Encoding UTF8

    $executablePath = Join-Path $tempRoot "fixture.exe"
    [System.IO.File]::WriteAllText($executablePath, "fixture executable")

    $outputDirectory = Join-Path $tempRoot "out"
    & $exporter -LinkerMapPath $mapPath -LinkerLogPath $linkLogPath -ArchiveMembersPath $membersPath -StaticLibraryInfoPath $staticInfoPath -ExecutablePath $executablePath -OutputDirectory $outputDirectory

    $archiveCsv = Join-Path $outputDirectory "webrtc-linker-map-archive-members.csv"
    $referenceCsv = Join-Path $outputDirectory "webrtc-linker-map-symbol-references.csv"
    $unresolvedCsv = Join-Path $outputDirectory "webrtc-linker-map-unresolved-references.csv"
    foreach ($path in @($archiveCsv, $referenceCsv, $unresolvedCsv)) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            throw "Expected linker-map output is missing: $path"
        }
    }

    $archiveRows = @(Import-Csv -LiteralPath $archiveCsv)
    $referenceRows = @(Import-Csv -LiteralPath $referenceCsv)
    $unresolvedRows = @(Import-Csv -LiteralPath $unresolvedCsv)
    Assert-Equal $archiveRows.Count 4 "Archive evidence row count"
    Assert-Equal $referenceRows.Count 3 "WebRTC map reference row count"
    Assert-Equal $unresolvedRows.Count 1 "Unresolved map reference row count"

    $foo = $archiveRows | Where-Object { $_.ArchiveMember -eq "obj/modules/example/foo.obj" }
    Assert-Equal $foo.EvidenceStatus "MAP_SYMBOL_REFERENCE_EXACT_PATH" "Exact path match"
    Assert-Equal $foo.MapObserved "True" "Exact path map observed flag"

    $bar = $archiveRows | Where-Object { $_.ArchiveMember -eq "obj/modules/example/bar.obj" }
    Assert-Equal $bar.EvidenceStatus "MAP_SYMBOL_REFERENCE_UNIQUE_BASENAME" "Unique basename match"

    $bazOne = $archiveRows | Where-Object { $_.ArchiveMember -eq "obj/one/baz.obj" }
    $bazTwo = $archiveRows | Where-Object { $_.ArchiveMember -eq "obj/two/baz.obj" }
    Assert-Equal $bazOne.EvidenceStatus "AMBIGUOUS_MAP_BASENAME_REFERENCE" "First duplicate basename"
    Assert-Equal $bazTwo.EvidenceStatus "AMBIGUOUS_MAP_BASENAME_REFERENCE" "Second duplicate basename"

    if (-not (Test-Path -LiteralPath (Join-Path $outputDirectory "review-package/review-package-sha256.csv") -PathType Leaf)) {
        throw "Review package SHA-256 index was not generated."
    }

    # An empty WebRTC map attribution is a valid evidence outcome, not a parser
    # crash. Verify that zero rows and the raw map diagnostics are still exported.
    $noMatchMapPath = Join-Path $tempRoot "no-webrtc-attribution.map"
    @(
        "Fixture.exe Timestamp is 00000000 Preferred load address is 0000000140000000",
        " Address         Publics by Value              Rva+Base             Lib:Object",
        " 0001:00000000   ?other@@YAXXZ                  0000000140001000     other.lib:other.obj"
    ) | Set-Content -LiteralPath $noMatchMapPath -Encoding UTF8
    $noMatchOutput = Join-Path $tempRoot "no-match-out"
    & $exporter -LinkerMapPath $noMatchMapPath -LinkerLogPath $linkLogPath -ArchiveMembersPath $membersPath -StaticLibraryInfoPath $staticInfoPath -ExecutablePath $executablePath -OutputDirectory $noMatchOutput

    $noMatchRows = @(Import-Csv -LiteralPath (Join-Path $noMatchOutput "webrtc-linker-map-symbol-references.csv"))
    Assert-Equal $noMatchRows.Count 0 "Zero-observation map reference row count"
    $noMatchInfo = Import-Csv -LiteralPath (Join-Path $noMatchOutput "webrtc-linker-map-info.csv")
    Assert-Equal $noMatchInfo.MapSymbolReferenceRows 0 "Zero-observation map info count"
    $noMatchSummary = Get-Content -LiteralPath (Join-Path $noMatchOutput "webrtc-linker-map-summary.md") -Raw
    if ($noMatchSummary -notmatch "NO MAP ATTRIBUTION OBSERVED") {
        throw "Zero-observation map summary did not state the evidence limitation."
    }
    if (-not (Test-Path -LiteralPath (Join-Path $noMatchOutput "review-package/linker-map/meowcord-livekit-windows-poc.map") -PathType Leaf)) {
        throw "Raw zero-observation map was not retained in the review package."
    }

    Write-Host "[PASS] WebRTC linker-map parser fixture tests passed."
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}
