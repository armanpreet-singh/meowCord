[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$SourceDirectory,
    [Parameter(Mandatory = $true)]
    [string]$ArchiveManifestPath,
    [Parameter(Mandatory = $true)]
    [string]$StaticLibraryInfoPath,
    [Parameter(Mandatory = $true)]
    [string]$StaticLibraryMembersPath,
    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-LeafName {
    param([string]$Path)
    $normalized = $Path.Trim().Trim('"').Replace("\", "/")
    return [System.IO.Path]::GetFileName($normalized)
}

function Get-NormalizedNinjaPath {
    param([string]$Path)
    $normalized = $Path.Trim().Trim('"').Replace("\", "/")
    while ($normalized.StartsWith("./", [System.StringComparison]::Ordinal)) {
        $normalized = $normalized.Substring(2)
    }
    return $normalized.ToLowerInvariant()
}

function ConvertFrom-NinjaTokenList {
    param([string]$Text)

    $tokens = New-Object System.Collections.Generic.List[string]
    $builder = New-Object System.Text.StringBuilder
    $escaped = $false

    foreach ($character in $Text.ToCharArray()) {
        if ($escaped) {
            [void]$builder.Append($character)
            $escaped = $false
            continue
        }

        if ($character -eq [char]'$') {
            $escaped = $true
            continue
        }

        if ([char]::IsWhiteSpace($character)) {
            if ($builder.Length -gt 0) {
                $tokens.Add($builder.ToString())
                [void]$builder.Clear()
            }
            continue
        }

        [void]$builder.Append($character)
    }

    if ($escaped) {
        [void]$builder.Append('$')
    }
    if ($builder.Length -gt 0) {
        $tokens.Add($builder.ToString())
    }

    return @($tokens.ToArray())
}

function Get-NinjaBuildEdges {
    param(
        [string]$Path,
        [string]$BuildGraph
    )

    $physicalLines = @(Get-Content -LiteralPath $Path)
    $edges = New-Object System.Collections.Generic.List[object]
    $lineIndex = 0

    while ($lineIndex -lt $physicalLines.Count) {
        $startLine = $lineIndex + 1
        $logicalLine = [string]$physicalLines[$lineIndex]

        while ($logicalLine.EndsWith('$', [System.StringComparison]::Ordinal) -and
            ($lineIndex + 1) -lt $physicalLines.Count) {
            $logicalLine = $logicalLine.Substring(0, $logicalLine.Length - 1) + " " +
                ([string]$physicalLines[$lineIndex + 1]).Trim()
            $lineIndex++
        }

        $lineIndex++
        if ($logicalLine -notmatch '^\s*build\s+') {
            continue
        }

        if ($logicalLine -notmatch '^\s*build\s+(?<outputs>.+?):\s*(?<rule>\S+)(?:\s+(?<inputs>.*))?$') {
            throw "Could not parse Ninja build edge at $BuildGraph line $startLine."
        }

        $outputs = @(ConvertFrom-NinjaTokenList -Text $matches["outputs"])
        $allInputs = @(ConvertFrom-NinjaTokenList -Text ([string]$matches["inputs"]))
        $separatorIndex = -1

        for ($tokenIndex = 0; $tokenIndex -lt $allInputs.Count; $tokenIndex++) {
            if ($allInputs[$tokenIndex] -in @("|", "||", "|@")) {
                $separatorIndex = $tokenIndex
                break
            }
        }

        $explicitInputs = $allInputs
        if ($separatorIndex -ge 0) {
            if ($separatorIndex -eq 0) {
                $explicitInputs = @()
            }
            else {
                $explicitInputs = @($allInputs[0..($separatorIndex - 1)])
            }
        }

        if ($outputs.Count -eq 0 -or [string]::IsNullOrWhiteSpace([string]$matches["rule"])) {
            throw "Ninja build edge at $BuildGraph line $startLine has no output or rule."
        }

        $edges.Add([pscustomobject]@{
            BuildGraph = $BuildGraph
            LineNumber = $startLine
            Outputs = @($outputs)
            Rule = [string]$matches["rule"]
            ExplicitInputs = @($explicitInputs)
        })
    }

    return @($edges.ToArray())
}

function Test-SourcePath {
    param([string]$Path)
    return $Path -match '(?i)\.(c|cc|cpp|cxx|m|mm|s)$'
}

$SourceDirectory = [System.IO.Path]::GetFullPath($SourceDirectory)
$ArchiveManifestPath = [System.IO.Path]::GetFullPath($ArchiveManifestPath)
$StaticLibraryInfoPath = [System.IO.Path]::GetFullPath($StaticLibraryInfoPath)
$StaticLibraryMembersPath = [System.IO.Path]::GetFullPath($StaticLibraryMembersPath)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

if (-not (Test-Path -LiteralPath $SourceDirectory -PathType Container)) {
    throw "Verified WebRTC source directory does not exist: $SourceDirectory"
}
foreach ($requiredFile in @($ArchiveManifestPath, $StaticLibraryInfoPath, $StaticLibraryMembersPath)) {
    if (-not (Test-Path -LiteralPath $requiredFile -PathType Leaf)) {
        throw "Required P0.19/P0.20 evidence file does not exist: $requiredFile"
    }
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null

$manifestRecords = @(Import-Csv -LiteralPath $ArchiveManifestPath)
if ($manifestRecords.Count -eq 0) {
    throw "The P0.19 archive member manifest is empty."
}
$libraryInfoRows = @(Import-Csv -LiteralPath $StaticLibraryInfoPath)
if ($libraryInfoRows.Count -ne 1) {
    throw "Expected exactly one P0.20 static-library metadata row."
}
$libraryInfoRow = $libraryInfoRows[0]
$releaseTag = [string]$libraryInfoRow.ReleaseTag
$assetName = [string]$libraryInfoRow.AssetName
$archiveSha256 = ([string]$libraryInfoRow.ArchiveSha256).ToLowerInvariant()
$librarySize = [int64]$libraryInfoRow.SizeBytes
$librarySha256 = ([string]$libraryInfoRow.Sha256).ToLowerInvariant()

$manifestLibraryRows = @($manifestRecords | Where-Object { $_.TargetRelativePath -eq "lib/webrtc.lib" })
if ($manifestLibraryRows.Count -ne 1) {
    throw "The P0.19 archive manifest does not contain exactly one lib/webrtc.lib member."
}
if ([int64]$manifestLibraryRows[0].MemberSizeBytes -ne $librarySize -or
    ([string]$manifestLibraryRows[0].MemberSha256).ToLowerInvariant() -ne $librarySha256) {
    throw "P0.20 static-library size or SHA-256 does not reconcile with the P0.19 manifest."
}

$verifiedMetadata = @("webrtc.ninja", "desktop_capture.ninja", "args.gn", "LICENSE.md")
foreach ($relativePath in $verifiedMetadata) {
    $manifestRows = @($manifestRecords | Where-Object { $_.TargetRelativePath -eq $relativePath })
    if ($manifestRows.Count -ne 1) {
        throw "The P0.19 manifest does not contain exactly one '$relativePath' record."
    }

    $inputPath = Join-Path $SourceDirectory $relativePath
    if (-not (Test-Path -LiteralPath $inputPath -PathType Leaf)) {
        throw "A version-pinned WebRTC build metadata file is missing: $relativePath"
    }

    $fileInfo = Get-Item -LiteralPath $inputPath
    $actualHash = (Get-FileHash -LiteralPath $inputPath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ([int64]$fileInfo.Length -ne [int64]$manifestRows[0].MemberSizeBytes -or
        $actualHash -ne ([string]$manifestRows[0].MemberSha256).ToLowerInvariant()) {
        throw "WebRTC build metadata does not match the verified P0.19 archive manifest: $relativePath"
    }
}

$archiveMembers = New-Object System.Collections.Generic.List[object]
$listingLines = @(Get-Content -LiteralPath $StaticLibraryMembersPath)
foreach ($line in $listingLines) {
    $memberText = $line.Trim().Trim('"')
    if ([string]::IsNullOrWhiteSpace($memberText)) {
        continue
    }
    if ($memberText.StartsWith("(") -and $memberText.EndsWith(")")) {
        $memberText = $memberText.Substring(1, $memberText.Length - 2).Trim()
    }
    if ($memberText.EndsWith(".obj", [System.StringComparison]::OrdinalIgnoreCase)) {
        $archiveMembers.Add([pscustomobject]@{
            ArchiveMemberIndex = $archiveMembers.Count + 1
            ArchiveMember = $memberText
            ArchiveMemberLeaf = Get-LeafName -Path $memberText
            NormalizedPath = Get-NormalizedNinjaPath -Path $memberText
        })
    }
}
if ($archiveMembers.Count -eq 0) {
    throw "No .obj archive members were parsed from the validated P0.20 LIB.exe /LIST output."
}
if ($libraryInfoRow.PSObject.Properties.Name -contains "ArchiveMemberCount" -and
    -not [string]::IsNullOrWhiteSpace([string]$libraryInfoRow.ArchiveMemberCount)) {
    $expectedMemberCount = [int]$libraryInfoRow.ArchiveMemberCount
    if ($expectedMemberCount -ne $archiveMembers.Count) {
        throw "Parsed LIB member count ($($archiveMembers.Count)) differs from P0.20 metadata count ($expectedMemberCount)."
    }
}

# The archive contains GN/Ninja edge fragments, not self-contained build files.
# They omit rule declarations (including "alink"), so invoking ninja -f fails
# before query tools can inspect the edges. Parse only verified explicit build
# edges; do not add guessed rules, expand compiler commands, or build objects.
$webrtcGraphPath = Join-Path $SourceDirectory "webrtc.ninja"
$desktopCaptureGraphPath = Join-Path $SourceDirectory "desktop_capture.ninja"
$webrtcEdges = @(Get-NinjaBuildEdges -Path $webrtcGraphPath -BuildGraph "webrtc.ninja")
$desktopCaptureEdges = @(Get-NinjaBuildEdges -Path $desktopCaptureGraphPath -BuildGraph "desktop_capture.ninja")

$webrtcLibraryEdges = @($webrtcEdges | Where-Object { $_.Outputs -contains "obj/webrtc.lib" })
if ($webrtcLibraryEdges.Count -ne 1) {
    throw "Expected exactly one obj/webrtc.lib archive edge in the verified webrtc.ninja fragment."
}
$webrtcLibraryEdge = $webrtcLibraryEdges[0]
$archiveObjectInputs = @(
    $webrtcLibraryEdge.ExplicitInputs |
        Where-Object { $_.EndsWith(".obj", [System.StringComparison]::OrdinalIgnoreCase) }
)
if ($archiveObjectInputs.Count -eq 0) {
    throw "The verified obj/webrtc.lib Ninja edge exposes no explicit .obj inputs."
}

$archiveInputByPath = @{}
$archiveInputRecords = New-Object System.Collections.Generic.List[object]
foreach ($objectPath in $archiveObjectInputs) {
    $normalizedPath = Get-NormalizedNinjaPath -Path $objectPath
    if ($archiveInputByPath.ContainsKey($normalizedPath)) {
        throw "The obj/webrtc.lib Ninja edge contains a duplicate normalized object input: $objectPath"
    }
    $archiveInputByPath[$normalizedPath] = $objectPath
    $archiveInputRecords.Add([pscustomobject]@{
        BuildGraph = "webrtc.ninja"
        ArchiveTarget = "obj/webrtc.lib"
        ArchiveRule = $webrtcLibraryEdge.Rule
        ArchiveEdgeLine = $webrtcLibraryEdge.LineNumber
        ObjectInput = $objectPath
        ObjectInputLeaf = Get-LeafName -Path $objectPath
    })
}

$desktopObjectRecords = New-Object System.Collections.Generic.List[object]
$desktopCaptureArchiveInputs = New-Object System.Collections.Generic.List[object]
foreach ($edge in $desktopCaptureEdges) {
    foreach ($objectPath in @($edge.ExplicitInputs | Where-Object {
        $_.EndsWith(".obj", [System.StringComparison]::OrdinalIgnoreCase)
    })) {
        $desktopCaptureArchiveInputs.Add($objectPath)
    }

    $objectOutputs = @($edge.Outputs | Where-Object {
        $_.EndsWith(".obj", [System.StringComparison]::OrdinalIgnoreCase)
    })
    foreach ($objectOutput in $objectOutputs) {
        $sourceInputs = @($edge.ExplicitInputs | Where-Object { Test-SourcePath -Path $_ })
        $desktopObjectRecords.Add([pscustomobject]@{
            BuildGraph = "desktop_capture.ninja"
            EdgeLine = $edge.LineNumber
            Target = $objectOutput
            TargetLeaf = Get-LeafName -Path $objectOutput
            Rule = $edge.Rule
            SourceInputCount = $sourceInputs.Count
            SourceInputs = $sourceInputs -join ";"
            SourceEvidence = if ($sourceInputs.Count -gt 0) {
                "EXPLICIT_NINJA_BUILD_EDGE_SOURCE_PATH_CANDIDATE"
            }
            else {
                "NO_EXPLICIT_SOURCE_PATH"
            }
        })
    }
}

$desktopSourcesByPath = @{}
$desktopSourcesByLeaf = @{}
foreach ($record in $desktopObjectRecords) {
    $normalizedPath = Get-NormalizedNinjaPath -Path $record.Target
    if (-not $desktopSourcesByPath.ContainsKey($normalizedPath)) {
        $desktopSourcesByPath[$normalizedPath] = New-Object System.Collections.Generic.List[object]
    }
    $desktopSourcesByPath[$normalizedPath].Add($record)

    $leafKey = $record.TargetLeaf.ToLowerInvariant()
    if (-not $desktopSourcesByLeaf.ContainsKey($leafKey)) {
        $desktopSourcesByLeaf[$leafKey] = New-Object System.Collections.Generic.List[object]
    }
    $desktopSourcesByLeaf[$leafKey].Add($record)
}

if ($archiveObjectInputs.Count -ne $archiveMembers.Count) {
    throw "webrtc.ninja exposes $($archiveObjectInputs.Count) explicit .obj archive inputs, but LIB.exe lists $($archiveMembers.Count) members."
}
if ($archiveInputByPath.Count -ne $archiveMembers.Count) {
    throw "The webrtc.ninja archive input set is not unique and complete for the LIB.exe member count."
}

$crosswalk = New-Object System.Collections.Generic.List[object]
foreach ($member in $archiveMembers) {
    $libraryInputMatch = $archiveInputByPath.ContainsKey($member.NormalizedPath)
    $exactSourceMatches = @()
    $basenameSourceMatches = @()

    if ($desktopSourcesByPath.ContainsKey($member.NormalizedPath)) {
        $exactSourceMatches = @($desktopSourcesByPath[$member.NormalizedPath].ToArray())
    }
    $leafKey = $member.ArchiveMemberLeaf.ToLowerInvariant()
    if ($desktopSourcesByLeaf.ContainsKey($leafKey)) {
        $basenameSourceMatches = @($desktopSourcesByLeaf[$leafKey].ToArray())
    }

    $sourceMatches = $exactSourceMatches
    $sourceMatchKind = "EXACT_OBJECT_OUTPUT_PATH"
    if ($sourceMatches.Count -eq 0 -and $basenameSourceMatches.Count -gt 0) {
        $sourceMatches = $basenameSourceMatches
        $sourceMatchKind = "BASENAME_ONLY_CANDIDATE"
    }

    $sourcePaths = @(
        $sourceMatches |
            ForEach-Object { $_.SourceInputs -split ";" } |
            Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
            Sort-Object -Unique
    )
    $candidateTargets = @($sourceMatches | ForEach-Object { $_.Target } | Sort-Object -Unique)

    if (-not $libraryInputMatch) {
        $mappingStatus = "NO_EXACT_LIBRARY_INPUT_MATCH"
    }
    elseif ($exactSourceMatches.Count -eq 1 -and $sourcePaths.Count -gt 0) {
        $mappingStatus = "EXACT_LIBRARY_INPUT_AND_SOURCE_PATH_CANDIDATE"
    }
    elseif ($exactSourceMatches.Count -gt 1) {
        $mappingStatus = "AMBIGUOUS_EXACT_SOURCE_EDGE_MATCH"
    }
    elseif ($basenameSourceMatches.Count -gt 1) {
        $mappingStatus = "AMBIGUOUS_BASENAME_SOURCE_CANDIDATE"
    }
    elseif ($basenameSourceMatches.Count -eq 1) {
        $mappingStatus = "LIBRARY_INPUT_WITH_BASENAME_ONLY_SOURCE_CANDIDATE"
    }
    else {
        $mappingStatus = "EXACT_LIBRARY_INPUT_NO_SOURCE_EDGE"
    }

    $crosswalk.Add([pscustomobject]@{
        ArchiveMemberIndex = $member.ArchiveMemberIndex
        ArchiveMember = $member.ArchiveMember
        ArchiveMemberLeaf = $member.ArchiveMemberLeaf
        ExactLibraryInputMatch = $libraryInputMatch
        LibraryInputPath = if ($libraryInputMatch) { $archiveInputByPath[$member.NormalizedPath] } else { "" }
        ExactSourceEdgeMatchCount = $exactSourceMatches.Count
        BasenameSourceCandidateCount = $basenameSourceMatches.Count
        SourceMatchKind = $sourceMatchKind
        CandidateObjectTargets = $candidateTargets -join ";"
        CandidateSourceInputs = $sourcePaths -join ";"
        MappingStatus = $mappingStatus
        EvidenceBoundary = "Explicit Ninja edge path candidate only; object compilation, source bytes, upstream revision and license scope are not proven."
    })
}

$targetsCsvPath = Join-Path $OutputDirectory "webrtc-ninja-object-targets.csv"
$desktopObjectRecords |
    Sort-Object BuildGraph, Target |
    Export-Csv -LiteralPath $targetsCsvPath -NoTypeInformation -Encoding UTF8

$archiveInputsCsvPath = Join-Path $OutputDirectory "webrtc-ninja-archive-object-inputs.csv"
$archiveInputRecords |
    Sort-Object ObjectInput |
    Export-Csv -LiteralPath $archiveInputsCsvPath -NoTypeInformation -Encoding UTF8

$sourceEdgesCsvPath = Join-Path $OutputDirectory "webrtc-ninja-object-source-edges.csv"
$desktopObjectRecords |
    Sort-Object BuildGraph, Target |
    Export-Csv -LiteralPath $sourceEdgesCsvPath -NoTypeInformation -Encoding UTF8

$crosswalkCsvPath = Join-Path $OutputDirectory "webrtc-static-member-buildgraph-crosswalk.csv"
$crosswalk |
    Export-Csv -LiteralPath $crosswalkCsvPath -NoTypeInformation -Encoding UTF8

$sourceEdgeCount = @($desktopObjectRecords | Where-Object { $_.SourceInputCount -gt 0 }).Count
$graphSummary = @(
    [pscustomobject]@{
        BuildGraph = "webrtc.ninja"
        BuildEdgeCount = $webrtcEdges.Count
        ArchiveObjectInputCount = $archiveObjectInputs.Count
        ObjectBuildOutputCount = 0
        ObjectBuildOutputsWithSourceInputs = 0
        GraphSha256 = (Get-FileHash -LiteralPath $webrtcGraphPath -Algorithm SHA256).Hash.ToLowerInvariant()
        ParserScope = "Explicit build-edge inputs only; no rule expansion"
    },
    [pscustomobject]@{
        BuildGraph = "desktop_capture.ninja"
        BuildEdgeCount = $desktopCaptureEdges.Count
        ArchiveObjectInputCount = $desktopCaptureArchiveInputs.Count
        ObjectBuildOutputCount = $desktopObjectRecords.Count
        ObjectBuildOutputsWithSourceInputs = $sourceEdgeCount
        GraphSha256 = (Get-FileHash -LiteralPath $desktopCaptureGraphPath -Algorithm SHA256).Hash.ToLowerInvariant()
        ParserScope = "Explicit build-edge inputs only; no rule expansion"
    }
)
$graphSummaryCsvPath = Join-Path $OutputDirectory "webrtc-ninja-graph-summary.csv"
$graphSummary |
    Export-Csv -LiteralPath $graphSummaryCsvPath -NoTypeInformation -Encoding UTF8

$exactSourceMatches = @($crosswalk | Where-Object {
    $_.MappingStatus -eq "EXACT_LIBRARY_INPUT_AND_SOURCE_PATH_CANDIDATE"
}).Count
$basenameCandidates = @($crosswalk | Where-Object {
    $_.MappingStatus -in @(
        "AMBIGUOUS_BASENAME_SOURCE_CANDIDATE",
        "LIBRARY_INPUT_WITH_BASENAME_ONLY_SOURCE_CANDIDATE"
    )
}).Count
$withoutSourceEdges = @($crosswalk | Where-Object {
    $_.MappingStatus -eq "EXACT_LIBRARY_INPUT_NO_SOURCE_EDGE"
}).Count
$unmatchedLibraryInputs = @($crosswalk | Where-Object {
    $_.MappingStatus -eq "NO_EXACT_LIBRARY_INPUT_MATCH"
}).Count

if ($unmatchedLibraryInputs -ne 0) {
    throw "The crosswalk contains $unmatchedLibraryInputs archive members without an exact webrtc.ninja library-input match."
}
if ($crosswalk.Count -ne $archiveMembers.Count) {
    throw "Crosswalk row count ($($crosswalk.Count)) does not equal the parsed LIB.exe member count ($($archiveMembers.Count))."
}

$summaryPath = Join-Path $OutputDirectory "webrtc-static-member-provenance-summary.md"
$summaryLines = @(
    "# WebRTC Static Archive Member and Ninja Build-Graph Crosswalk",
    "",
    "- Release tag: $releaseTag",
    "- Asset: $assetName",
    "- Archive SHA-256: $archiveSha256",
    "- Static library size: $librarySize bytes",
    "- Static library SHA-256: $librarySha256",
    "- Parser: PowerShell parser for verified Ninja build-edge statements",
    "- Archive member rows parsed from LIB.exe /LIST: $($archiveMembers.Count)",
    "- Explicit .obj inputs on obj/webrtc.lib edge: $($archiveObjectInputs.Count)",
    "- Exact archive-member to webrtc.ninja input matches: $($crosswalk.Count - $unmatchedLibraryInputs)",
    "- desktop_capture.ninja object build outputs: $($desktopObjectRecords.Count)",
    "- desktop_capture object outputs with explicit source paths: $sourceEdgeCount",
    "- Members with exact source-edge path candidates: $exactSourceMatches",
    "- Members with basename-only source candidates: $basenameCandidates",
    "- Members with no source edge in desktop_capture.ninja: $withoutSourceEdges",
    "- Members with no exact library-input match: $unmatchedLibraryInputs",
    "",
    "The verified webrtc.ninja fragment contains the obj/webrtc.lib archive edge and its explicit object inputs. The LIB.exe member paths are reconciled against those explicit input paths.",
    "",
    "The verified desktop_capture.ninja fragment exposes per-object build edges. Source paths are recorded only when they appear as explicit inputs on the same .obj output edge. These are source-path candidates, not expanded compiler commands.",
    "",
    "Both archived Ninja files are edge fragments and omit rule declarations, including the alink rule. They cannot be queried as standalone Ninja build files. This exporter therefore parses the explicit build-edge statements directly and does not invoke Ninja, expand variables/rules, or build native objects.",
    "",
    "The crosswalk does not prove that an object was compiled during this exact application build, that it survived the final executable link, that source paths describe complete source closure, that source bytes match an upstream revision, or that any package/license mapping is complete.",
    "",
    "A missing source edge is not proof of unknown or third-party provenance. Generated objects, other graph fragments, response files, implicit dependencies, archive nesting and build configuration can affect the relationship.",
    "",
    "This report does not decide project licensing, third-party notice completeness, compatibility or redistribution approval."
)
Set-Content -LiteralPath $summaryPath -Value $summaryLines -Encoding UTF8

$reviewDirectory = Join-Path $OutputDirectory "review-package"
if (Test-Path -LiteralPath $reviewDirectory) {
    Remove-Item -LiteralPath $reviewDirectory -Recurse -Force
}
New-Item -ItemType Directory -Path $reviewDirectory -Force | Out-Null

$reviewMetadata = Join-Path $reviewDirectory "archive-metadata"
New-Item -ItemType Directory -Path $reviewMetadata -Force | Out-Null
foreach ($relativePath in $verifiedMetadata) {
    $sourcePath = Join-Path $SourceDirectory $relativePath
    $destinationPath = Join-Path $reviewMetadata ([System.IO.Path]::GetFileName($relativePath))
    Copy-Item -LiteralPath $sourcePath -Destination $destinationPath -Force
}

$reviewFiles = @(
    @{ Source = $ArchiveManifestPath; Name = "native-webrtc-archive-members.csv" },
    @{ Source = $StaticLibraryInfoPath; Name = "webrtc-static-library-info.csv" },
    @{ Source = $StaticLibraryMembersPath; Name = "webrtc-static-library-members.txt" },
    @{ Source = $targetsCsvPath; Name = "webrtc-ninja-object-targets.csv" },
    @{ Source = $archiveInputsCsvPath; Name = "webrtc-ninja-archive-object-inputs.csv" },
    @{ Source = $sourceEdgesCsvPath; Name = "webrtc-ninja-object-source-edges.csv" },
    @{ Source = $crosswalkCsvPath; Name = "webrtc-static-member-buildgraph-crosswalk.csv" },
    @{ Source = $graphSummaryCsvPath; Name = "webrtc-ninja-graph-summary.csv" },
    @{ Source = $summaryPath; Name = "webrtc-static-member-provenance-summary.md" }
)
foreach ($file in $reviewFiles) {
    $destinationPath = Join-Path $reviewDirectory $file.Name
    Copy-Item -LiteralPath $file.Source -Destination $destinationPath -Force
}

$noticeCsv = Join-Path (Split-Path -Parent $StaticLibraryInfoPath) "native-webrtc-notice-candidates.csv"
if (Test-Path -LiteralPath $noticeCsv -PathType Leaf) {
    Copy-Item -LiteralPath $noticeCsv -Destination (Join-Path $reviewDirectory "native-webrtc-notice-candidates.csv") -Force
}
$noticeDirectory = Join-Path (Split-Path -Parent $StaticLibraryInfoPath) "notice-candidates"
if (Test-Path -LiteralPath $noticeDirectory -PathType Container) {
    Copy-Item -LiteralPath $noticeDirectory -Destination (Join-Path $reviewDirectory "notice-candidates") -Recurse -Force
}
$noticeSummary = Join-Path (Split-Path -Parent $StaticLibraryInfoPath) "native-webrtc-notice-and-library-summary.md"
if (Test-Path -LiteralPath $noticeSummary -PathType Leaf) {
    Copy-Item -LiteralPath $noticeSummary -Destination (Join-Path $reviewDirectory "native-webrtc-notice-and-library-summary.md") -Force
}

$hashRecords = New-Object System.Collections.Generic.List[object]
$reviewFilesForHash = @(
    Get-ChildItem -LiteralPath $reviewDirectory -File -Recurse |
        Sort-Object FullName
)
foreach ($file in $reviewFilesForHash) {
    $relativePath = $file.FullName.Substring($reviewDirectory.Length).TrimStart([char]'\')
    $hashRecords.Add([pscustomobject]@{
        RelativePath = $relativePath.Replace("\", "/")
        SizeBytes = [int64]$file.Length
        Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    })
}
$hashRecords |
    Export-Csv -LiteralPath (Join-Path $reviewDirectory "review-package-sha256.csv") -NoTypeInformation -Encoding UTF8

Write-Host "[PASS] Parsed $($archiveMembers.Count) COFF archive members from P0.20 LIB.exe /LIST."
Write-Host "[PASS] Reconciled $($archiveObjectInputs.Count) explicit obj/webrtc.lib object inputs from webrtc.ninja."
Write-Host "[PASS] Extracted $($desktopObjectRecords.Count) desktop_capture object build edges, including $sourceEdgeCount explicit source-path candidates."
Write-Host "[PASS] Crosswalk rows=$($crosswalk.Count); exact source-edge candidates=$exactSourceMatches; basename-only candidates=$basenameCandidates; no source edge=$withoutSourceEdges."
Write-Host "[PASS] Created compact, SHA-256-indexed review package at $reviewDirectory."
