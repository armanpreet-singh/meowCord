[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$CrosswalkPath,
    [Parameter(Mandatory = $true)]
    [string]$SymbolPath,
    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory,
    [string]$SourceRoot
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force

$SourceRepository = "livekit/libwebrtc"
$SourceCommit = "a545de45259b47dfac5f3635863e47cb601f1bb2"
$SourceBranch = "m150_release"
$ReleaseTag = "webrtc-a545de4"
$ReleaseAssetName = "webrtc-win-x64-release.zip"
$ReleaseAssetSize = [int64]114348165
$ReleaseAssetSha256 = "862403fcb248c7d8803487e4c22b8821c6130e89100cb9c69be95ef45ff46146"
$RawBaseUrl = "https://raw.githubusercontent.com/$SourceRepository/$SourceCommit"

$expectedSources = @(
    [pscustomobject]@{ Path = "modules/desktop_capture/cropping_window_capturer_win.cc"; GitBlobSha1 = "7ea6c8526b351e0e9dff092515a8583bb6d59767" },
    [pscustomobject]@{ Path = "modules/desktop_capture/win/dxgi_duplicator_controller.cc"; GitBlobSha1 = "a140029d783406d43926da9a81460af9925e07fa" },
    [pscustomobject]@{ Path = "modules/desktop_capture/win/full_screen_win_application_handler.cc"; GitBlobSha1 = "3802f186bce10e856f69aea4fdddbfbb22912f53" },
    [pscustomobject]@{ Path = "modules/desktop_capture/win/dxgi_desktop_frame.cc"; GitBlobSha1 = "2a929c373d6315bc6e2e9fbd3f142602a7e720b9" },
    [pscustomobject]@{ Path = "modules/desktop_capture/win/wgc_capture_session.cc"; GitBlobSha1 = "9a887d7c0edcc89299b9867de0c918eee1c3be2a" }
)
$rootDocuments = @(
    [pscustomobject]@{ Path = "LICENSE"; GitBlobSha1 = "4c41b7b251e2f7606c70fad48eb92c8a2bc8e357"; EvidenceType = "ROOT_LICENSE"; RequiredTexts = @("Redistribution and use in source and binary forms", "Neither the name of Google nor the names of its contributors", "THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS"); HeaderClassification = "BSD_STYLE_THREE_CONDITION_LICENSE_TEXT" },
    [pscustomobject]@{ Path = "PATENTS"; GitBlobSha1 = "190607ac2619bcb28f5c3af61a2fda3953364f7c"; EvidenceType = "PATENT_GRANT_REFERENCE"; RequiredTexts = @("Additional IP Rights Grant (Patents)", "Google hereby grants to you a perpetual, worldwide"); HeaderClassification = "ADDITIONAL_PATENT_RIGHTS_GRANT_TEXT" },
    [pscustomobject]@{ Path = "AUTHORS"; GitBlobSha1 = "e9f6f9b90cd4ecb805a1b8cf31ea73c49bbb4456"; EvidenceType = "AUTHORS_INDEX"; RequiredTexts = @("Names should be added to this file", "Name <email address>"); HeaderClassification = "UPSTREAM_AUTHORS_ATTRIBUTION_INDEX" }
)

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
        try {
            return ConvertTo-HexString -Bytes ($sha1.ComputeHash($stream.ToArray()))
        }
        finally {
            $sha1.Dispose()
        }
    }
    finally {
        $stream.Dispose()
    }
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

function Get-ContentBytes {
    param(
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [Parameter(Mandatory = $true)][string]$DestinationPath,
        [Parameter(Mandatory = $true)][string]$Url
    )

    if (-not [string]::IsNullOrWhiteSpace($SourceRoot)) {
        $localPath = Join-Path ([System.IO.Path]::GetFullPath($SourceRoot)) $RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $localPath -PathType Leaf)) {
            throw "Fixture source file is missing: $localPath"
        }
        return [System.IO.File]::ReadAllBytes($localPath)
    }

    # Read source bytes from the immutable Git object store. Do not make a
    # second raw.githubusercontent.com request after resolving the pinned commit.
    [void](Get-PinnedGitSourceFile -Repository $SourceRepository -Commit $SourceCommit -Path $RelativePath -Destination $DestinationPath)
    if (-not (Test-Path -LiteralPath $DestinationPath -PathType Leaf)) {
        throw "Source download did not create the expected file: $Url"
    }
    $bytes = [System.IO.File]::ReadAllBytes($DestinationPath)
    if ($bytes.Length -eq 0) {
        throw "Source download is empty: $Url"
    }
    return $bytes
}

