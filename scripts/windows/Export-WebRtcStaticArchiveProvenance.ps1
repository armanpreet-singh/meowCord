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
    $normalized = $Path.Trim().Trim('"').Replace("/", "\")
    return [System.IO.Path]::GetFileName($normalized)
}

function Get-OutputObjectPaths {
    param([string]$CommandLine)
    $pattern = '(?i)(?:/Fo|--output=|-o\s+)(?:"(?<quoted>[^"]+\.obj)"|(?<plain>[^\s"]+\.obj))'
    $found = [regex]::Matches($CommandLine, $pattern)
    $paths = New-Object System.Collections.Generic.List[string]
    foreach ($match in $found) {
        $value = if ($match.Groups["quoted"].Success) { $match.Groups["quoted"].Value } else { $match.Groups["plain"].Value }
        if (-not [string]::IsNullOrWhiteSpace($value)) {
            $paths.Add($value.Trim('"'))
        }
    }
    return @($paths | Select-Object -Unique)
}

function Get-SourceInputPaths {
    param([string]$CommandLine)
    $pattern = '(?i)(?:"(?<quoted>[^"]+\.(?:c|cc|cpp|cxx|m|mm|s))"|(?<plain>[^\s"]+\.(?:c|cc|cpp|cxx|m|mm|s)))(?=\s|$)'
    $found = [regex]::Matches($CommandLine, $pattern)
    $paths = New-Object System.Collections.Generic.List[string]
    foreach ($match in $found) {
        $value = if ($match.Groups["quoted"].Success) { $match.Groups["quoted"].Value } else { $match.Groups["plain"].Value }
        if (-not [string]::IsNullOrWhiteSpace($value)) {
            $paths.Add($value.Trim('"'))
        }
    }
    return @($paths | Select-Object -Unique)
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
$reviewDirectory = Join-Path $OutputDirectory "review-package"
New-Item -ItemType Directory -Path $reviewDirectory -Force | Out-Null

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
    if ([string]::IsNullOrWhiteSpace($memberText)) { continue }
    if ($memberText.StartsWith("(") -and $memberText.EndsWith(")")) {
        $memberText = $memberText.Substring(1, $memberText.Length - 2).Trim()
    }
    if ($memberText.EndsWith(".obj", [System.StringComparison]::OrdinalIgnoreCase)) {
        $archiveMembers.Add([pscustomobject]@{
            ArchiveMemberIndex = $archiveMembers.Count + 1
            ArchiveMember = $memberText
            ArchiveMemberLeaf = Get-LeafName -Path $memberText
        })
    }
}
if ($archiveMembers.Count -eq 0) {
    throw "No .obj archive members were parsed from the validated P0.20 LIB.exe /LIST output."
}
if ($libraryInfoRow.PSObject.Properties.Name -contains "ArchiveMemberCount") {
    $expectedMemberCount = [int]$libraryInfoRow.ArchiveMemberCount
    if ($expectedMemberCount -ne $archiveMembers.Count) {
        throw "Parsed LIB member count ($($archiveMembers.Count)) differs from P0.20 metadata count ($expectedMemberCount)."
    }
}

$ninjaCommand = Get-Command "ninja.exe" -ErrorAction SilentlyContinue
$ninjaPath = $null
if ($null -ne $ninjaCommand) { $ninjaPath = $ninjaCommand.Source }
if ([string]::IsNullOrWhiteSpace($ninjaPath)) {
    $ninjaCommand = Get-Command "ninja" -ErrorAction SilentlyContinue
    if ($null -ne $ninjaCommand) { $ninjaPath = $ninjaCommand.Source }
}
if ([string]::IsNullOrWhiteSpace($ninjaPath) -or -not (Test-Path -LiteralPath $ninjaPath -PathType Leaf)) {
    throw "ninja.exe is required to query the verified WebRTC build graphs, but it was not found on PATH."
}

