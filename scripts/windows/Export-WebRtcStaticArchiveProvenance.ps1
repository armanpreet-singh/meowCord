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
    $leaf = [System.IO.Path]::GetFileName($normalized)
    return $leaf
}

function Get-OutputObjectPaths {
    param([string]$CommandLine)

    $pattern = '(?i)(?:/Fo|--output=|-o\s+)(?:"(?<quoted>[^"]+\.obj)"|(?<plain>[^\s"]+\.obj))'
    $matches = [regex]::Matches($CommandLine, $pattern)
    $paths = New-Object System.Collections.Generic.List[string]

    foreach ($match in $matches) {
        $value = if ($match.Groups["quoted"].Success) {
            $match.Groups["quoted"].Value
        }
        else {
            $match.Groups["plain"].Value
        }

        if (-not [string]::IsNullOrWhiteSpace($value)) {
            $paths.Add($value.Trim('"'))
        }
    }

    return @($paths | Select-Object -Unique)
}

function Get-SourceInputPaths {
    param([string]$CommandLine)

    $pattern = '(?i)(?:"(?<quoted>[^"]+\.(?:c|cc|cpp|cxx|m|mm|s))"|(?<plain>[^\s"]+\.(?:c|cc|cpp|cxx|m|mm|s)))(?=\s|$)'
    $matches = [regex]::Matches($CommandLine, $pattern)
    $paths = New-Object System.Collections.Generic.List[string]

    foreach ($match in $matches) {
        $value = if ($match.Groups["quoted"].Success) {
            $match.Groups["quoted"].Value
        }
        else {
            $match.Groups["plain"].Value
        }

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

foreach ($requiredPath in @($SourceDirectory, $ArchiveManifestPath, $StaticLibraryInfoPath, $StaticLibraryMembersPath)) {
    if (-not (Test-Path -LiteralPath $requiredPath)) {
        throw "Required P0.19/P0.20 evidence path does not exist: $requiredPath"
    }
}
if (-not (Test-Path -LiteralPath $SourceDirectory -PathType Container)) {
    throw "Verified WebRTC source directory is not a directory: $SourceDirectory"
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$reviewDirectory = Join-Path $OutputDirectory "review-package"
New-Item -ItemType Directory -Path $reviewDirectory -Force | Out-Null

$manifestRecords = @(Import-Csv -LiteralPath $ArchiveManifestPath)
if ($manifestRecords.Count -eq 0) {
    throw "The P0.19 archive member manifest is empty."
}

$libraryInfo = @(Import-Csv -LiteralPath $StaticLibraryInfoPath)
if ($libraryInfo.Count -ne 1) {
    throw "Expected exactly one P0.20 static-library metadata row."
}

$libraryInfoRow = $libraryInfo[0]
$releaseTag = [string]$libraryInfoRow.ReleaseTag
$assetName = [string]$libraryInfoRow.AssetName
$archiveSha256 = ([string]$libraryInfoRow.ArchiveSha256).ToLowerInvariant()
$librarySize = [int64]$libraryInfoRow.SizeBytes
$librarySha256 = ([string]$libraryInfoRow.Sha256).ToLowerInvariant()

$manifestLibraryRows = @(
    $manifestRecords | Where-Object {
        $_.TargetRelativePath -eq "lib/webrtc.lib"
    }
)
if ($manifestLibraryRows.Count -ne 1) {
    throw "The P0.19 archive manifest does not contain exactly one lib/webrtc.lib member."
}
if ([int64]$manifestLibraryRows[0].MemberSizeBytes -ne $librarySize -or
    ([string]$manifestLibraryRows[0].MemberSha256).ToLowerInvariant() -ne $librarySha256) {
    throw "P0.20 static-library metadata does not reconcile with the P0.19 lib/webrtc.lib member row."
}

$verifiedMetadata = @("webrtc.ninja", "desktop_capture.ninja", "args.gn", "LICENSE.md")
foreach ($relativePath in $verifiedMetadata) {
    $manifestRow = @(
        $manifestRecords | Where-Object {
            $_.TargetRelativePath -eq $relativePath
        }
    )
    if ($manifestRow.Count -ne 1) {
        throw "The P0.19 manifest does not contain exactly one '$relativePath' record."
    }

    $inputPath = Join-Path $SourceDirectory $relativePath
    if (-not (Test-Path -LiteralPath $inputPath -PathType Leaf)) {
        throw "A version-pinned WebRTC build metadata file is missing: $relativePath"
    }

    $file = Get-Item -LiteralPath $inputPath
    $hash = (Get-FileHash -LiteralPath $inputPath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ([int64]$file.Length -ne [int64]$manifestRow[0].MemberSizeBytes -or
        $hash -ne ([string]$manifestRow[0].MemberSha256).ToLowerInvariant()) {
        throw "WebRTC build metadata no longer matches the verified P0.19 archive manifest: $relativePath"
    }
}

$dumpbinLines = @(Get-Content -LiteralPath $StaticLibraryMembersPath)
$archiveMembers = New-Object System.Collections.Generic.List[object]
foreach ($line in $dumpbinLines) {
    $trimmed = $line.Trim()
    $memberText = $null

    if ($trimmed -match '(?i)\((?<wrapped>[^()]+\.obj)\)\s*

    if (-not [string]::IsNullOrWhiteSpace($memberText)) {
        $archiveMembers.Add([pscustomobject]@{
            ArchiveMemberIndex = $archiveMembers.Count + 1
            ArchiveMember = $memberText
            ArchiveMemberLeaf = Get-LeafName -Path $memberText
        })
    }
}
if ($archiveMembers.Count -eq 0) {
    throw "No .obj member names could be parsed from the P0.20 LIB.exe /LIST output."
}
if ($libraryInfoRow.PSObject.Properties.Name -contains "ArchiveMemberCount" -and
    -not [string]::IsNullOrWhiteSpace([string]$libraryInfoRow.ArchiveMemberCount) -and
    $archiveMembers.Count -ne [int]$libraryInfoRow.ArchiveMemberCount) {
    throw "P0.20 LIB.exe member count ($($archiveMembers.Count)) differs from metadata count ($($libraryInfoRow.ArchiveMemberCount))."
}

$ninjaCommand = Get-Command "ninja.exe" -ErrorAction SilentlyContinue
$ninjaPath = $null
if ($null -ne $ninjaCommand) {
    $ninjaPath = $ninjaCommand.Source
}
if ([string]::IsNullOrWhiteSpace($ninjaPath)) {
    $ninjaCommand = Get-Command "ninja" -ErrorAction SilentlyContinue
    if ($null -ne $ninjaCommand) {
        $ninjaPath = $ninjaCommand.Source
    }
}
if ([string]::IsNullOrWhiteSpace($ninjaPath) -or -not (Test-Path -LiteralPath $ninjaPath -PathType Leaf)) {
    throw "ninja.exe is required to query the version-pinned WebRTC build graphs, but it was not found on PATH."
}

$ninjaVersionOutput = @(& $ninjaPath --version 2>&1)
$ninjaVersionExitCode = $LASTEXITCODE
if ($ninjaVersionExitCode -ne 0) {
    throw "Could not read the installed Ninja version: $($ninjaVersionOutput -join ' ')"
}
$ninjaVersion = ($ninjaVersionOutput -join " ").Trim()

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
            throw "Ninja target enumeration failed for '$graphName' (exit $targetExitCode): $($targetLines -join ' ')"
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
            throw "Ninja command extraction failed for '$graphName' (exit $commandExitCode): $($commandLines -join ' ')"
        }

        foreach ($commandLine in $commandLines) {
            $objectOutputs = @(Get-OutputObjectPaths -CommandLine $commandLine)
            if ($objectOutputs.Count -eq 0) {
                continue
            }

            $sourceInputs = @(Get-SourceInputPaths -CommandLine $commandLine)
            foreach ($objectOutput in $objectOutputs) {
                $compileRecords.Add([pscustomobject]@{
                    BuildGraph = $graphName
                    ObjectOutput = $objectOutput
                    ObjectLeaf = Get-LeafName -Path $objectOutput
                    SourceInputCount = $sourceInputs.Count
                    SourceInputs = ($sourceInputs -join ";")
                    SourceEvidence = if ($sourceInputs.Count -gt 0) { "COMMAND_LINE_PATH_CANDIDATE" } else { "NO_SOURCE_PATH_EXPOSED" }
                })
            }
        }

        $graphSummaries.Add([pscustomobject]@{
            BuildGraph = $graphName
            TargetLines = $targetLines.Count
            ObjectTargets = @($targetRecords | Where-Object { $_.BuildGraph -eq $graphName }).Count
            CommandLines = $commandLines.Count
            ObjectCompileCommands = @($compileRecords | Where-Object { $_.BuildGraph -eq $graphName }).Count
            TargetOutputSha256 = (Get-FileHash -LiteralPath $targetOutputPath -Algorithm SHA256).Hash.ToLowerInvariant()
        })
    }
}
finally {
    Pop-Location
}

$crosswalk = New-Object System.Collections.Generic.List[object]
foreach ($member in $archiveMembers) {
    $targetMatches = @(
        $targetRecords | Where-Object {
            $_.TargetLeaf -ieq $member.ArchiveMemberLeaf
        }
    )
    $compileMatches = @(
        $compileRecords | Where-Object {
            $_.ObjectLeaf -ieq $member.ArchiveMemberLeaf
        }
    )
    $targetKeys = @(
        $targetMatches | ForEach-Object { "$($_.BuildGraph)|$($_.Target)" } | Sort-Object -Unique
    )
    $compileKeys = @(
        $compileMatches | ForEach-Object { "$($_.BuildGraph)|$($_.ObjectOutput)" } | Sort-Object -Unique
    )
    $sourceInputs = @(
        $compileMatches |
            ForEach-Object { $_.SourceInputs -split ";" } |
            Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
            Sort-Object -Unique
    )
    $graphs = @(
        @($targetMatches | Select-Object -ExpandProperty BuildGraph) +
        @($compileMatches | Select-Object -ExpandProperty BuildGraph) |
            Sort-Object -Unique
    )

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

    $crosswalk.Add([pscustomobject]@{
        ArchiveMemberIndex = $member.ArchiveMemberIndex
        ArchiveMember = $member.ArchiveMember
        ArchiveMemberLeaf = $member.ArchiveMemberLeaf
        BuildGraphMatchCount = $targetKeys.Count
        CompileCommandMatchCount = $compileKeys.Count
        BuildGraphs = ($graphs -join ";")
        CandidateObjectTargets = @($targetMatches | ForEach-Object { $_.Target } | Sort-Object -Unique) -join ";"
        CandidateCompileOutputs = @($compileMatches | ForEach-Object { $_.ObjectOutput } | Sort-Object -Unique) -join ";"
        CandidateSourceInputs = ($sourceInputs -join ";")
        MappingStatus = $mappingStatus
        EvidenceBoundary = "Ninja command-line path candidate only; no source file bytes or upstream license scope are proven by this row."
    })
}

$targetsCsvPath = Join-Path $OutputDirectory "webrtc-ninja-object-targets.csv"
$targetRecords |
    Sort-Object BuildGraph, Target |
    Export-Csv -LiteralPath $targetsCsvPath -NoTypeInformation -Encoding UTF8

$commandsCsvPath = Join-Path $OutputDirectory "webrtc-ninja-object-compile-commands.csv"
$compileRecords |
    Sort-Object BuildGraph, ObjectOutput |
    Export-Csv -LiteralPath $commandsCsvPath -NoTypeInformation -Encoding UTF8

$crosswalkCsvPath = Join-Path $OutputDirectory "webrtc-static-member-buildgraph-crosswalk.csv"
$crosswalk |
    Export-Csv -LiteralPath $crosswalkCsvPath -NoTypeInformation -Encoding UTF8

$graphSummaryCsvPath = Join-Path $OutputDirectory "webrtc-ninja-graph-summary.csv"
$graphSummaries |
    Export-Csv -LiteralPath $graphSummaryCsvPath -NoTypeInformation -Encoding UTF8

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
    "- Members with a command-line source-path candidate: $matched",
    "- Members matched without an exposed source path: $targetOnly",
    "- Members with ambiguous graph matches: $ambiguous",
    "- Members with no graph match: $unmatched",
    "- Compile-command rows with no source-path candidate: $withNoSources",
    "",
    "The crosswalk correlates COFF archive member leaf names with output target and compile-command object paths exposed by the two archive-contained Ninja build graphs. It is a heuristic name-based join. It does not prove that a matching object was linked into the application, that the command input is the complete transitive source set, that source bytes match a particular upstream commit, or that a package/license mapping is complete.",
    "",
    "Source paths are preserved as declared command-line candidates. The source files themselves are not included in the prebuilt archive and were not independently fetched or hashed by this task.",
    "",
    "A no-match row is not proof that an archive member is third-party or unknown; it can result from generated objects, response-file-based commands, naming differences, graph scope or build rules not represented in these two files.",
    "",
    "This report does not decide project licensing, third-party notices, license compatibility or redistribution approval."
)
Set-Content -LiteralPath $summaryPath -Value $summaryLines -Encoding UTF8

$reviewMetadata = Join-Path $reviewDirectory "archive-metadata"
New-Item -ItemType Directory -Path $reviewMetadata -Force | Out-Null
foreach ($relativePath in $verifiedMetadata) {
    Copy-Item -LiteralPath (Join-Path $SourceDirectory $relativePath) -Destination (Join-Path $reviewMetadata ([System.IO.Path]::GetFileName($relativePath))) -Force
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
    Copy-Item -LiteralPath $file.Source -Destination (Join-Path $reviewDirectory $file.Name) -Force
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
$reviewFilesForHash = @(
    Get-ChildItem -LiteralPath $reviewDirectory -File -Recurse |
        Where-Object { $_.Name -ne "review-package-sha256.csv" } |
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

Write-Host "[PASS] Parsed $($archiveMembers.Count) COFF archive members from the P0.20 LIB.exe /LIST output."
Write-Host "[PASS] Queried both verified Ninja graphs with Ninja $ninjaVersion."
Write-Host "[PASS] Crosswalk: command-source candidates=$matched; target-only=$targetOnly; ambiguous=$ambiguous; unmatched=$unmatched."
Write-Host "[PASS] Created a compact, SHA-256-indexed WebRTC provenance review package at $reviewDirectory."
) {
        $memberText = $matches["wrapped"]
    }
    elseif ($trimmed -match '(?i)^(?<plain>.+?\.obj)\s*

    if (-not [string]::IsNullOrWhiteSpace($memberText)) {
        $archiveMembers.Add([pscustomobject]@{
            ArchiveMemberIndex = $archiveMembers.Count + 1
            ArchiveMember = $memberText
            ArchiveMemberLeaf = Get-LeafName -Path $memberText
        })
    }
}
if ($archiveMembers.Count -eq 0) {
    throw "No .obj member names could be parsed from the P0.20 dumpbin /LIST output."
}

$ninjaCommand = Get-Command "ninja.exe" -ErrorAction SilentlyContinue
$ninjaPath = $null
if ($null -ne $ninjaCommand) {
    $ninjaPath = $ninjaCommand.Source
}
if ([string]::IsNullOrWhiteSpace($ninjaPath)) {
    $ninjaCommand = Get-Command "ninja" -ErrorAction SilentlyContinue
    if ($null -ne $ninjaCommand) {
        $ninjaPath = $ninjaCommand.Source
    }
}
if ([string]::IsNullOrWhiteSpace($ninjaPath) -or -not (Test-Path -LiteralPath $ninjaPath -PathType Leaf)) {
    throw "ninja.exe is required to query the version-pinned WebRTC build graphs, but it was not found on PATH."
}

$ninjaVersionOutput = @(& $ninjaPath --version 2>&1)
$ninjaVersionExitCode = $LASTEXITCODE
if ($ninjaVersionExitCode -ne 0) {
    throw "Could not read the installed Ninja version: $($ninjaVersionOutput -join ' ')"
}
$ninjaVersion = ($ninjaVersionOutput -join " ").Trim()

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
            throw "Ninja target enumeration failed for '$graphName' (exit $targetExitCode): $($targetLines -join ' ')"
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
            throw "Ninja command extraction failed for '$graphName' (exit $commandExitCode): $($commandLines -join ' ')"
        }

        foreach ($commandLine in $commandLines) {
            $objectOutputs = @(Get-OutputObjectPaths -CommandLine $commandLine)
            if ($objectOutputs.Count -eq 0) {
                continue
            }

            $sourceInputs = @(Get-SourceInputPaths -CommandLine $commandLine)
            foreach ($objectOutput in $objectOutputs) {
                $compileRecords.Add([pscustomobject]@{
                    BuildGraph = $graphName
                    ObjectOutput = $objectOutput
                    ObjectLeaf = Get-LeafName -Path $objectOutput
                    SourceInputCount = $sourceInputs.Count
                    SourceInputs = ($sourceInputs -join ";")
                    SourceEvidence = if ($sourceInputs.Count -gt 0) { "COMMAND_LINE_PATH_CANDIDATE" } else { "NO_SOURCE_PATH_EXPOSED" }
                })
            }
        }

        $graphSummaries.Add([pscustomobject]@{
            BuildGraph = $graphName
            TargetLines = $targetLines.Count
            ObjectTargets = @($targetRecords | Where-Object { $_.BuildGraph -eq $graphName }).Count
            CommandLines = $commandLines.Count
            ObjectCompileCommands = @($compileRecords | Where-Object { $_.BuildGraph -eq $graphName }).Count
            TargetOutputSha256 = (Get-FileHash -LiteralPath $targetOutputPath -Algorithm SHA256).Hash.ToLowerInvariant()
        })
    }
}
finally {
    Pop-Location
}