$CrosswalkPath = [System.IO.Path]::GetFullPath($CrosswalkPath)
$SymbolPath = [System.IO.Path]::GetFullPath($SymbolPath)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

if (-not (Test-Path -LiteralPath $CrosswalkPath -PathType Leaf)) {
    throw "P0.23 member crosswalk does not exist: $CrosswalkPath"
}
if (-not (Test-Path -LiteralPath $SymbolPath -PathType Leaf)) {
    throw "P0.23 per-symbol source crosswalk does not exist: $SymbolPath"
}
if ($ReleaseTag -notlike "webrtc-$($SourceCommit.Substring(0, 7))*") {
    throw "Release tag does not identify the pinned source commit prefix."
}

$crosswalkRows = @(Import-Csv -LiteralPath $CrosswalkPath)
$symbolRows = @(Import-Csv -LiteralPath $SymbolPath)
Assert-CsvColumns -Rows $crosswalkRows -RequiredColumns @(
    "ArchiveMember",
    "SourceCandidateKind",
    "ExactSourceEdgeMatchCount",
    "CandidateSourceInputs",
    "MapEvidenceStatus",
    "MapSymbolReferenceCount"
) -Description "P0.23 member crosswalk"
Assert-CsvColumns -Rows $symbolRows -RequiredColumns @(
    "MapLineNumber",
    "MapSymbol",
    "MatchKind",
    "MatchedArchiveMember",
    "SourceCandidateKind"
) -Description "P0.23 per-symbol crosswalk"

$uniqueMapStatuses = @("MAP_SYMBOL_REFERENCE_EXACT_PATH", "MAP_SYMBOL_REFERENCE_UNIQUE_BASENAME")
$selectedMembers = @(
    $crosswalkRows | Where-Object {
        $_.SourceCandidateKind -eq "EXACT_SOURCE_PATH_CANDIDATE" -and
        $uniqueMapStatuses -contains $_.MapEvidenceStatus -and
        [int]$_.ExactSourceEdgeMatchCount -gt 0
    }
)
if ($selectedMembers.Count -ne 5) {
    throw "Expected exactly five exact source-edge members with unique map attribution; found $($selectedMembers.Count)."
}
if (@($selectedMembers.ArchiveMember | Select-Object -Unique).Count -ne 5) {
    throw "Selected P0.23 rows do not identify five distinct archive members."
}

$symbolCounts = @{}
$selectedMemberKeys = @{}
foreach ($member in $selectedMembers) {
    $key = [string]$member.ArchiveMember
    $selectedMemberKeys[$key] = $true
    $symbolCounts[$key] = 0
}
$selectedSymbols = @(
    $symbolRows | Where-Object {
        $_.SourceCandidateKind -eq "EXACT_SOURCE_PATH_CANDIDATE" -and
        $_.MatchKind -in @("EXACT_ARCHIVE_MEMBER_PATH", "UNIQUE_ARCHIVE_MEMBER_BASENAME") -and
        $selectedMemberKeys.ContainsKey([string]$_.MatchedArchiveMember)
    }
)
foreach ($symbol in $selectedSymbols) {
    $key = [string]$symbol.MatchedArchiveMember
    $symbolCounts[$key]++
}
if ($selectedSymbols.Count -ne 7) {
    throw "Expected seven map symbol rows across the five selected source-edge members; found $($selectedSymbols.Count)."
}