$ninjaVersionOutput = @(& $ninjaPath --version 2>&1)
$ninjaVersionExitCode = $LASTEXITCODE
if ($ninjaVersionExitCode -ne 0) {
    $ninjaVersionDiagnostics = ($ninjaVersionOutput | ForEach-Object { $_.ToString() }) -join " "
    throw "Could not read the installed Ninja version: $ninjaVersionDiagnostics"
}
$ninjaVersion = (($ninjaVersionOutput | ForEach-Object { $_.ToString() }) -join " ").Trim()

$targetRecords = New-Object System.Collections.Generic.List[object]
$compileRecords = New-Object System.Collections.Generic.List[object]
$graphSummaries = New-Object System.Collections.Generic.List[object]
$graphOutputDirectory = Join-Path $OutputDirectory "ninja-graph-output"
New-Item -ItemType Directory -Path $graphOutputDirectory -Force | Out-Null

Push-Location $SourceDirectory
try {
    foreach ($graphName in @("webrtc.ninja", "desktop_capture.ninja")) {
        $targetOutput = @(& $ninjaPath -f $graphName -t targets all 2>&1)
        $targetExitCode = $LASTEXITCODE
        $targetLines = @($targetOutput | ForEach-Object { $_.ToString() })
        if ($targetExitCode -ne 0) {
            $targetDiagnostics = $targetLines -join " "
            throw "Ninja target enumeration failed for '$graphName' (exit $targetExitCode): $targetDiagnostics"
        }

        $safeGraphName = $graphName.Replace(".", "-")
        $targetOutputPath = Join-Path $graphOutputDirectory "$safeGraphName-targets.txt"
        Set-Content -LiteralPath $targetOutputPath -Value $targetLines -Encoding UTF8

        foreach ($targetLine in $targetLines) {
            if ($targetLine -match '^(?<target>.+?): (?<rule>.+)$') {
                $target = $matches["target"].Trim()
                $rule = $matches["rule"].Trim()
                if ($target -match '(?i)\.(obj|o)$') {
                    $targetRecords.Add([pscustomobject]@{
                        BuildGraph = $graphName
                        Target = $target
                        TargetLeaf = Get-LeafName -Path $target
                        Rule = $rule
                    })
                }
            }
        }

        $commandOutput = @(& $ninjaPath -f $graphName -t commands 2>&1)
        $commandExitCode = $LASTEXITCODE
        $commandLines = @($commandOutput | ForEach-Object { $_.ToString() })
        if ($commandExitCode -ne 0) {
            $commandDiagnostics = $commandLines -join " "
            throw "Ninja command extraction failed for '$graphName' (exit $commandExitCode): $commandDiagnostics"
        }

        foreach ($commandLine in $commandLines) {
            $objectOutputs = @(Get-OutputObjectPaths -CommandLine $commandLine)
            if ($objectOutputs.Count -eq 0) { continue }
            $sourceInputs = @(Get-SourceInputPaths -CommandLine $commandLine)
            foreach ($objectOutput in $objectOutputs) {
                $sourceEvidence = "NO_SOURCE_PATH_EXPOSED"
                if ($sourceInputs.Count -gt 0) { $sourceEvidence = "COMMAND_LINE_PATH_CANDIDATE" }
                $compileRecords.Add([pscustomobject]@{
                    BuildGraph = $graphName
                    ObjectOutput = $objectOutput
                    ObjectLeaf = Get-LeafName -Path $objectOutput
                    SourceInputCount = $sourceInputs.Count
                    SourceInputs = $sourceInputs -join ";"
                    SourceEvidence = $sourceEvidence
                })
            }
        }

        $graphObjectTargets = @($targetRecords | Where-Object { $_.BuildGraph -eq $graphName }).Count
        $graphCompileOutputs = @($compileRecords | Where-Object { $_.BuildGraph -eq $graphName }).Count
        $graphSummaries.Add([pscustomobject]@{
            BuildGraph = $graphName
            TargetLines = $targetLines.Count
            ObjectTargets = $graphObjectTargets
            CommandLines = $commandLines.Count
            ObjectCompileCommands = $graphCompileOutputs
            TargetOutputSha256 = (Get-FileHash -LiteralPath $targetOutputPath -Algorithm SHA256).Hash.ToLowerInvariant()
        })
    }
}
finally {
    Pop-Location
}