$crosswalk = New-Object System.Collections.Generic.List[object]
foreach ($member in $archiveMembers) {
    $targetMatches = @(
        $targetRecords | Where-Object {
            $_.TargetLeaf -ieq $member.ArchiveMemberLeaf
        }
    )
    $compileMatches = @(
        $compileRecords | Where-Object {
            $_.ObjectLeaf -ieq $member.ArchiveMemberLeaf
        }
    )
    $targetKeys = @(
        $targetMatches | ForEach-Object { "$($_.BuildGraph)|$($_.Target)" } | Sort-Object -Unique
    )
    $compileKeys = @(
        $compileMatches | ForEach-Object { "$($_.BuildGraph)|$($_.ObjectOutput)" } | Sort-Object -Unique
    )
    $sourceInputs = @(
        $compileMatches |
            ForEach-Object { $_.SourceInputs -split ";" } |
            Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
            Sort-Object -Unique
    )
    $graphs = @(
        @($targetMatches | Select-Object -ExpandProperty BuildGraph) +
        @($compileMatches | Select-Object -ExpandProperty BuildGraph) |
            Sort-Object -Unique
    )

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

    $crosswalk.Add([pscustomobject]@{
        ArchiveMemberIndex = $member.ArchiveMemberIndex
        ArchiveMember = $member.ArchiveMember
        ArchiveMemberLeaf = $member.ArchiveMemberLeaf
        BuildGraphMatchCount = $targetKeys.Count
        CompileCommandMatchCount = $compileKeys.Count
        BuildGraphs = ($graphs -join ";")
        CandidateObjectTargets = @($targetMatches | ForEach-Object { $_.Target } | Sort-Object -Unique) -join ";"
        CandidateCompileOutputs = @($compileMatches | ForEach-Object { $_.ObjectOutput } | Sort-Object -Unique) -join ";"
        CandidateSourceInputs = ($sourceInputs -join ";")
        MappingStatus = $mappingStatus
        EvidenceBoundary = "Ninja command-line path candidate only; no source file bytes or upstream license scope are proven by this row."
    })
}

