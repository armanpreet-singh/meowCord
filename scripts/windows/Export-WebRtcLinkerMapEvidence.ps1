[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$LinkerMapPath,
    [Parameter(Mandatory = $true)]
    [string]$LinkerLogPath,
    [Parameter(Mandatory = $true)]
    [string]$ArchiveMembersPath,
    [Parameter(Mandatory = $true)]
    [string]$StaticLibraryInfoPath,
    [Parameter(Mandatory = $true)]
    [string]$ExecutablePath,
    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-NormalizedObjectPath {
    param([string]$Path)
    $normalized = $Path.Trim().Trim('"').Replace("\", "/")
    while ($normalized.StartsWith("./", [System.StringComparison]::Ordinal)) {
        $normalized = $normalized.Substring(2)
    }
    return $normalized.ToLowerInvariant()
}

function Get-ObjectLeafName {
    param([string]$Path)
    $normalized = $Path.Trim().Trim('"').Replace("\", "/")
    $lastSeparator = $normalized.LastIndexOf("/")
    if ($lastSeparator -ge 0) {
        return $normalized.Substring($lastSeparator + 1)
    }
    return $normalized
}

$LinkerMapPath = [System.IO.Path]::GetFullPath($LinkerMapPath)
$LinkerLogPath = [System.IO.Path]::GetFullPath($LinkerLogPath)
$ArchiveMembersPath = [System.IO.Path]::GetFullPath($ArchiveMembersPath)
$StaticLibraryInfoPath = [System.IO.Path]::GetFullPath($StaticLibraryInfoPath)
$ExecutablePath = [System.IO.Path]::GetFullPath($ExecutablePath)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

foreach ($requiredFile in @(
    $LinkerMapPath,
    $LinkerLogPath,
    $ArchiveMembersPath,
    $StaticLibraryInfoPath,
    $ExecutablePath
)) {
    if (-not (Test-Path -LiteralPath $requiredFile -PathType Leaf)) {
        throw "Required linker or archive evidence file does not exist: $requiredFile"
    }
}

$libraryInfoRows = @(Import-Csv -LiteralPath $StaticLibraryInfoPath)
if ($libraryInfoRows.Count -ne 1) {
    throw "Expected exactly one P0.20 static-library metadata row."
}
$libraryInfo = $libraryInfoRows[0]
$expectedMemberCount = [int]$libraryInfo.ArchiveMemberCount
$staticLibrarySha256 = ([string]$libraryInfo.Sha256).ToLowerInvariant()
if ([string]::IsNullOrWhiteSpace($staticLibrarySha256)) {
    throw "P0.20 static-library metadata does not contain a SHA-256 value."
}

$archiveMembers = New-Object System.Collections.Generic.List[object]
foreach ($line in @(Get-Content -LiteralPath $ArchiveMembersPath)) {
    $memberText = $line.Trim().Trim('"')
    if ([string]::IsNullOrWhiteSpace($memberText)) {
        continue
    }
    if ($memberText.StartsWith("(") -and $memberText.EndsWith(")")) {
        $memberText = $memberText.Substring(1, $memberText.Length - 2).Trim()
    }
    if ($memberText.EndsWith(".obj", [System.StringComparison]::OrdinalIgnoreCase)) {
        $archiveMembers.Add([pscustomobject]@{
            ArchiveMember = $memberText
            NormalizedPath = Get-NormalizedObjectPath -Path $memberText
            ArchiveMemberLeaf = (Get-ObjectLeafName -Path $memberText).ToLowerInvariant()
        })
    }
}
if ($archiveMembers.Count -eq 0) {
    throw "The P0.20 static-library listing contains no .obj member names."
}
if ($archiveMembers.Count -ne $expectedMemberCount) {
    throw "Parsed archive member count ($($archiveMembers.Count)) differs from P0.20 metadata ($expectedMemberCount)."
}

$archiveByPath = @{}
$archiveByLeaf = @{}
foreach ($member in $archiveMembers) {
    if ($archiveByPath.ContainsKey($member.NormalizedPath)) {
        throw "The P0.20 listing contains a duplicate normalized member path: $($member.ArchiveMember)"
    }
    $archiveByPath[$member.NormalizedPath] = $member
    if (-not $archiveByLeaf.ContainsKey($member.ArchiveMemberLeaf)) {
        $archiveByLeaf[$member.ArchiveMemberLeaf] = New-Object System.Collections.Generic.List[object]
    }
    $archiveByLeaf[$member.ArchiveMemberLeaf].Add($member)
}

# MSVC /MAP writes a Lib:Object column for public and static symbol rows.
# A map entry is positive symbol-attribution evidence, not a complete list of
# every object extracted from the archive by the linker.
$mapRows = New-Object System.Collections.Generic.List[object]
$unresolvedRows = New-Object System.Collections.Generic.List[object]
$matchedByArchivePath = @{}
$ambiguousLeafNames = @{}
$mapLines = @(Get-Content -LiteralPath $LinkerMapPath)
# The Rust webrtc-sys build exposes the pinned native archive's COFF objects
# under LINK's libwebrtc_sys-<crate-hash>:member.obj library label.
# Keep this exact label family separate from the Rust libwebrtc crate archive.
$mapWebRtcLines = @($mapLines | Where-Object { $_ -match '(?i)libwebrtc_sys-[0-9a-f]{16}:' })
$mapPattern = '(?i)(?<library>libwebrtc_sys-[0-9a-f]{16})\s*:\s*(?<object>[^\s]+?\.obj)(?=\s|$)'

for ($lineIndex = 0; $lineIndex -lt $mapLines.Count; $lineIndex++) {
    $mapLine = [string]$mapLines[$lineIndex]
    if ($mapLine -notmatch $mapPattern) {
        continue
    }

    $libraryReference = [string]$matches["library"]
    $objectReference = ([string]$matches["object"]).Trim('"')
    $normalizedReference = Get-NormalizedObjectPath -Path $objectReference
    $objectLeaf = (Get-ObjectLeafName -Path $objectReference).ToLowerInvariant()
    $tokens = @($mapLine.Trim() -split '\s+')
    $mapAddress = ""
    $mapSymbol = ""
    if ($tokens.Count -gt 0) { $mapAddress = $tokens[0] }
    if ($tokens.Count -gt 1) { $mapSymbol = $tokens[1] }

    $matchKind = "NOT_IN_P020_ARCHIVE_LIST"
    $matchedArchivePath = ""
    if ($archiveByPath.ContainsKey($normalizedReference)) {
        $matchKind = "EXACT_ARCHIVE_MEMBER_PATH"
        $matchedArchivePath = $archiveByPath[$normalizedReference].ArchiveMember
    }
    elseif ($archiveByLeaf.ContainsKey($objectLeaf)) {
        $leafMatches = $archiveByLeaf[$objectLeaf]
        if ($leafMatches.Count -eq 1) {
            $matchKind = "UNIQUE_ARCHIVE_MEMBER_BASENAME"
            $matchedArchivePath = $leafMatches[0].ArchiveMember
        }
        else {
            $matchKind = "AMBIGUOUS_ARCHIVE_MEMBER_BASENAME"
            $ambiguousLeafNames[$objectLeaf] = $true
        }
    }

    $record = [pscustomobject]@{
        MapLineNumber = $lineIndex + 1
        MapAddress = $mapAddress
        MapSymbol = $mapSymbol
        LibraryReference = $libraryReference
        MapObjectReference = $objectReference
        ObjectLeaf = $objectLeaf
        MatchKind = $matchKind
        MatchedArchiveMember = $matchedArchivePath
        RawMapLine = $mapLine
    }
    $mapRows.Add($record)

    if ($matchKind -in @("EXACT_ARCHIVE_MEMBER_PATH", "UNIQUE_ARCHIVE_MEMBER_BASENAME")) {
        $memberKey = Get-NormalizedObjectPath -Path $matchedArchivePath
        if (-not $matchedByArchivePath.ContainsKey($memberKey)) {
            $matchedByArchivePath[$memberKey] = New-Object System.Collections.Generic.List[object]
        }
        $matchedByArchivePath[$memberKey].Add($record)
    }
    else {
        $unresolvedRows.Add($record)
    }
}

# Zero map rows are still useful evidence. They mean this map exposed no
# matching WebRTC Lib:Object symbol attribution; they do not prove that no
# archive member was extracted or processed by LINK.

$archiveEvidence = New-Object System.Collections.Generic.List[object]
foreach ($member in $archiveMembers) {
    $symbolRows = @()
    if ($matchedByArchivePath.ContainsKey($member.NormalizedPath)) {
        $symbolRows = @($matchedByArchivePath[$member.NormalizedPath].ToArray())
    }

    $evidenceStatus = "NO_MAP_SYMBOL_REFERENCE"
    if ($symbolRows.Count -gt 0) {
        $kinds = @($symbolRows | Select-Object -ExpandProperty MatchKind -Unique)
        if ($kinds -contains "EXACT_ARCHIVE_MEMBER_PATH") {
            $evidenceStatus = "MAP_SYMBOL_REFERENCE_EXACT_PATH"
        }
        else {
            $evidenceStatus = "MAP_SYMBOL_REFERENCE_UNIQUE_BASENAME"
        }
    }
    elseif ($ambiguousLeafNames.ContainsKey($member.ArchiveMemberLeaf)) {
        $evidenceStatus = "AMBIGUOUS_MAP_BASENAME_REFERENCE"
    }

    $archiveEvidence.Add([pscustomobject]@{
        ArchiveMember = $member.ArchiveMember
        MapSymbolReferenceCount = $symbolRows.Count
        MapObserved = ($symbolRows.Count -gt 0)
        EvidenceStatus = $evidenceStatus
        MapSymbols = @($symbolRows | ForEach-Object { $_.MapSymbol } | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Sort-Object -Unique) -join ";"
        MapLineNumbers = @($symbolRows | ForEach-Object { $_.MapLineNumber } | Sort-Object -Unique) -join ";"
    })
}

$exactMatches = @($archiveEvidence | Where-Object { $_.EvidenceStatus -eq "MAP_SYMBOL_REFERENCE_EXACT_PATH" }).Count
$basenameMatches = @($archiveEvidence | Where-Object { $_.EvidenceStatus -eq "MAP_SYMBOL_REFERENCE_UNIQUE_BASENAME" }).Count
$ambiguousMembers = @($archiveEvidence | Where-Object { $_.EvidenceStatus -eq "AMBIGUOUS_MAP_BASENAME_REFERENCE" }).Count
$membersWithoutMapRows = @($archiveEvidence | Where-Object { $_.EvidenceStatus -eq "NO_MAP_SYMBOL_REFERENCE" }).Count
$unknownMapReferences = @($mapRows | Where-Object { $_.MatchKind -eq "NOT_IN_P020_ARCHIVE_LIST" }).Count

$linkCaptureLines = @(Get-Content -LiteralPath $LinkerLogPath)
if ($linkCaptureLines.Count -eq 0) {
    throw "The Cargo/rustc link-capture output log is empty."
}

$mapSha256 = (Get-FileHash -LiteralPath $LinkerMapPath -Algorithm SHA256).Hash.ToLowerInvariant()
$captureLogSha256 = (Get-FileHash -LiteralPath $LinkerLogPath -Algorithm SHA256).Hash.ToLowerInvariant()
$executableSha256 = (Get-FileHash -LiteralPath $ExecutablePath -Algorithm SHA256).Hash.ToLowerInvariant()
$mapSizeBytes = [int64](Get-Item -LiteralPath $LinkerMapPath).Length

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$mapRowsPath = Join-Path $OutputDirectory "webrtc-linker-map-symbol-references.csv"
if ($mapRows.Count -gt 0) {
    $mapRows | Export-Csv -LiteralPath $mapRowsPath -NoTypeInformation -Encoding UTF8
}
else {
    $emptyMapRowsHeader = '"MapLineNumber","MapAddress","MapSymbol","LibraryReference","MapObjectReference","ObjectLeaf","MatchKind","MatchedArchiveMember","RawMapLine"'
    Set-Content -LiteralPath $mapRowsPath -Value $emptyMapRowsHeader -Encoding UTF8
}
$mapMentionsPath = Join-Path $OutputDirectory "webrtc-linker-map-library-mentions.txt"
if ($mapWebRtcLines.Count -gt 0) {
    Set-Content -LiteralPath $mapMentionsPath -Value $mapWebRtcLines -Encoding UTF8
}
else {
    Set-Content -LiteralPath $mapMentionsPath -Value "No lines mentioning webrtc.lib were found in the linker map." -Encoding UTF8
}
$archiveEvidencePath = Join-Path $OutputDirectory "webrtc-linker-map-archive-members.csv"
$archiveEvidence | Export-Csv -LiteralPath $archiveEvidencePath -NoTypeInformation -Encoding UTF8
$unresolvedPath = Join-Path $OutputDirectory "webrtc-linker-map-unresolved-references.csv"
if ($unresolvedRows.Count -gt 0) {
    $unresolvedRows | Export-Csv -LiteralPath $unresolvedPath -NoTypeInformation -Encoding UTF8
}
else {
    $emptyCsvHeader = '"MapLineNumber","MapAddress","MapSymbol","LibraryReference","MapObjectReference","ObjectLeaf","MatchKind","MatchedArchiveMember","RawMapLine"'
    Set-Content -LiteralPath $unresolvedPath -Value $emptyCsvHeader -Encoding UTF8
}

$infoPath = Join-Path $OutputDirectory "webrtc-linker-map-info.csv"
[pscustomobject]@{
    ExecutablePath = $ExecutablePath
    ExecutableSha256 = $executableSha256
    LinkerMapPath = $LinkerMapPath
    LinkerMapSizeBytes = $mapSizeBytes
    LinkerMapSha256 = $mapSha256
    LinkerLogPath = $LinkerLogPath
    CargoRustcCaptureLogSha256 = $captureLogSha256
    StaticLibrary = "webrtc.lib"
    StaticLibrarySha256 = $staticLibrarySha256
    ArchiveMemberCount = $archiveMembers.Count
    MapLinesWithWebRtcSysLibrary = $mapWebRtcLines.Count
    MapSymbolReferenceRows = $mapRows.Count
    CargoRustcCaptureLogLines = $linkCaptureLines.Count
} | Export-Csv -LiteralPath $infoPath -NoTypeInformation -Encoding UTF8

$summaryPath = Join-Path $OutputDirectory "webrtc-linker-map-summary.md"
$summaryLines = @(
    "# WebRTC Static Archive Linker-Map Evidence",
    "",
    "- Executable: $ExecutablePath",
    "- Executable SHA-256: $executableSha256",
    "- Linker map SHA-256: $mapSha256",
    "- Linker map size: $mapSizeBytes bytes",
    "- Cargo/rustc link-capture output log SHA-256: $captureLogSha256",
    "- WebRTC static library SHA-256: $staticLibrarySha256",
    "- P0.20 archive members: $($archiveMembers.Count)",
    "- Linker-map rows attributed to libwebrtc_sys: $($mapWebRtcLines.Count)",
    "- WebRTC library symbol rows in linker map: $($mapRows.Count)",
    "- Archive members with exact-path map symbol references: $exactMatches",
    "- Archive members with unique-basename map symbol references: $basenameMatches",
    "- Archive members with ambiguous basename references: $ambiguousMembers",
    "- Archive members without a map symbol reference: $membersWithoutMapRows",
    "- Map object references not found in the P0.20 listing: $unknownMapReferences",
    "- Cargo/rustc link-capture output lines: $($linkCaptureLines.Count)",
    "",
    "The MSVC /MAP symbol table records the library and object associated with map-exposed public/static symbols. A member with a matching webrtc.lib:object.obj row has positive evidence of symbol contribution to this linked executable.",
    "",
    "The absence of a member from the map symbol tables is not proof that the linker did not extract or process that member. The map is a symbol-attribution record, not a complete object-extraction trace or a complete list of every section contribution.",
    "",
    "The map's libwebrtc_sys-<crate-hash>:object.obj labels are the MSVC symbol attribution emitted for the native WebRTC sys archive. They are reconciled to the P0.20 native webrtc.lib member inventory by exact normalized path first and unique basename second.",
    "",
    "The captured Cargo/rustc console output is retained for build provenance, but Cargo/rustc did not forward MSVC /VERBOSE:LIB diagnostics into that stream in the observed CI run. This artifact does not claim that this file is a raw linker verbose trace. The /MAP symbol attribution is the primary final-link evidence.",
    "",
    "Path matches are exact when the map's object path matches a P0.20 archive member path. The observed MSVC map exposes basenames; a unique basename match is marked separately and duplicate basenames remain ambiguous.",
    "",
    "This evidence does not identify exact upstream source revisions, source-file hashes, complete source closure, license scope, notice completeness or redistribution approval."
)
if ($mapRows.Count -eq 0) {
    if ($mapWebRtcLines.Count -gt 0) {
        $summaryLines += @(
            "",
            "PARSER REVIEW REQUIRED: The map contains libwebrtc_sys labels but no recognized object rows were parsed. The raw map and library-label extract are retained for format review. Do not treat this as proof that no WebRTC archive members were extracted or processed."
        )
    }
    else {
        $summaryLines += @(
            "",
            "NO MAP ATTRIBUTION OBSERVED: The exporter found no libwebrtc_sys Lib:Object symbol rows. This is a no-observation result, not proof that no WebRTC archive members were extracted or processed. Review the retained raw linker map and Cargo/rustc capture output before drawing conclusions."
        )
    }
}
Set-Content -LiteralPath $summaryPath -Value $summaryLines -Encoding UTF8

$reviewDirectory = Join-Path $OutputDirectory "review-package"
$reviewLinkerDirectory = Join-Path $reviewDirectory "linker-map"
New-Item -ItemType Directory -Path $reviewLinkerDirectory -Force | Out-Null
Copy-Item -LiteralPath $LinkerMapPath -Destination (Join-Path $reviewLinkerDirectory "meowcord-livekit-windows-poc.map") -Force
Copy-Item -LiteralPath $LinkerLogPath -Destination (Join-Path $reviewLinkerDirectory "cargo-rustc-link-capture.log") -Force

foreach ($file in @(
    @{ Source = $mapRowsPath; Name = "webrtc-linker-map-symbol-references.csv" },
    @{ Source = $archiveEvidencePath; Name = "webrtc-linker-map-archive-members.csv" },
    @{ Source = $unresolvedPath; Name = "webrtc-linker-map-unresolved-references.csv" },
    @{ Source = $infoPath; Name = "webrtc-linker-map-info.csv" },
    @{ Source = $summaryPath; Name = "webrtc-linker-map-summary.md" },
    @{ Source = $mapMentionsPath; Name = "webrtc-linker-map-library-mentions.txt" }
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

Write-Host "[INFO] Linker-map rows attributed to libwebrtc_sys: $($mapWebRtcLines.Count)."
if ($mapRows.Count -eq 0) {
    Write-Warning "No WebRTC Lib:Object symbol rows were observed; raw map evidence was retained for review."
}
else {
    Write-Host "[PASS] Parsed $($mapRows.Count) WebRTC library symbol references from the MSVC linker map."
}
Write-Host "[PASS] Matched $exactMatches archive members by exact path and $basenameMatches by unique basename."
Write-Host "[INFO] $ambiguousMembers archive members remain ambiguous; $membersWithoutMapRows have no map symbol row."
Write-Host "[PASS] Wrote SHA-256-indexed linker-map evidence to $reviewDirectory."