$sourceByPath = @{}
foreach ($member in $selectedMembers) {
    $memberPath = [string]$member.ArchiveMember
    $rawPath = ([string]$member.CandidateSourceInputs).Trim()
    if ([string]::IsNullOrWhiteSpace($rawPath) -or $rawPath.Contains(";")) {
        throw "Selected archive member '$memberPath' does not have exactly one source input candidate."
    }

    $normalizedPath = $rawPath.Replace("\", "/")
    if ($normalizedPath.StartsWith("../", [System.StringComparison]::Ordinal)) {
        $normalizedPath = $normalizedPath.Substring(3)
    }
    if ($normalizedPath -match '(^|/)(\.|\.\.)(/|$)' -or
        -not $normalizedPath.StartsWith("modules/desktop_capture/", [System.StringComparison]::Ordinal)) {
        throw "Source input path is outside the expected WebRTC desktop-capture tree: '$rawPath'."
    }
    if ($sourceByPath.ContainsKey($normalizedPath)) {
        throw "Multiple selected archive members resolve to the same source file: '$normalizedPath'."
    }
    $sourceByPath[$normalizedPath] = $member

    $expectedSymbolCount = [int]$member.MapSymbolReferenceCount
    if ($symbolCounts[$memberPath] -ne $expectedSymbolCount) {
        throw "P0.23 per-symbol count mismatch for '$memberPath'. Member table says $expectedSymbolCount; symbol file contains $($symbolCounts[$memberPath])."
    }
}

$expectedPaths = @($expectedSources | ForEach-Object { $_.Path } | Sort-Object)
$actualPaths = @($sourceByPath.Keys | Sort-Object)
if (($actualPaths -join [System.Environment]::NewLine) -cne ($expectedPaths -join [System.Environment]::NewLine)) {
    throw "P0.23 selected source paths differ from the five pinned P0.24 source paths. Actual: $($actualPaths -join ', ')"
}

if (-not [string]::IsNullOrWhiteSpace($SourceRoot)) {
    $SourceRoot = [System.IO.Path]::GetFullPath($SourceRoot)
    if (-not (Test-Path -LiteralPath $SourceRoot -PathType Container)) {
        throw "Fixture source root is not a directory: $SourceRoot"
    }
}

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-selected-source-evidence-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null
$records = New-Object System.Collections.Generic.List[object]

try {
    foreach ($expected in $expectedSources) {
        $relativePath = [string]$expected.Path
        $sourceUrl = "$RawBaseUrl/$relativePath"
        $downloadPath = Join-Path $tempRoot ([guid]::NewGuid().ToString("N") + ".bin")
        $bytes = Get-ContentBytes -RelativePath $relativePath -DestinationPath $downloadPath -Url $sourceUrl
        $gitBlobSha1 = Get-GitBlobSha1 -ContentBytes $bytes
        if ([string]::IsNullOrWhiteSpace($SourceRoot) -and $gitBlobSha1 -ne $expected.GitBlobSha1) {
            throw "Git blob SHA-1 mismatch for '$relativePath'. Expected $($expected.GitBlobSha1); received $gitBlobSha1."
        }

        $text = [System.Text.Encoding]::UTF8.GetString($bytes)
        $header = ($text -split '\r?\n' | Select-Object -First 24) -join [System.Environment]::NewLine
        $hasWebRtcAuthors = $header -match "WebRTC project authors"
        $hasBsdReference = $header -match "BSD-style license" -and $header -match "LICENSE file"
        $hasPatentReference = $header -match "PATENTS"
        $hasAuthorsReference = $header -match "AUTHORS"
        if (-not ($hasWebRtcAuthors -and $hasBsdReference -and $hasPatentReference -and $hasAuthorsReference)) {
            throw "Selected source file '$relativePath' does not have the expected WebRTC BSD/LICENSE/PATENTS/AUTHORS header evidence."
        }

        $copyrightMatch = [regex]::Match($header, "Copyright\s+\(c\)\s+(?<year>\d{4}(?:-\d{4})?)")
        $member = $sourceByPath[$relativePath]
        $records.Add([pscustomobject]@{
            EvidenceType = "SELECTED_SOURCE_FILE"
            ArchiveMember = $member.ArchiveMember
            SourcePath = $relativePath
            SourceRepository = $SourceRepository
            SourceCommit = $SourceCommit
            SourceBranch = $SourceBranch
            ReleaseTag = $ReleaseTag
            SourceUrl = $sourceUrl
            SizeBytes = [int64]$bytes.Length
            Sha256 = (ConvertTo-HexString -Bytes ([System.Security.Cryptography.SHA256]::HashData($bytes)))
            GitBlobSha1 = $gitBlobSha1
            GitBlobVerification = $(if ([string]::IsNullOrWhiteSpace($SourceRoot)) { "IMMUTABLE_COMMIT_GIT_BLOB_MATCH" } else { "FIXTURE_GIT_BLOB_HASH_CALCULATED" })
            CopyrightYear = $(if ($copyrightMatch.Success) { $copyrightMatch.Groups["year"].Value } else { "" })
            HeaderClassification = "WEBRTC_BSD_STYLE_LICENSE_AND_PATENTS_AUTHORS_REFERENCES"
            HeaderMentionsLicense = $true
            HeaderMentionsPatents = $true
            HeaderMentionsAuthors = $true
            MatchedArchiveMemberMapStatus = $member.MapEvidenceStatus
            MapSymbolReferenceCount = [int]$member.MapSymbolReferenceCount
            EvidenceBoundary = "Immutable upstream source bytes hashed and Git blob identity checked; P0.23 object/source association remains a graph/linker evidence join, not proof that this exact source file was compiled into the archive."
        })
    }

    foreach ($document in $rootDocuments) {
        $relativePath = [string]$document.Path
        $sourceUrl = "$RawBaseUrl/$relativePath"
        $downloadPath = Join-Path $tempRoot ([guid]::NewGuid().ToString("N") + ".bin")
        $bytes = Get-ContentBytes -RelativePath $relativePath -DestinationPath $downloadPath -Url $sourceUrl
        $gitBlobSha1 = Get-GitBlobSha1 -ContentBytes $bytes
        if ([string]::IsNullOrWhiteSpace($SourceRoot) -and $gitBlobSha1 -ne $document.GitBlobSha1) {
            throw "Git blob SHA-1 mismatch for root document '$relativePath'. Expected $($document.GitBlobSha1); received $gitBlobSha1."
        }

        $text = [System.Text.Encoding]::UTF8.GetString($bytes)
        foreach ($requiredText in $document.RequiredTexts) {
            if ($text -notmatch [regex]::Escape($requiredText)) {
                throw "Upstream root document '$relativePath' did not contain required evidence text '$requiredText'."
            }
        }

        $records.Add([pscustomobject]@{
            EvidenceType = $document.EvidenceType
            ArchiveMember = ""
            SourcePath = $relativePath
            SourceRepository = $SourceRepository
            SourceCommit = $SourceCommit
            SourceBranch = $SourceBranch
            ReleaseTag = $ReleaseTag
            SourceUrl = $sourceUrl
            SizeBytes = [int64]$bytes.Length
            Sha256 = (ConvertTo-HexString -Bytes ([System.Security.Cryptography.SHA256]::HashData($bytes)))
            GitBlobSha1 = $gitBlobSha1
            GitBlobVerification = $(if ([string]::IsNullOrWhiteSpace($SourceRoot)) { "IMMUTABLE_COMMIT_GIT_BLOB_MATCH" } else { "FIXTURE_GIT_BLOB_HASH_CALCULATED" })
            CopyrightYear = ""
            HeaderClassification = $document.HeaderClassification
            HeaderMentionsLicense = ($document.EvidenceType -eq "ROOT_LICENSE")
            HeaderMentionsPatents = ($document.EvidenceType -eq "PATENT_GRANT_REFERENCE")
            HeaderMentionsAuthors = ($document.EvidenceType -eq "AUTHORS_INDEX")
            MatchedArchiveMemberMapStatus = ""
            MapSymbolReferenceCount = 0
            EvidenceBoundary = "Upstream root legal/attribution reference captured by immutable Git blob identity and SHA-256; presence is not a compatibility or redistribution decision."
        })
    }
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
    Clear-PinnedGitSourceStores
}

if ($records.Count -ne 8) {
    throw "Expected eight selected-source/legal-reference evidence records; found $($records.Count)."
}
if (@($records | Where-Object { $_.EvidenceType -eq "SELECTED_SOURCE_FILE" }).Count -ne 5) {
    throw "Selected-source evidence does not contain exactly five source files."
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$csvPath = Join-Path $OutputDirectory "webrtc-selected-source-file-evidence.csv"
$records | Export-Csv -LiteralPath $csvPath -NoTypeInformation -Encoding UTF8

$summaryPath = Join-Path $OutputDirectory "webrtc-selected-source-file-evidence-summary.md"
$summaryLines = @(
    "# P0.24 Selected WebRTC Source-File Evidence",
    "",
    "- Upstream repository: $SourceRepository",
    "- Upstream branch reference: $SourceBranch",
    "- Immutable source commit: $SourceCommit",
    "- LiveKit release tag: $ReleaseTag",
    "- Pinned Windows asset: $ReleaseAssetName",
    "- Pinned Windows asset size: $ReleaseAssetSize bytes",
    "- Pinned Windows asset SHA-256: $ReleaseAssetSha256",
    "- Selected source files: 5",
    "- Unique map-attributed source-edge members: 5",
    "- P0.23 symbol rows attributed to those members: $($selectedSymbols.Count)",
    "- Root source references captured by hash: LICENSE, PATENTS, AUTHORS",
    "- Evidence rows: $($records.Count)",
    "",
    "## Source identity and retrieval",
    "",
    "The immutable source commit is the m150_release branch tip observed immediately before the pinned Windows release asset was uploaded. The release tag suffix matches the first seven characters of that commit. Each source and root-reference download is checked against its Git blob object SHA-1 at the immutable commit and separately recorded with a SHA-256 of the downloaded bytes.",
    "",
    "The five source paths are taken from the P0.23 exact source-edge candidates that also have unique final-link map attribution. Their per-member map symbol counts reconcile with the per-symbol P0.23 table.",
    "",
    "## License and attribution references",
    "",
    "All five source-file headers identify the WebRTC project authors and state that a BSD-style license is in the root LICENSE file. Each header also points to PATENTS for the additional intellectual-property grant and AUTHORS for contributor attribution. The captured root LICENSE text contains the BSD-style three-condition redistribution language; PATENTS contains the additional patent-rights grant; AUTHORS is the upstream attribution index.",
    "",
    "## Evidence boundaries",
    "",
    "This record establishes immutable source-file identity and byte hashes for five selected path candidates. It does not prove that the source bytes were compiled into the matching archive object, reproduce the upstream build, identify every input or generated source in the archive, establish full WebRTC or third-party source closure, determine applicable obligations for every bundled component, or approve redistribution.",
    "",
    "Raw upstream source files are not copied into the review artifact. The CSV retains immutable source URLs, Git blob identities, file sizes, SHA-256 values and concise header classifications for review."
)
Set-Content -LiteralPath $summaryPath -Value $summaryLines -Encoding UTF8

$reviewDirectory = Join-Path $OutputDirectory "review-package"
New-Item -ItemType Directory -Path $reviewDirectory -Force | Out-Null
Copy-Item -LiteralPath $csvPath -Destination (Join-Path $reviewDirectory "webrtc-selected-source-file-evidence.csv") -Force
Copy-Item -LiteralPath $summaryPath -Destination (Join-Path $reviewDirectory "webrtc-selected-source-file-evidence-summary.md") -Force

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

if ([string]::IsNullOrWhiteSpace($SourceRoot)) {
    Write-Host "[PASS] Verified five selected WebRTC source-file Git blob identities at $SourceCommit."
}
else {
    Write-Host "[PASS] Calculated fixture Git blob hashes for five selected WebRTC source files."
}
Write-Host "[PASS] Captured $($selectedSymbols.Count) map symbol rows across five uniquely attributed source-edge members."
Write-Host "[PASS] Captured LICENSE, PATENTS and AUTHORS source references."
Write-Host "[PASS] Refreshed compact review-package manifest with $($hashRecords.Count) files."