$targetsCsvPath = Join-Path $OutputDirectory "webrtc-ninja-object-targets.csv"
$targetRecords |
    Sort-Object BuildGraph, Target |
    Export-Csv -LiteralPath $targetsCsvPath -NoTypeInformation -Encoding UTF8

$commandsCsvPath = Join-Path $OutputDirectory "webrtc-ninja-object-compile-commands.csv"
$compileRecords |
    Sort-Object BuildGraph, ObjectOutput |
    Export-Csv -LiteralPath $commandsCsvPath -NoTypeInformation -Encoding UTF8

$crosswalkCsvPath = Join-Path $OutputDirectory "webrtc-static-member-buildgraph-crosswalk.csv"
$crosswalk |
    Export-Csv -LiteralPath $crosswalkCsvPath -NoTypeInformation -Encoding UTF8

$graphSummaryCsvPath = Join-Path $OutputDirectory "webrtc-ninja-graph-summary.csv"
$graphSummaries |
    Export-Csv -LiteralPath $graphSummaryCsvPath -NoTypeInformation -Encoding UTF8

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
    "- Members with a command-line source-path candidate: $matched",
    "- Members matched without an exposed source path: $targetOnly",
    "- Members with ambiguous graph matches: $ambiguous",
    "- Members with no graph match: $unmatched",
    "- Compile-command rows with no source-path candidate: $withNoSources",
    "",
    "The crosswalk correlates COFF archive member leaf names with output target and compile-command object paths exposed by the two archive-contained Ninja build graphs. It is a heuristic name-based join. It does not prove that a matching object was linked into the application, that the command input is the complete transitive source set, that source bytes match a particular upstream commit, or that a package/license mapping is complete.",
    "",
    "Source paths are preserved as declared command-line candidates. The source files themselves are not included in the prebuilt archive and were not independently fetched or hashed by this task.",
    "",
    "A no-match row is not proof that an archive member is third-party or unknown; it can result from generated objects, response-file-based commands, naming differences, graph scope or build rules not represented in these two files.",
    "",
    "This report does not decide project licensing, third-party notices, license compatibility or redistribution approval."
)
Set-Content -LiteralPath $summaryPath -Value $summaryLines -Encoding UTF8

