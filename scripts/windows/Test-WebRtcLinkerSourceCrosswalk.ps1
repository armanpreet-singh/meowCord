[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-WebRtcLinkerSourceCrosswalk.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) {
    throw "Linker/source crosswalk exporter not found: $exporter"
}

function Assert-Equal {
    param([object]$Actual, [object]$Expected, [string]$Description)
    if ([string]$Actual -cne [string]$Expected) {
        throw "$Description failed. Expected '$Expected', got '$Actual'."
    }
}

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-linker-source-crosswalk-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null

try {
    $staticPath = Join-Path $tempRoot "static-crosswalk.csv"
    @(
        [pscustomobject]@{
            ArchiveMember = "obj/pc/foo.obj"
            ArchiveMemberLeaf = "foo.obj"
            LibraryInputPath = "obj/pc/foo.obj"
            ExactSourceEdgeMatchCount = 1
            BasenameSourceCandidateCount = 1
            SourceMatchKind = "EXACT_OBJECT_OUTPUT_PATH"
            CandidateObjectTargets = "obj/pc/foo.obj"
            CandidateSourceInputs = "../pc/foo.cc"
            MappingStatus = "EXACT_LIBRARY_INPUT_AND_SOURCE_PATH_CANDIDATE"
            EvidenceBoundary = "Explicit edge candidate only"
        },
        [pscustomobject]@{
            ArchiveMember = "obj/pc/bar.obj"
            ArchiveMemberLeaf = "bar.obj"
            LibraryInputPath = "obj/pc/bar.obj"
            ExactSourceEdgeMatchCount = 0
            BasenameSourceCandidateCount = 1
            SourceMatchKind = "BASENAME_SOURCE_CANDIDATE"
            CandidateObjectTargets = "obj/pc/bar.obj"
            CandidateSourceInputs = "../pc/bar.cc"
            MappingStatus = "LIBRARY_INPUT_WITH_BASENAME_ONLY_SOURCE_CANDIDATE"
            EvidenceBoundary = "Basename-only edge candidate"
        },
        [pscustomobject]@{
            ArchiveMember = "obj/audio/baz.obj"
            ArchiveMemberLeaf = "baz.obj"
            LibraryInputPath = "obj/audio/baz.obj"
            ExactSourceEdgeMatchCount = 0
            BasenameSourceCandidateCount = 0
            SourceMatchKind = "EXACT_OBJECT_OUTPUT_PATH"
            CandidateObjectTargets = ""
            CandidateSourceInputs = ""
            MappingStatus = "EXACT_LIBRARY_INPUT_NO_SOURCE_EDGE"
            EvidenceBoundary = "No source edge in fixture fragment"
        },
        [pscustomobject]@{
            ArchiveMember = "obj/video/qux.obj"
            ArchiveMemberLeaf = "qux.obj"
            LibraryInputPath = "obj/video/qux.obj"
            ExactSourceEdgeMatchCount = 0
            BasenameSourceCandidateCount = 0
            SourceMatchKind = "EXACT_OBJECT_OUTPUT_PATH"
            CandidateObjectTargets = ""
            CandidateSourceInputs = ""
            MappingStatus = "EXACT_LIBRARY_INPUT_NO_SOURCE_EDGE"
            EvidenceBoundary = "No source edge in fixture fragment"
        }
    ) | Export-Csv -LiteralPath $staticPath -NoTypeInformation -Encoding UTF8

    $archivePath = Join-Path $tempRoot "linker-archive-members.csv"
    @(
        [pscustomobject]@{
            ArchiveMember = "obj/pc/foo.obj"
            MapSymbolReferenceCount = 2
            MapObserved = $true
            EvidenceStatus = "MAP_SYMBOL_REFERENCE_UNIQUE_BASENAME"
            MapSymbols = "?FooA;?FooB"
            MapLineNumbers = "10;11"
        },
        [pscustomobject]@{
            ArchiveMember = "obj/pc/bar.obj"
            MapSymbolReferenceCount = 0
            MapObserved = $false
            EvidenceStatus = "NO_MAP_SYMBOL_REFERENCE"
            MapSymbols = ""
            MapLineNumbers = ""
        },
        [pscustomobject]@{
            ArchiveMember = "obj/audio/baz.obj"
            MapSymbolReferenceCount = 1
            MapObserved = $true
            EvidenceStatus = "MAP_SYMBOL_REFERENCE_UNIQUE_BASENAME"
            MapSymbols = "?Baz"
            MapLineNumbers = "20"
        },
        [pscustomobject]@{
            ArchiveMember = "obj/video/qux.obj"
            MapSymbolReferenceCount = 0
            MapObserved = $false
            EvidenceStatus = "AMBIGUOUS_MAP_BASENAME_REFERENCE"
            MapSymbols = ""
            MapLineNumbers = ""
        }
    ) | Export-Csv -LiteralPath $archivePath -NoTypeInformation -Encoding UTF8

    $symbolsPath = Join-Path $tempRoot "linker-symbol-references.csv"
    @(
        [pscustomobject]@{
            MapLineNumber = 10
            MapAddress = "0001:00000010"
            MapSymbol = "?FooA"
            LibraryReference = "libwebrtc_sys-0123456789abcdef"
            MapObjectReference = "foo.obj"
            ObjectLeaf = "foo.obj"
            MatchKind = "UNIQUE_ARCHIVE_MEMBER_BASENAME"
            MatchedArchiveMember = "obj/pc/foo.obj"
            RawMapLine = "libwebrtc_sys-0123456789abcdef:foo.obj"
        },
        [pscustomobject]@{
            MapLineNumber = 11
            MapAddress = "0001:00000020"
            MapSymbol = "?FooB"
            LibraryReference = "libwebrtc_sys-0123456789abcdef"
            MapObjectReference = "foo.obj"
            ObjectLeaf = "foo.obj"
            MatchKind = "UNIQUE_ARCHIVE_MEMBER_BASENAME"
            MatchedArchiveMember = "obj/pc/foo.obj"
            RawMapLine = "libwebrtc_sys-0123456789abcdef:foo.obj"
        },
        [pscustomobject]@{
            MapLineNumber = 20
            MapAddress = "0001:00000030"
            MapSymbol = "?Baz"
            LibraryReference = "libwebrtc_sys-0123456789abcdef"
            MapObjectReference = "baz.obj"
            ObjectLeaf = "baz.obj"
            MatchKind = "UNIQUE_ARCHIVE_MEMBER_BASENAME"
            MatchedArchiveMember = "obj/audio/baz.obj"
            RawMapLine = "libwebrtc_sys-0123456789abcdef:baz.obj"
        },
        [pscustomobject]@{
            MapLineNumber = 30
            MapAddress = "0001:00000040"
            MapSymbol = "?Qux"
            LibraryReference = "libwebrtc_sys-0123456789abcdef"
            MapObjectReference = "qux.obj"
            ObjectLeaf = "qux.obj"
            MatchKind = "AMBIGUOUS_ARCHIVE_MEMBER_BASENAME"
            MatchedArchiveMember = ""
            RawMapLine = "libwebrtc_sys-0123456789abcdef:qux.obj"
        }
    ) | Export-Csv -LiteralPath $symbolsPath -NoTypeInformation -Encoding UTF8

    $output = Join-Path $tempRoot "out"
    & $exporter -StaticMemberCrosswalkPath $staticPath -LinkerArchiveMembersPath $archivePath -LinkerSymbolReferencesPath $symbolsPath -OutputDirectory $output

    $memberRows = @(Import-Csv -LiteralPath (Join-Path $output "webrtc-linker-map-source-edge-crosswalk.csv"))
    $sourceSymbolRows = @(Import-Csv -LiteralPath (Join-Path $output "webrtc-linker-map-source-edge-symbols.csv"))
    $metrics = Import-Csv -LiteralPath (Join-Path $output "webrtc-linker-map-source-edge-metrics.csv")

    Assert-Equal $memberRows.Count 4 "Joined archive-member row count"
    Assert-Equal $sourceSymbolRows.Count 2 "Symbol rows joined to source candidates"
    Assert-Equal $metrics.ExplicitSourceEdgeCandidates 2 "Explicit source-edge candidate count"
    Assert-Equal $metrics.ExactSourceEdgeCandidates 1 "Exact source-edge candidate count"
    Assert-Equal $metrics.BasenameOnlySourceCandidates 1 "Basename-only source-edge candidate count"
    Assert-Equal $metrics.SourceCandidatesWithBothExactAndBasenameSignals 1 "Exact candidates with an additional basename signal"
    Assert-Equal $metrics.SourceCandidatesWithUniqueMapAttribution 1 "Source candidates with map attribution"
    Assert-Equal $metrics.SourceCandidatesWithoutMapSymbolRows 1 "Source candidates without map rows"
    Assert-Equal $metrics.MapAttributedMembersWithoutCapturedSourceEdge 1 "Map-attributed members without source candidates"
    Assert-Equal $metrics.AmbiguousSymbolRows 1 "Ambiguous map symbol rows"

    $foo = $memberRows | Where-Object { $_.ArchiveMember -eq "obj/pc/foo.obj" }
    Assert-Equal $foo.SourceCandidateKind "EXACT_SOURCE_PATH_CANDIDATE" "Exact source candidate takes precedence over the auxiliary basename count"
    Assert-Equal $foo.BasenameSourceCandidateCount 1 "Retained auxiliary basename candidate count"
    Assert-Equal $foo.CombinedEvidenceStatus "MAP_SYMBOL_ATTRIBUTION_AND_EXACT_SOURCE_PATH_CANDIDATE" "Joined positive candidate classification"
    $bar = $memberRows | Where-Object { $_.ArchiveMember -eq "obj/pc/bar.obj" }
    Assert-Equal $bar.CombinedEvidenceStatus "BASENAME_ONLY_SOURCE_CANDIDATE_NO_MAP_SYMBOL_ROW" "Basename-only source candidate without map row"
    Assert-Equal $bar.SourceCandidateKind "BASENAME_ONLY_SOURCE_CANDIDATE" "Basename-only source candidate classification"
    $baz = $memberRows | Where-Object { $_.ArchiveMember -eq "obj/audio/baz.obj" }
    Assert-Equal $baz.CombinedEvidenceStatus "MAP_SYMBOL_ATTRIBUTION_NO_SOURCE_EDGE_IN_CAPTURED_FRAGMENTS" "Map member without source path"
    $qux = $memberRows | Where-Object { $_.ArchiveMember -eq "obj/video/qux.obj" }
    Assert-Equal $qux.CombinedEvidenceStatus "AMBIGUOUS_MAP_MEMBER_NO_SOURCE_EDGE_IN_CAPTURED_FRAGMENTS" "Ambiguous map member"

    $manifest = Join-Path $output "review-package/review-package-sha256.csv"
    if (-not (Test-Path -LiteralPath $manifest -PathType Leaf)) {
        throw "Review package SHA-256 index was not generated."
    }
    $manifestRows = @(Import-Csv -LiteralPath $manifest)
    if ($manifestRows.Count -lt 4) {
        throw "Review package SHA-256 index omitted expected crosswalk outputs."
    }

    Write-Host "[PASS] WebRTC linker-map to Ninja source-edge crosswalk fixture tests passed."
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
}
