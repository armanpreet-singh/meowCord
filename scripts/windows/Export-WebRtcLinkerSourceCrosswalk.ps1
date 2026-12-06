[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$StaticMemberCrosswalkPath,
    [Parameter(Mandatory = $true)]
    [string]$LinkerArchiveMembersPath,
    [Parameter(Mandatory = $true)]
    [string]$LinkerSymbolReferencesPath,
    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-NormalizedArchivePath {
    param([Parameter(Mandatory = $true)][string]$Path)
    $normalized = $Path.Trim().Trim('"').Replace("\", "/")
    while ($normalized.StartsWith("./", [System.StringComparison]::Ordinal)) {
        $normalized = $normalized.Substring(2)
    }
    return $normalized.ToLowerInvariant()
}

function Get-ArchiveMemberLeaf {
    param([Parameter(Mandatory = $true)][string]$Path)
    $normalized = $Path.Trim().Trim('"').Replace("\", "/")
    $separator = $normalized.LastIndexOf("/")
    if ($separator -ge 0) {
        return $normalized.Substring($separator + 1)
    }
    return $normalized
}

function Assert-CsvColumns {
    param(
        [object[]]$Rows,
        [string[]]$RequiredColumns,
        [string]$Description
    )
    if ($Rows.Count -eq 0) {
        throw "$Description contains no data rows."
    }
    $available = @($Rows[0].PSObject.Properties.Name)
    foreach ($column in $RequiredColumns) {
        if ($column -notin $available) {
            throw "$Description is missing required CSV column '$column'."
        }
    }
}

$StaticMemberCrosswalkPath = [System.IO.Path]::GetFullPath($StaticMemberCrosswalkPath)
$LinkerArchiveMembersPath = [System.IO.Path]::GetFullPath($LinkerArchiveMembersPath)
$LinkerSymbolReferencesPath = [System.IO.Path]::GetFullPath($LinkerSymbolReferencesPath)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

foreach ($requiredFile in @(
    $StaticMemberCrosswalkPath,
    $LinkerArchiveMembersPath,
    $LinkerSymbolReferencesPath
)) {
    if (-not (Test-Path -LiteralPath $requiredFile -PathType Leaf)) {
        throw "Required P0.21/P0.22 crosswalk input does not exist: $requiredFile"
    }
}

$staticCrosswalk = @(Import-Csv -LiteralPath $StaticMemberCrosswalkPath)
$linkerArchiveMembers = @(Import-Csv -LiteralPath $LinkerArchiveMembersPath)
$linkerSymbolReferences = @(Import-Csv -LiteralPath $LinkerSymbolReferencesPath)

Assert-CsvColumns -Rows $staticCrosswalk -RequiredColumns @(
    "ArchiveMember",
    "ArchiveMemberLeaf",
    "LibraryInputPath",
    "ExactSourceEdgeMatchCount",
    "BasenameSourceCandidateCount",
    "SourceMatchKind",
    "CandidateObjectTargets",
    "CandidateSourceInputs",
    "MappingStatus",
    "EvidenceBoundary"
) -Description "P0.21 static-member build-graph crosswalk"

Assert-CsvColumns -Rows $linkerArchiveMembers -RequiredColumns @(
    "ArchiveMember",
    "MapSymbolReferenceCount",
    "MapObserved",
    "EvidenceStatus",
    "MapSymbols",
    "MapLineNumbers"
) -Description "P0.22 linker-map archive-member evidence"

if ($linkerSymbolReferences.Count -gt 0) {
    Assert-CsvColumns -Rows $linkerSymbolReferences -RequiredColumns @(
        "MapLineNumber",
        "MapAddress",
        "MapSymbol",
        "LibraryReference",
        "MapObjectReference",
        "ObjectLeaf",
        "MatchKind",
        "MatchedArchiveMember",
        "RawMapLine"
    ) -Description "P0.22 linker-map symbol references"
}

if ($staticCrosswalk.Count -ne $linkerArchiveMembers.Count) {
    throw "P0.21 crosswalk row count ($($staticCrosswalk.Count)) differs from P0.22 archive-member row count ($($linkerArchiveMembers.Count))."
}

$staticByPath = @{}
foreach ($row in $staticCrosswalk) {
    if ([string]::IsNullOrWhiteSpace([string]$row.ArchiveMember)) {
        throw "P0.21 crosswalk contains an empty ArchiveMember value."
    }
    $key = Get-NormalizedArchivePath -Path ([string]$row.ArchiveMember)
    if ($staticByPath.ContainsKey($key)) {
        throw "P0.21 crosswalk contains duplicate archive-member path '$($row.ArchiveMember)'."
    }
    $staticByPath[$key] = $row
}

$linkerByPath = @{}
foreach ($row in $linkerArchiveMembers) {
    if ([string]::IsNullOrWhiteSpace([string]$row.ArchiveMember)) {
        throw "P0.22 archive-member evidence contains an empty ArchiveMember value."
    }
    $key = Get-NormalizedArchivePath -Path ([string]$row.ArchiveMember)
    if ($linkerByPath.ContainsKey($key)) {
        throw "P0.22 archive-member evidence contains duplicate archive-member path '$($row.ArchiveMember)'."
    }
    if (-not $staticByPath.ContainsKey($key)) {
        throw "P0.22 archive member '$($row.ArchiveMember)' is absent from the P0.21 crosswalk."
    }
    $linkerByPath[$key] = $row
}

foreach ($key in $staticByPath.Keys) {
    if (-not $linkerByPath.ContainsKey($key)) {
        throw "P0.21 archive member '$($staticByPath[$key].ArchiveMember)' has no P0.22 linker-map evidence row."
    }
}

$mappedSymbolRows = 0
$ambiguousSymbolRows = 0
$unknownSymbolRows = 0
foreach ($symbol in $linkerSymbolReferences) {
    switch ([string]$symbol.MatchKind) {
        { $_ -in @("EXACT_ARCHIVE_MEMBER_PATH", "UNIQUE_ARCHIVE_MEMBER_BASENAME") } {
            $mappedSymbolRows++
            if ([string]::IsNullOrWhiteSpace([string]$symbol.MatchedArchiveMember)) {
                throw "Mapped symbol row $($symbol.MapLineNumber) has no MatchedArchiveMember value."
            }
            $key = Get-NormalizedArchivePath -Path ([string]$symbol.MatchedArchiveMember)
            if (-not $staticByPath.ContainsKey($key)) {
                throw "Mapped symbol row $($symbol.MapLineNumber) refers to archive member '$($symbol.MatchedArchiveMember)' outside the P0.21 crosswalk."
            }
        }
        "AMBIGUOUS_ARCHIVE_MEMBER_BASENAME" {
            $ambiguousSymbolRows++
            if (-not [string]::IsNullOrWhiteSpace([string]$symbol.MatchedArchiveMember)) {
                throw "Ambiguous symbol row $($symbol.MapLineNumber) must not claim a single archive member."
            }
        }
        "NOT_IN_P020_ARCHIVE_LIST" {
            $unknownSymbolRows++
        }
        default {
            throw "Unsupported linker-map MatchKind '$($symbol.MatchKind)' at map line $($symbol.MapLineNumber)."
        }
    }
}

$sumMemberSymbolReferences = 0
foreach ($row in $linkerArchiveMembers) {
    $count = 0
    if (-not [int]::TryParse([string]$row.MapSymbolReferenceCount, [ref]$count) -or $count -lt 0) {
        throw "Invalid MapSymbolReferenceCount for '$($row.ArchiveMember)'."
    }
    $sumMemberSymbolReferences += $count
    $observed = ([string]$row.MapObserved -eq "True")
    if ($observed -ne ($count -gt 0)) {
        throw "MapObserved does not agree with MapSymbolReferenceCount for '$($row.ArchiveMember)'."
    }
}
if ($sumMemberSymbolReferences -ne $mappedSymbolRows) {
    throw "Per-member symbol-reference total ($sumMemberSymbolReferences) differs from uniquely matched map rows ($mappedSymbolRows)."
}

$memberOutput = New-Object System.Collections.Generic.List[object]
$sourceSymbolOutput = New-Object System.Collections.Generic.List[object]

$sourceCandidateMembers = 0
$exactSourceEdgeCandidates = 0
$basenameOnlySourceCandidates = 0
$sourceCandidatesWithBothPathSignals = 0
$sourceCandidatesWithMapAttribution = 0
$sourceCandidatesWithAmbiguousMapReference = 0
$sourceCandidatesWithoutMapRows = 0
$mapAttributedMembersWithoutSourceCandidates = 0
$ambiguousMembersWithoutSourceCandidates = 0
$membersWithoutMapOrSourceEvidence = 0
$uniqueMapMembers = 0
$ambiguousMapMembers = 0
$membersWithoutMapRows = 0

foreach ($member in $linkerArchiveMembers) {
    $key = Get-NormalizedArchivePath -Path ([string]$member.ArchiveMember)
    $graph = $staticByPath[$key]
    $mapCount = [int]$member.MapSymbolReferenceCount
    $mapStatus = [string]$member.EvidenceStatus
    $exactSourceCount = [int]$graph.ExactSourceEdgeMatchCount
    $basenameSourceCount = [int]$graph.BasenameSourceCandidateCount
    $hasExactSourceCandidate = ($exactSourceCount -gt 0)
    $hasBasenameSourceCandidate = ($basenameSourceCount -gt 0)
    $hasSourceCandidate = ($hasExactSourceCandidate -or $hasBasenameSourceCandidate)
    if ($hasExactSourceCandidate) {
        $sourceCandidateKind = "EXACT_SOURCE_PATH_CANDIDATE"
        $exactSourceEdgeCandidates++
        if ($hasBasenameSourceCandidate) {
            $sourceCandidatesWithBothPathSignals++
        }
    }
    elseif ($hasBasenameSourceCandidate) {
        $sourceCandidateKind = "BASENAME_ONLY_SOURCE_CANDIDATE"
        $basenameOnlySourceCandidates++
    }
    else {
        $sourceCandidateKind = "NO_SOURCE_PATH_CANDIDATE"
    }
    $hasUniqueMapAttribution = $mapStatus -in @(
        "MAP_SYMBOL_REFERENCE_EXACT_PATH",
        "MAP_SYMBOL_REFERENCE_UNIQUE_BASENAME"
    )
    $hasAmbiguousMapAttribution = ($mapStatus -eq "AMBIGUOUS_MAP_BASENAME_REFERENCE")

    if ($hasUniqueMapAttribution) {
        $uniqueMapMembers++
    }
    elseif ($hasAmbiguousMapAttribution) {
        $ambiguousMapMembers++
    }
    elseif ($mapStatus -eq "NO_MAP_SYMBOL_REFERENCE") {
        $membersWithoutMapRows++
    }
    else {
        throw "Unsupported P0.22 member EvidenceStatus '$mapStatus' for '$($member.ArchiveMember)'."
    }

    if ($hasSourceCandidate) {
        $sourceCandidateMembers++
        if ($hasUniqueMapAttribution) {
            $sourceCandidatesWithMapAttribution++
            if ($sourceCandidateKind -eq "EXACT_SOURCE_PATH_CANDIDATE") {
                $combinedStatus = "MAP_SYMBOL_ATTRIBUTION_AND_EXACT_SOURCE_PATH_CANDIDATE"
            }
            elseif ($sourceCandidateKind -eq "BASENAME_ONLY_SOURCE_CANDIDATE") {
                $combinedStatus = "MAP_SYMBOL_ATTRIBUTION_AND_BASENAME_ONLY_SOURCE_CANDIDATE"
            }
            else {
                throw "Unsupported source candidate kind '$sourceCandidateKind' for '$($member.ArchiveMember)'."
            }
        }
        elseif ($hasAmbiguousMapAttribution) {
            $sourceCandidatesWithAmbiguousMapReference++
            if ($sourceCandidateKind -eq "EXACT_SOURCE_PATH_CANDIDATE") {
                $combinedStatus = "AMBIGUOUS_MAP_MEMBER_AND_EXACT_SOURCE_PATH_CANDIDATE"
            }
            elseif ($sourceCandidateKind -eq "BASENAME_ONLY_SOURCE_CANDIDATE") {
                $combinedStatus = "AMBIGUOUS_MAP_MEMBER_AND_BASENAME_ONLY_SOURCE_CANDIDATE"
            }
            else {
                throw "Unsupported source candidate kind '$sourceCandidateKind' for '$($member.ArchiveMember)'."
            }
        }
        else {
            $sourceCandidatesWithoutMapRows++
            if ($sourceCandidateKind -eq "EXACT_SOURCE_PATH_CANDIDATE") {
                $combinedStatus = "EXACT_SOURCE_PATH_CANDIDATE_NO_MAP_SYMBOL_ROW"
            }
            elseif ($sourceCandidateKind -eq "BASENAME_ONLY_SOURCE_CANDIDATE") {
                $combinedStatus = "BASENAME_ONLY_SOURCE_CANDIDATE_NO_MAP_SYMBOL_ROW"
            }
            else {
                throw "Unsupported source candidate kind '$sourceCandidateKind' for '$($member.ArchiveMember)'."
            }
        }
    }
    elseif ($hasUniqueMapAttribution) {
        $mapAttributedMembersWithoutSourceCandidates++
        $combinedStatus = "MAP_SYMBOL_ATTRIBUTION_NO_SOURCE_EDGE_IN_CAPTURED_FRAGMENTS"
    }
    elseif ($hasAmbiguousMapAttribution) {
        $ambiguousMembersWithoutSourceCandidates++
        $combinedStatus = "AMBIGUOUS_MAP_MEMBER_NO_SOURCE_EDGE_IN_CAPTURED_FRAGMENTS"
    }
    else {
        $membersWithoutMapOrSourceEvidence++
        $combinedStatus = "NO_MAP_SYMBOL_OR_SOURCE_EDGE_EVIDENCE_IN_CAPTURED_FRAGMENTS"
    }

    $memberOutput.Add([pscustomobject]@{
        ArchiveMember = $member.ArchiveMember
        ArchiveMemberLeaf = $graph.ArchiveMemberLeaf
        LibraryInputPath = $graph.LibraryInputPath
        MappingStatus = $graph.MappingStatus
        SourceMatchKind = $graph.SourceMatchKind
        SourceCandidateKind = $sourceCandidateKind
        ExactSourceEdgeMatchCount = $exactSourceCount
        BasenameSourceCandidateCount = $basenameSourceCount
        CandidateObjectTargets = $graph.CandidateObjectTargets
        CandidateSourceInputs = $graph.CandidateSourceInputs
        MapEvidenceStatus = $mapStatus
        MapSymbolReferenceCount = $mapCount
        MapObserved = $member.MapObserved
        MapSymbols = $member.MapSymbols
        MapLineNumbers = $member.MapLineNumbers
        CombinedEvidenceStatus = $combinedStatus
        EvidenceBoundary = "MSVC map symbol attribution and explicit Ninja source-path candidate joined by verified archive-member path; SourceCandidateKind distinguishes exact from basename-only graph evidence. Not proof of compilation, source bytes, upstream revision, complete source closure or licensing."
    })
}

foreach ($symbol in $linkerSymbolReferences) {
    if ($symbol.MatchKind -notin @("EXACT_ARCHIVE_MEMBER_PATH", "UNIQUE_ARCHIVE_MEMBER_BASENAME")) {
        continue
    }
    $key = Get-NormalizedArchivePath -Path ([string]$symbol.MatchedArchiveMember)
    $graph = $staticByPath[$key]
    $sourceCount = [int]$graph.ExactSourceEdgeMatchCount
    $basenameSourceCount = [int]$graph.BasenameSourceCandidateCount
    if ($sourceCount -eq 0 -and $basenameSourceCount -eq 0) {
        continue
    }
    if ($sourceCount -gt 0) {
        $symbolSourceCandidateKind = "EXACT_SOURCE_PATH_CANDIDATE"
    }
    elseif ($basenameSourceCount -gt 0) {
        $symbolSourceCandidateKind = "BASENAME_ONLY_SOURCE_CANDIDATE"
    }
    else {
        throw "Source symbol row $($symbol.MapLineNumber) has no source candidate despite entering the candidate output."
    }
    $sourceSymbolOutput.Add([pscustomobject]@{
        MapLineNumber = $symbol.MapLineNumber
        MapAddress = $symbol.MapAddress
        MapSymbol = $symbol.MapSymbol
        LibraryReference = $symbol.LibraryReference
        MapObjectReference = $symbol.MapObjectReference
        MatchKind = $symbol.MatchKind
        MatchedArchiveMember = $symbol.MatchedArchiveMember
        MappingStatus = $graph.MappingStatus
        SourceCandidateKind = $symbolSourceCandidateKind
        ExactSourceEdgeMatchCount = $sourceCount
        BasenameSourceCandidateCount = $basenameSourceCount
        CandidateObjectTargets = $graph.CandidateObjectTargets
        CandidateSourceInputs = $graph.CandidateSourceInputs
        EvidenceBoundary = "Symbol row is attributed to a unique archive member by P0.22; source path is an explicit P0.21 Ninja edge candidate only. SourceCandidateKind distinguishes exact object-output edges from basename-only candidates."
    })
}

if ($memberOutput.Count -ne $linkerArchiveMembers.Count) {
    throw "Joined member output count ($($memberOutput.Count)) differs from the P0.22 archive-member inventory."
}
if (($exactSourceEdgeCandidates + $basenameOnlySourceCandidates) -ne $sourceCandidateMembers) {
    throw "Exact and basename-only source-edge candidate counts do not reconcile."
}
if ($sourceCandidatesWithBothPathSignals -gt $exactSourceEdgeCandidates) {
    throw "Rows with both exact and basename signals exceed exact source-edge candidates."
}
if (($sourceCandidatesWithMapAttribution + $sourceCandidatesWithAmbiguousMapReference + $sourceCandidatesWithoutMapRows) -ne $sourceCandidateMembers) {
    throw "Source-edge candidate evidence counts do not reconcile."
}
if (($uniqueMapMembers + $ambiguousMapMembers + $membersWithoutMapRows) -ne $linkerArchiveMembers.Count) {
    throw "Linker-map member evidence counts do not reconcile."
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null

$memberOutputPath = Join-Path $OutputDirectory "webrtc-linker-map-source-edge-crosswalk.csv"
$memberOutput | Export-Csv -LiteralPath $memberOutputPath -NoTypeInformation -Encoding UTF8

$sourceSymbolOutputPath = Join-Path $OutputDirectory "webrtc-linker-map-source-edge-symbols.csv"
if ($sourceSymbolOutput.Count -gt 0) {
    $sourceSymbolOutput | Export-Csv -LiteralPath $sourceSymbolOutputPath -NoTypeInformation -Encoding UTF8
}
else {
    Set-Content -LiteralPath $sourceSymbolOutputPath -Value '"MapLineNumber","MapAddress","MapSymbol","LibraryReference","MapObjectReference","MatchKind","MatchedArchiveMember","MappingStatus","SourceCandidateKind","ExactSourceEdgeMatchCount","BasenameSourceCandidateCount","CandidateObjectTargets","CandidateSourceInputs","EvidenceBoundary"' -Encoding UTF8
}

$metricsPath = Join-Path $OutputDirectory "webrtc-linker-map-source-edge-metrics.csv"
[pscustomobject]@{
    ArchiveMemberCount = $memberOutput.Count
    LinkerSymbolReferenceRows = $linkerSymbolReferences.Count
    UniquelyMatchedSymbolRows = $mappedSymbolRows
    AmbiguousSymbolRows = $ambiguousSymbolRows
    UnknownSymbolRows = $unknownSymbolRows
    UniqueMapAttributedMembers = $uniqueMapMembers
    AmbiguousMapMemberRows = $ambiguousMapMembers
    MembersWithoutMapSymbolRows = $membersWithoutMapRows
    ExplicitSourceEdgeCandidates = $sourceCandidateMembers
    ExactSourceEdgeCandidates = $exactSourceEdgeCandidates
    BasenameOnlySourceCandidates = $basenameOnlySourceCandidates
    SourceCandidatesWithBothExactAndBasenameSignals = $sourceCandidatesWithBothPathSignals
    SourceCandidatesWithUniqueMapAttribution = $sourceCandidatesWithMapAttribution
    SourceCandidatesWithAmbiguousMapReference = $sourceCandidatesWithAmbiguousMapReference
    SourceCandidatesWithoutMapSymbolRows = $sourceCandidatesWithoutMapRows
    MapAttributedMembersWithoutCapturedSourceEdge = $mapAttributedMembersWithoutSourceCandidates
    AmbiguousMapMembersWithoutCapturedSourceEdge = $ambiguousMembersWithoutSourceCandidates
    MembersWithoutMapOrSourceEvidence = $membersWithoutMapOrSourceEvidence
    SourceCandidateSymbolRows = $sourceSymbolOutput.Count
} | Export-Csv -LiteralPath $metricsPath -NoTypeInformation -Encoding UTF8

$summaryPath = Join-Path $OutputDirectory "webrtc-linker-map-source-edge-summary.md"
$summaryLines = @(
    "# WebRTC Linker-Map to Ninja Source-Edge Crosswalk",
    "",
    "- P0.21 archive-member rows: $($staticCrosswalk.Count)",
    "- P0.22 linker-map archive-member rows: $($linkerArchiveMembers.Count)",
    "- Parsed WebRTC map symbol rows: $($linkerSymbolReferences.Count)",
    "- Symbol rows uniquely mapped to a P0.20 archive member: $mappedSymbolRows",
    "- Ambiguous symbol rows retained without forcing a member: $ambiguousSymbolRows",
    "- Symbol rows with object names absent from P0.20: $unknownSymbolRows",
    "- Archive members with unique map symbol attribution: $uniqueMapMembers",
    "- Archive-member rows affected by ambiguous map basenames: $ambiguousMapMembers",
    "- Archive members with no map symbol row: $membersWithoutMapRows",
    "- Explicit desktop_capture source-edge candidates: $sourceCandidateMembers",
    "- Exact source-path candidates: $exactSourceEdgeCandidates",
    "- Basename-only source-path candidates: $basenameOnlySourceCandidates",
    "- Exact candidates also carrying a basename-candidate signal (non-exclusive): $sourceCandidatesWithBothPathSignals",
    "- Source candidates with unique map symbol attribution: $sourceCandidatesWithMapAttribution",
    "- Source candidates with ambiguous map references: $sourceCandidatesWithAmbiguousMapReference",
    "- Source candidates without a map symbol row: $sourceCandidatesWithoutMapRows",
    "- Map-attributed archive members without a source edge in the captured graph fragments: $mapAttributedMembersWithoutSourceCandidates",
    "- Ambiguous map-member rows without a source edge candidate: $ambiguousMembersWithoutSourceCandidates",
    "- Members with neither map attribution nor a captured source edge: $membersWithoutMapOrSourceEvidence",
    "- Map symbol rows joined to explicit source-path candidates: $($sourceSymbolOutput.Count)",
    "",
    "## Interpretation",
    "",
    "A P0.22 row is positive evidence that a map-exposed public/static symbol is attributed to an object from the native WebRTC sys archive. The map exposes basenames, so only unique-basename matches are assigned to one P0.20 archive member. Ambiguous duplicate basenames remain unresolved.",
    "",
    "A P0.21 source path is an explicit input on a captured desktop_capture.ninja object-output edge. The joined row records a source-path candidate for that archive member; it does not prove the file was compiled in this application build, identify its source bytes or upstream revision, or establish complete source closure.",
    "",
    "A member without a map symbol row is not proven absent from the final link. A member without a source edge in the captured graph fragments is not proven to have no source. These are bounded observations from separate records, not exhaustive negative evidence.",
    "",
    "The crosswalk does not resolve license obligations, notice completeness, compatibility or redistribution approval."
)
Set-Content -LiteralPath $summaryPath -Value $summaryLines -Encoding UTF8

$reviewDirectory = Join-Path $OutputDirectory "review-package"
New-Item -ItemType Directory -Path $reviewDirectory -Force | Out-Null
foreach ($file in @(
    @{ Source = $memberOutputPath; Name = "webrtc-linker-map-source-edge-crosswalk.csv" },
    @{ Source = $sourceSymbolOutputPath; Name = "webrtc-linker-map-source-edge-symbols.csv" },
    @{ Source = $metricsPath; Name = "webrtc-linker-map-source-edge-metrics.csv" },
    @{ Source = $summaryPath; Name = "webrtc-linker-map-source-edge-summary.md" }
)) {
    Copy-Item -LiteralPath $file.Source -Destination (Join-Path $reviewDirectory $file.Name) -Force
}

$hashManifestPath = Join-Path $reviewDirectory "review-package-sha256.csv"
$hashRecords = New-Object System.Collections.Generic.List[object]
$reviewFiles = @(
    Get-ChildItem -LiteralPath $reviewDirectory -File -Recurse |
        Where-Object { $_.FullName -ne $hashManifestPath } |
        Sort-Object FullName
)
foreach ($file in $reviewFiles) {
    $relativePath = $file.FullName.Substring($reviewDirectory.Length).TrimStart([char]'\')
    $hashRecords.Add([pscustomobject]@{
        RelativePath = $relativePath.Replace("\", "/")
        SizeBytes = [int64]$file.Length
        Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    })
}
$hashRecords | Export-Csv -LiteralPath $hashManifestPath -NoTypeInformation -Encoding UTF8

Write-Host "[PASS] Joined $($memberOutput.Count) linker-map archive-member rows to the P0.21 source-edge crosswalk."
Write-Host "[PASS] Recorded $sourceCandidateMembers explicit source-edge candidates."
Write-Host "[PASS] Joined $($sourceSymbolOutput.Count) symbol rows to unique archive members with explicit source-path candidates."
Write-Host "[INFO] $ambiguousSymbolRows ambiguous symbol rows remain unresolved; $sourceCandidatesWithoutMapRows source candidates have no map symbol row."
Write-Host "[PASS] Refreshed SHA-256 manifest for $($hashRecords.Count) compact review-package files."