$reviewMetadata = Join-Path $reviewDirectory "archive-metadata"
New-Item -ItemType Directory -Path $reviewMetadata -Force | Out-Null
foreach ($relativePath in $verifiedMetadata) {
    Copy-Item -LiteralPath (Join-Path $SourceDirectory $relativePath) -Destination (Join-Path $reviewMetadata ([System.IO.Path]::GetFileName($relativePath))) -Force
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
    Copy-Item -LiteralPath $file.Source -Destination (Join-Path $reviewDirectory $file.Name) -Force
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
$reviewFilesForHash = @(
    Get-ChildItem -LiteralPath $reviewDirectory -File -Recurse |
        Where-Object { $_.Name -ne "review-package-sha256.csv" } |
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

Write-Host "[PASS] Parsed $($archiveMembers.Count) COFF archive members from the P0.20 dumpbin listing."
Write-Host "[PASS] Queried both verified Ninja graphs with Ninja $ninjaVersion."
Write-Host "[PASS] Crosswalk: command-source candidates=$matched; target-only=$targetOnly; ambiguous=$ambiguous; unmatched=$unmatched."
Write-Host "[PASS] Created a compact, SHA-256-indexed WebRTC provenance review package at $reviewDirectory."
) {
        $memberText = $matches["plain"].Trim().Trim('"')
    }

    if (-not [string]::IsNullOrWhiteSpace($memberText)) {
        $archiveMembers.Add([pscustomobject]@{
            ArchiveMemberIndex = $archiveMembers.Count + 1
            ArchiveMember = $memberText
            ArchiveMemberLeaf = Get-LeafName -Path $memberText
        })
    }
}
if ($archiveMembers.Count -eq 0) {
    throw "No .obj member names could be parsed from the P0.20 dumpbin /LIST output."
}