$crosswalk = New-Object System.Collections.Generic.List[object]
foreach ($member in $archiveMembers) {
    $targetMatches = @($targetRecords | Where-Object { $_.TargetLeaf -ieq $member.ArchiveMemberLeaf })
    $compileMatches = @($compileRecords | Where-Object { $_.ObjectLeaf -ieq $member.ArchiveMemberLeaf })
    $targetKeys = @($targetMatches | ForEach-Object { "$($_.BuildGraph)|$($_.Target)" } | Sort-Object -Unique)
    $compileKeys = @($compileMatches | ForEach-Object { "$($_.BuildGraph)|$($_.ObjectOutput)" } | Sort-Object -Unique)
    $sourceInputs = @(
        $compileMatches |
            ForEach-Object { $_.SourceInputs -split ";" } |
            Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
            Sort-Object -Unique
    )

    $graphNames = New-Object System.Collections.Generic.List[string]
    foreach ($record in $targetMatches) {
        if (-not $graphNames.Contains([string]$record.BuildGraph)) { $graphNames.Add([string]$record.BuildGraph) }
    }
    foreach ($record in $compileMatches) {
        if (-not $graphNames.Contains([string]$record.BuildGraph)) { $graphNames.Add([string]$record.BuildGraph) }
    }

    $mappingStatus = "NO_BUILD_GRAPH_MATCH"
    if ($targetKeys.Count -gt 1 -or $compileKeys.Count -gt 1) {
        $mappingStatus = "AMBIGUOUS_GRAPH_MATCH"
    }
    elseif ($sourceInputs.Count -gt 0) {
        $mappingStatus = "MATCHED_COMMAND_SOURCE_CANDIDATE"
    }
    elseif ($targetKeys.Count -gt 0 -or $compileKeys.Count -gt 0) {
        $mappingStatus = "MATCHED_WITHOUT_SOURCE_PATH"
    }

    $candidateTargets = @($targetMatches | ForEach-Object { $_.Target } | Sort-Object -Unique)
    $candidateOutputs = @($compileMatches | ForEach-Object { $_.ObjectOutput } | Sort-Object -Unique)
    $crosswalk.Add([pscustomobject]@{
        ArchiveMemberIndex = $member.ArchiveMemberIndex
        ArchiveMember = $member.ArchiveMember
        ArchiveMemberLeaf = $member.ArchiveMemberLeaf
        BuildGraphMatchCount = $targetKeys.Count
        CompileCommandMatchCount = $compileKeys.Count
        BuildGraphs = $graphNames -join ";"
        CandidateObjectTargets = $candidateTargets -join ";"
        CandidateCompileOutputs = $candidateOutputs -join ";"
        CandidateSourceInputs = $sourceInputs -join ";"
        MappingStatus = $mappingStatus
        EvidenceBoundary = "Ninja command-line path candidate only; source bytes and upstream license scope are not proven."
    })
}

$targetsCsvPath = Join-Path $OutputDirectory "webrtc-ninja-object-targets.csv"
$targetRecords | Sort-Object BuildGraph, Target | Export-Csv -LiteralPath $targetsCsvPath -NoTypeInformation -Encoding UTF8
$commandsCsvPath = Join-Path $OutputDirectory "webrtc-ninja-object-compile-commands.csv"
$compileRecords | Sort-Object BuildGraph, ObjectOutput | Export-Csv -LiteralPath $commandsCsvPath -NoTypeInformation -Encoding UTF8
$crosswalkCsvPath = Join-Path $OutputDirectory "webrtc-static-member-buildgraph-crosswalk.csv"
$crosswalk | Export-Csv -LiteralPath $crosswalkCsvPath -NoTypeInformation -Encoding UTF8
$graphSummaryCsvPath = Join-Path $OutputDirectory "webrtc-ninja-graph-summary.csv"
$graphSummaries | Export-Csv -LiteralPath $graphSummaryCsvPath -NoTypeInformation -Encoding UTF8