$ninjaCommand = Get-Command "ninja.exe" -ErrorAction SilentlyContinue
$ninjaPath = $null
if ($null -ne $ninjaCommand) {
    $ninjaPath = $ninjaCommand.Source
}
if ([string]::IsNullOrWhiteSpace($ninjaPath)) {
    $ninjaCommand = Get-Command "ninja" -ErrorAction SilentlyContinue
    if ($null -ne $ninjaCommand) {
        $ninjaPath = $ninjaCommand.Source
    }
}
if ([string]::IsNullOrWhiteSpace($ninjaPath) -or -not (Test-Path -LiteralPath $ninjaPath -PathType Leaf)) {
    throw "ninja.exe is required to query the version-pinned WebRTC build graphs, but it was not found on PATH."
}

$ninjaVersionOutput = @(& $ninjaPath --version 2>&1)
$ninjaVersionExitCode = $LASTEXITCODE
if ($ninjaVersionExitCode -ne 0) {
    throw "Could not read the installed Ninja version: $($ninjaVersionOutput -join ' ')"
}
$ninjaVersion = ($ninjaVersionOutput -join " ").Trim()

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
            throw "Ninja target enumeration failed for '$graphName' (exit $targetExitCode): $($targetLines -join ' ')"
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
            throw "Ninja command extraction failed for '$graphName' (exit $commandExitCode): $($commandLines -join ' ')"
        }

        foreach ($commandLine in $commandLines) {
            $objectOutputs = @(Get-OutputObjectPaths -CommandLine $commandLine)
            if ($objectOutputs.Count -eq 0) {
                continue
            }

            $sourceInputs = @(Get-SourceInputPaths -CommandLine $commandLine)
            foreach ($objectOutput in $objectOutputs) {
                $compileRecords.Add([pscustomobject]@{
                    BuildGraph = $graphName
                    ObjectOutput = $objectOutput
                    ObjectLeaf = Get-LeafName -Path $objectOutput
                    SourceInputCount = $sourceInputs.Count
                    SourceInputs = ($sourceInputs -join ";")
                    SourceEvidence = if ($sourceInputs.Count -gt 0) { "COMMAND_LINE_PATH_CANDIDATE" } else { "NO_SOURCE_PATH_EXPOSED" }
                })
            }
        }

        $graphSummaries.Add([pscustomobject]@{
            BuildGraph = $graphName
            TargetLines = $targetLines.Count
            ObjectTargets = @($targetRecords | Where-Object { $_.BuildGraph -eq $graphName }).Count
            CommandLines = $commandLines.Count
            ObjectCompileCommands = @($compileRecords | Where-Object { $_.BuildGraph -eq $graphName }).Count
            TargetOutputSha256 = (Get-FileHash -LiteralPath $targetOutputPath -Algorithm SHA256).Hash.ToLowerInvariant()
        })
    }
}
finally {
    Pop-Location
}

$crosswalk = New-Object System.Collections.Generic.List[object]
foreach ($member in $archiveMembers) {
    $targetMatches = @(
        $targetRecords | Where-Object {
            $_.TargetLeaf -ieq $member.ArchiveMemberLeaf
        }
    )
    $compileMatches = @(
        $compileRecords | Where-Object {
            $_.ObjectLeaf -ieq $member.ArchiveMemberLeaf
        }
    )
    $targetKeys = @(
        $targetMatches | ForEach-Object { "$($_.BuildGraph)|$($_.Target)" } | Sort-Object -Unique
    )
    $compileKeys = @(
        $compileMatches | ForEach-Object { "$($_.BuildGraph)|$($_.ObjectOutput)" } | Sort-Object -Unique
    )
    $sourceInputs = @(
        $compileMatches |
            ForEach-Object { $_.SourceInputs -split ";" } |
            Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
            Sort-Object -Unique
    )
    $graphs = @(
        @($targetMatches | Select-Object -ExpandProperty BuildGraph) +
        @($compileMatches | Select-Object -ExpandProperty BuildGraph) |
            Sort-Object -Unique
    )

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

    $crosswalk.Add([pscustomobject]@{
        ArchiveMemberIndex = $member.ArchiveMemberIndex
        ArchiveMember = $member.ArchiveMember
        ArchiveMemberLeaf = $member.ArchiveMemberLeaf
        BuildGraphMatchCount = $targetKeys.Count
        CompileCommandMatchCount = $compileKeys.Count
        BuildGraphs = ($graphs -join ";")
        CandidateObjectTargets = @($targetMatches | ForEach-Object { $_.Target } | Sort-Object -Unique) -join ";"
        CandidateCompileOutputs = @($compileMatches | ForEach-Object { $_.ObjectOutput } | Sort-Object -Unique) -join ";"
        CandidateSourceInputs = ($sourceInputs -join ";")
        MappingStatus = $mappingStatus
        EvidenceBoundary = "Ninja command-line path candidate only; no source file bytes or upstream license scope are proven by this row."
    })
}