$matched = @($crosswalk | Where-Object { $_.MappingStatus -eq "MATCHED_COMMAND_SOURCE_CANDIDATE" }).Count
$targetOnly = @($crosswalk | Where-Object { $_.MappingStatus -eq "MATCHED_WITHOUT_SOURCE_PATH" }).Count
$ambiguous = @($crosswalk | Where-Object { $_.MappingStatus -eq "AMBIGUOUS_GRAPH_MATCH" }).Count
$unmatched = @($crosswalk | Where-Object { $_.MappingStatus -eq "NO_BUILD_GRAPH_MATCH" }).Count
$withNoSources = @($compileRecords | Where-Object { $_.SourceInputCount -eq 0 }).Count

$summaryPath = Join-Path $OutputDirectory "webrtc-static-member-provenance-summary.md"
$summaryLines = @(
    "# WebRTC Static Archive Member and Ninja Build-Graph Crosswalk",
    "",
    "- Release tag: $releaseTag",
    "- Asset: $assetName",
    "- Archive SHA-256: $archiveSha256",
    "- Static library size: $librarySize bytes",
    "- Static library SHA-256: $librarySha256",
    "- Ninja executable: $ninjaPath",
    "- Ninja version: $ninjaVersion",
    "- Archive member rows parsed: $($archiveMembers.Count)",
    "- Ninja object targets: $($targetRecords.Count)",
    "- Ninja compile-command object outputs: $($compileRecords.Count)",
    "- Members with command-line source-path candidates: $matched",
    "- Members matched without source paths: $targetOnly",
    "- Members with ambiguous graph matches: $ambiguous",
    "- Members with no graph match: $unmatched",
    "- Compile-command rows without source-path candidates: $withNoSources",
    "",
    "The crosswalk joins COFF archive member leaf names to object paths from the two archive-contained Ninja graphs. It is a heuristic name-based join and does not prove final-link inclusion, complete source closure, source revision identity or package/license completeness.",
    "",
    "Source paths are candidate references only. Source files are not fetched or hashed by this task.",
    "",
    "Unmatched names can result from generated objects, response files, naming differences or graph scope. They do not prove unknown provenance.",
    "",
    "This report does not decide project licensing, third-party notices, compatibility or redistribution approval."
)
Set-Content -LiteralPath $summaryPath -Value $summaryLines -Encoding UTF8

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
    @{ Source = $commandsCsvPath; Name = "webrtc-ninja-object-compile-commands.csv" },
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

$graphEvidenceDirectory = Join-Path $reviewDirectory "ninja-graph-output"
Copy-Item -LiteralPath $graphOutputDirectory -Destination $graphEvidenceDirectory -Recurse -Force

$hashRecords = New-Object System.Collections.Generic.List[object]
$reviewFilesForHash = @(Get-ChildItem -LiteralPath $reviewDirectory -File -Recurse | Sort-Object FullName)
foreach ($file in $reviewFilesForHash) {
    $relativePath = $file.FullName.Substring($reviewDirectory.Length).TrimStart([char]'\')
    $hashRecords.Add([pscustomobject]@{
        RelativePath = $relativePath.Replace("\", "/")
        SizeBytes = [int64]$file.Length
        Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    })
}
$hashRecords | Export-Csv -LiteralPath (Join-Path $reviewDirectory "review-package-sha256.csv") -NoTypeInformation -Encoding UTF8

Write-Host "[PASS] Parsed $($archiveMembers.Count) COFF archive members from P0.20 LIB.exe /LIST."
Write-Host "[PASS] Queried both verified Ninja graphs with Ninja $ninjaVersion."
Write-Host "[PASS] Crosswalk: source candidates=$matched; target-only=$targetOnly; ambiguous=$ambiguous; unmatched=$unmatched."
Write-Host "[PASS] Created compact, SHA-256-indexed review package at $reviewDirectory."