$targetsCsvPath = Join-Path $OutputDirectory "webrtc-ninja-object-targets.csv"
$targetRecords |
    Sort-Object BuildGraph, Target |
    Export-Csv -LiteralPath $targetsCsvPath -NoTypeInformation -Encoding UTF8

$commandsCsvPath = Join-Path $OutputDirectory "webrtc-ninja-object-compile-commands.csv"
$compileRecords |
    Sort-Object BuildGraph, ObjectOutput |
    Export-Csv -LiteralPath $commandsCsvPath -NoTypeInformation -Encoding UTF8

$crosswalkCsvPath = Join-Path $OutputDirectory "webrtc-static-member-buildgraph-crosswalk.csv"
$crosswalk |
    Export-Csv -LiteralPath $crosswalkCsvPath -NoTypeInformation -Encoding UTF8

$graphSummaryCsvPath = Join-Path $OutputDirectory "webrtc-ninja-graph-summary.csv"
$graphSummaries |
    Export-Csv -LiteralPath $graphSummaryCsvPath -NoTypeInformation -Encoding UTF8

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
    "- Members with a command-line source-path candidate: $matched",
    "- Members matched without an exposed source path: $targetOnly",
    "- Members with ambiguous graph matches: $ambiguous",
    "- Members with no graph match: $unmatched",
    "- Compile-command rows with no source-path candidate: $withNoSources",
    "",
    "The crosswalk correlates COFF archive member leaf names with output target and compile-command object paths exposed by the two archive-contained Ninja build graphs. It is a heuristic name-based join. It does not prove that a matching object was linked into the application, that the command input is the complete transitive source set, that source bytes match a particular upstream commit, or that a package/license mapping is complete.",
    "",
    "Source paths are preserved as declared command-line candidates. The source files themselves are not included in the prebuilt archive and were not independently fetched or hashed by this task.",
    "",
    "A no-match row is not proof that an archive member is third-party or unknown; it can result from generated objects, response-file-based commands, naming differences, graph scope or build rules not represented in these two files.",
    "",
    "This report does not decide project licensing, third-party notices, license compatibility or redistribution approval."
)
Set-Content -LiteralPath $summaryPath -Value $summaryLines -Encoding UTF8

$reviewMetadata = Join-Path $reviewDirectory "archive-metadata"
New-Item -ItemType Directory -Path $reviewMetadata -Force | Out-Null
foreach ($relativePath in $verifiedMetadata) {
    Copy-Item -LiteralPath (Join-Path $SourceDirectory $relativePath) -Destination (Join-Path $reviewMetadata ([System.IO.Path]::GetFileName($relativePath))) -Force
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
    Copy-Item -LiteralPath $file.Source -Destination (Join-Path $reviewDirectory $file.Name) -Force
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
$reviewFilesForHash = @(
    Get-ChildItem -LiteralPath $reviewDirectory -File -Recurse |
        Where-Object { $_.Name -ne "review-package-sha256.csv" } |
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

Write-Host "[PASS] Parsed $($archiveMembers.Count) COFF archive members from the P0.20 dumpbin listing."
Write-Host "[PASS] Queried both verified Ninja graphs with Ninja $ninjaVersion."
Write-Host "[PASS] Crosswalk: command-source candidates=$matched; target-only=$targetOnly; ambiguous=$ambiguous; unmatched=$unmatched."
Write-Host "[PASS] Created a compact, SHA-256-indexed WebRTC provenance review package at $reviewDirectory."
