[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$SourceEvidencePath,
    [Parameter(Mandatory = $true)][string]$OutputDirectory,
    [string]$SourceRoot,
    [string]$GitRemoteUrl
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force

$SourceRepository = "livekit/libwebrtc"
$SourceCommit = "a545de45259b47dfac5f3635863e47cb601f1bb2"
$RawBaseUrl = "https://raw.githubusercontent.com/$SourceRepository/$SourceCommit"
if ([string]::IsNullOrWhiteSpace($GitRemoteUrl)) {
    $GitRemoteUrl = "https://github.com/$SourceRepository.git"
}
$ExpectedSources = @(
    [pscustomobject]@{ Path = "modules/desktop_capture/cropping_window_capturer_win.cc"; GitBlobSha1 = "7ea6c8526b351e0e9dff092515a8583bb6d59767" },
    [pscustomobject]@{ Path = "modules/desktop_capture/win/dxgi_duplicator_controller.cc"; GitBlobSha1 = "a140029d783406d43926da9a81460af9925e07fa" },
    [pscustomobject]@{ Path = "modules/desktop_capture/win/full_screen_win_application_handler.cc"; GitBlobSha1 = "3802f186bce10e856f69aea4fdddbfbb22912f53" },
    [pscustomobject]@{ Path = "modules/desktop_capture/win/dxgi_desktop_frame.cc"; GitBlobSha1 = "2a929c373d6315bc6e2e9fbd3f142602a7e720b9" },
    [pscustomobject]@{ Path = "modules/desktop_capture/win/wgc_capture_session.cc"; GitBlobSha1 = "9a887d7c0edcc89299b9867de0c918eee1c3be2a" }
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

function Get-SourceBytes {
    param(
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [Parameter(Mandatory = $true)][string]$DestinationPath
    )

    if (-not [string]::IsNullOrWhiteSpace($SourceRoot)) {
        $localPath = Join-Path ([System.IO.Path]::GetFullPath($SourceRoot)) $RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $localPath -PathType Leaf)) {
            throw "Fixture source file is missing: $localPath"
        }
        return [System.IO.File]::ReadAllBytes($localPath)
    }

    # Fetch the immutable Git commit through the shared retrying transport helper,
    # then read the exact blob from its local object store. Do not depend on the
    # separately rate-limited raw.githubusercontent.com content cache.
    $sourceRecord = Get-PinnedGitSourceFile -Repository $SourceRepository -Commit $SourceCommit -Path $RelativePath -Destination $DestinationPath -GitRemoteUrl $GitRemoteUrl
    if ($sourceRecord.ExpectedGitBlobSha1 -cne $sourceRecord.ActualGitBlobSha1) {
        throw "Pinned Git source helper returned a mismatched blob for '$RelativePath'."
    }
    return [System.IO.File]::ReadAllBytes($DestinationPath)
}

if (-not (Test-Path -LiteralPath $SourceEvidencePath -PathType Leaf)) {
    throw "P0.24 source evidence CSV not found: $SourceEvidencePath"
}
$sourceEvidence = @(Import-Csv -LiteralPath $SourceEvidencePath)
if ($sourceEvidence.Count -ne 8) {
    throw "Expected eight P0.24 source/legal evidence rows; found $($sourceEvidence.Count)."
}
$selectedEvidence = @($sourceEvidence | Where-Object { $_.EvidenceType -eq "SELECTED_SOURCE_FILE" })
if ($selectedEvidence.Count -ne 5) {
    throw "Expected five selected source-file evidence rows; found $($selectedEvidence.Count)."
}

$evidenceByPath = @{}
foreach ($record in $selectedEvidence) {
    $path = [string]$record.SourcePath
    if ($evidenceByPath.ContainsKey($path)) {
        throw "P0.24 source evidence contains duplicate source path '$path'."
    }
    $evidenceByPath[$path] = $record
}
$expectedPaths = @($ExpectedSources | ForEach-Object { $_.Path } | Sort-Object)
$actualPaths = @($evidenceByPath.Keys | Sort-Object)
if (($actualPaths -join [System.Environment]::NewLine) -cne ($expectedPaths -join [System.Environment]::NewLine)) {
    throw "P0.24 source evidence does not identify the exact five pinned source paths."
}

if (-not [string]::IsNullOrWhiteSpace($SourceRoot)) {
    $SourceRoot = [System.IO.Path]::GetFullPath($SourceRoot)
    if (-not (Test-Path -LiteralPath $SourceRoot -PathType Container)) {
        throw "Fixture source root is not a directory: $SourceRoot"
    }
}

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-selected-source-includes-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null
$includeRecords = New-Object System.Collections.Generic.List[object]
$sourceSummary = New-Object System.Collections.Generic.List[object]

try {
    foreach ($expected in $ExpectedSources) {
        $relativePath = [string]$expected.Path
        $evidence = $evidenceByPath[$relativePath]
        if ([string]$evidence.SourceRepository -cne $SourceRepository -or [string]$evidence.SourceCommit -cne $SourceCommit) {
            throw "P0.24 source evidence is not pinned to $SourceRepository@$SourceCommit for '$relativePath'."
        }

        $expectedUrl = "$RawBaseUrl/$relativePath"
        if ([string]$evidence.SourceUrl -cne $expectedUrl) {
            throw "P0.24 immutable source URL mismatch for '$relativePath'. Expected '$expectedUrl'."
        }

        $downloadPath = Join-Path $tempRoot ([guid]::NewGuid().ToString("N") + ".bin")
        $bytes = Get-SourceBytes -RelativePath $relativePath -DestinationPath $downloadPath
        $gitBlobSha1 = Get-GitBlobSha1 -ContentBytes $bytes
        $sha256 = (ConvertTo-HexString -Bytes ([System.Security.Cryptography.SHA256]::HashData($bytes)))
        if ([int64]$bytes.Length -ne [int64]$evidence.SizeBytes) {
            throw "P0.24 file size mismatch for '$relativePath'. Evidence says $($evidence.SizeBytes); downloaded bytes contain $($bytes.Length)."
        }
        if ($sha256 -cne [string]$evidence.Sha256) {
            throw "P0.24 SHA-256 mismatch for '$relativePath'."
        }
        if ($gitBlobSha1 -cne [string]$evidence.GitBlobSha1) {
            throw "P0.24 Git blob SHA-1 mismatch for '$relativePath'."
        }
        if ([string]::IsNullOrWhiteSpace($SourceRoot) -and $gitBlobSha1 -cne [string]$expected.GitBlobSha1) {
            throw "Immutable upstream Git blob identity mismatch for '$relativePath'."
        }

        try {
            $text = [System.Text.UTF8Encoding]::new($false, $true).GetString($bytes)
        }
        catch {
            throw "Selected source file '$relativePath' is not valid UTF-8: $($_.Exception.Message)"
        }
        $lines = [System.Text.RegularExpressions.Regex]::Split($text, "\r\n|\n|\r")
        $conditionStack = New-Object System.Collections.Generic.List[string]
        $fileIncludes = New-Object System.Collections.Generic.List[object]

        for ($lineIndex = 0; $lineIndex -lt $lines.Length; $lineIndex++) {
            $line = [string]$lines[$lineIndex]
            $trimmed = $line.Trim()
            $conditionMatch = [regex]::Match($line, '^\s*#\s*(?<name>if|ifdef|ifndef|elif|else|endif)\b(?<tail>.*)$')
            if ($conditionMatch.Success) {
                $conditionName = [string]$conditionMatch.Groups["name"].Value
                $conditionTail = [string]$conditionMatch.Groups["tail"].Value.Trim()
                if ($conditionName -in @("if", "ifdef", "ifndef")) {
                    $conditionStack.Add(("#" + $conditionName + " " + $conditionTail).Trim())
                }
                elseif ($conditionName -in @("elif", "else")) {
                    if ($conditionStack.Count -eq 0) {
                        throw "Unbalanced #$conditionName directive in '$relativePath' at line $($lineIndex + 1)."
                    }
                    $last = $conditionStack[$conditionStack.Count - 1]
                    $conditionStack[$conditionStack.Count - 1] = "$last => #$conditionName $conditionTail".Trim()
                }
                elseif ($conditionName -eq "endif") {
                    if ($conditionStack.Count -eq 0) {
                        throw "Unbalanced #endif directive in '$relativePath' at line $($lineIndex + 1)."
                    }
                    $conditionStack.RemoveAt($conditionStack.Count - 1)
                }
                continue
            }

            $includeMatch = [regex]::Match($line, '^\s*#\s*(?<directive>include(?:_next)?)\s+(?<operand>.*?)\s*$')
            if (-not $includeMatch.Success) {
                continue
            }

            $directive = [string]$includeMatch.Groups["directive"].Value
            $operand = [string]$includeMatch.Groups["operand"].Value.Trim()
            $includeForm = "MACRO_OR_UNRESOLVED"
            $includePath = ""
            $delimiter = ""

            $quotedMatch = [regex]::Match($operand, '^\s*"(?<path>(?:\\.|[^"\\])*)"\s*(?://.*|/\*.*\*/)?\s*$')
            $angleMatch = [regex]::Match($operand, '^\s*<(?<path>[^>]+)>\s*(?://.*|/\*.*\*/)?\s*$')
            if ($quotedMatch.Success) {
                $includeForm = "QUOTED"
                $includePath = [string]$quotedMatch.Groups["path"].Value
                $delimiter = "DOUBLE_QUOTE"
            }
            elseif ($angleMatch.Success) {
                $includeForm = "ANGLE"
                $includePath = [string]$angleMatch.Groups["path"].Value
                $delimiter = "ANGLE_BRACKET"
            }

            $record = [pscustomobject]@{
                SourcePath = $relativePath
                SourceGitBlobSha1 = $gitBlobSha1
                SourceSha256 = $sha256
                IncludeSequence = $includeRecords.Count + 1
                LineNumber = $lineIndex + 1
                Directive = $directive.ToUpperInvariant()
                IncludeForm = $includeForm
                Delimiter = $delimiter
                IncludePath = $includePath
                RawOperand = $operand
                ConditionalDepth = $conditionStack.Count
                ConditionContext = ($conditionStack -join " > ")
                RawDirective = $trimmed
                ResolutionStatus = "NOT_RESOLVED"
                EvidenceScope = "TEXTUAL_DIRECTIVE_ONLY"
            }
            $includeRecords.Add($record)
            $fileIncludes.Add($record)
        }

        if ($conditionStack.Count -ne 0) {
            throw "Unclosed preprocessor condition stack in '$relativePath'."
        }
        if ($fileIncludes.Count -eq 0) {
            throw "No textual #include directives found in selected source '$relativePath'."
        }

        $sourceSummary.Add([pscustomobject]@{
            SourcePath = $relativePath
            SourceGitBlobSha1 = $gitBlobSha1
            SourceSha256 = $sha256
            SizeBytes = [int64]$bytes.Length
            IncludeDirectiveCount = $fileIncludes.Count
            QuotedIncludeCount = @($fileIncludes | Where-Object { $_.IncludeForm -eq "QUOTED" }).Count
            AngleIncludeCount = @($fileIncludes | Where-Object { $_.IncludeForm -eq "ANGLE" }).Count
            MacroOrUnresolvedCount = @($fileIncludes | Where-Object { $_.IncludeForm -eq "MACRO_OR_UNRESOLVED" }).Count
            ConditionalIncludeCount = @($fileIncludes | Where-Object { $_.ConditionalDepth -gt 0 }).Count
            IncludeNextCount = @($fileIncludes | Where-Object { $_.Directive -eq "INCLUDE_NEXT" }).Count
        })
    }
}
finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force
    }
    Clear-PinnedGitSourceStores
}

if ($includeRecords.Count -eq 0 -or $sourceSummary.Count -ne 5) {
    throw "Expected non-empty include evidence across five selected files."
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$csvPath = Join-Path $OutputDirectory "webrtc-selected-source-includes.csv"
$summaryCsvPath = Join-Path $OutputDirectory "webrtc-selected-source-include-summary.csv"
$summaryPath = Join-Path $OutputDirectory "webrtc-selected-source-include-summary.md"
$includeRecords | Export-Csv -LiteralPath $csvPath -NoTypeInformation -Encoding UTF8
$sourceSummary | Export-Csv -LiteralPath $summaryCsvPath -NoTypeInformation -Encoding UTF8

$quotedCount = @($includeRecords | Where-Object { $_.IncludeForm -eq "QUOTED" }).Count
$angleCount = @($includeRecords | Where-Object { $_.IncludeForm -eq "ANGLE" }).Count
$macroCount = @($includeRecords | Where-Object { $_.IncludeForm -eq "MACRO_OR_UNRESOLVED" }).Count
$conditionalCount = @($includeRecords | Where-Object { $_.ConditionalDepth -gt 0 }).Count
$includeNextCount = @($includeRecords | Where-Object { $_.Directive -eq "INCLUDE_NEXT" }).Count
$summaryLines = @(
    "# P0.26 Selected WebRTC Source Include Inventory",
    "",
    "- Upstream repository: $SourceRepository",
    "- Immutable source commit: $SourceCommit",
    "- Selected translation units: $($sourceSummary.Count)",
    "- Textual include directive occurrences: $($includeRecords.Count)",
    "- Quoted includes: $quotedCount",
    "- Angle-bracket includes: $angleCount",
    "- Macro/unresolved include operands: $macroCount",
    "- Includes inside textual preprocessor conditional nesting: $conditionalCount",
    "- include_next directives: $includeNextCount",
    "",
    "## Per-file counts",
    ""
)
foreach ($item in $sourceSummary) {
    $summaryLines += "- $($item.SourcePath): $($item.IncludeDirectiveCount) directives ($($item.QuotedIncludeCount) quoted, $($item.AngleIncludeCount) angle, $($item.MacroOrUnresolvedCount) macro/unresolved, $($item.ConditionalIncludeCount) inside conditional blocks)"
}
$summaryLines += @(
    "",
    "## Interpretation",
    "",
    "This inventory records textual include directives exactly as present in the five P0.24 source files. It retains source line numbers, directive form, raw operand and surrounding textual preprocessor condition stack. All five files were re-downloaded from the immutable commit and their byte sizes, SHA-256 values and Git blob SHA-1 values were reconciled with P0.24 evidence.",
    "",
    "## Evidence boundaries",
    "",
    "- This is a lexical inventory of textual directives. It does not evaluate preprocessor conditions, macro expansion, include search paths, compiler-specific include semantics or generated headers.",
    "- Quoted versus angle-bracket syntax is recorded as written, not interpreted as proof that a path is project-local or system-provided.",
    "- ResolutionStatus is NOT_RESOLVED for every record. No transitive include closure, per-file depfile or active compiler dependency graph is claimed.",
    "- The object/source join remains the P0.23/P0.24/P0.25 evidence chain; this inventory does not prove that these exact source bytes were compiled into the archived objects.",
    "- Include directives are not license evidence and do not approve source completeness or redistribution."
)
Set-Content -LiteralPath $summaryPath -Value $summaryLines -Encoding UTF8

$reviewDirectory = Join-Path $OutputDirectory "review-package"
New-Item -ItemType Directory -Path $reviewDirectory -Force | Out-Null
Copy-Item -LiteralPath $csvPath -Destination (Join-Path $reviewDirectory "webrtc-selected-source-includes.csv") -Force
Copy-Item -LiteralPath $summaryCsvPath -Destination (Join-Path $reviewDirectory "webrtc-selected-source-include-summary.csv") -Force
Copy-Item -LiteralPath $summaryPath -Destination (Join-Path $reviewDirectory "webrtc-selected-source-include-summary.md") -Force

$hashManifestPath = Join-Path $reviewDirectory "review-package-sha256.csv"
$hashRecords = New-Object System.Collections.Generic.List[object]
$reviewFiles = @(Get-ChildItem -LiteralPath $reviewDirectory -File -Recurse | Where-Object { $_.FullName -ne $hashManifestPath } | Sort-Object FullName)
foreach ($file in $reviewFiles) {
    $relativePath = $file.FullName.Substring($reviewDirectory.Length).TrimStart([char]'\')
    $hashRecords.Add([pscustomobject]@{
        RelativePath = $relativePath.Replace("\", "/")
        SizeBytes = [int64]$file.Length
        Sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    })
}
$hashRecords | Export-Csv -LiteralPath $hashManifestPath -NoTypeInformation -Encoding UTF8

Write-Host "[PASS] Re-verified five P0.24 source files at $SourceCommit before parsing include directives."
Write-Host "[PASS] Recorded $($includeRecords.Count) textual #include directive occurrences across five translation units."
Write-Host "[PASS] Preserved preprocessor nesting and left include resolution explicitly NOT_RESOLVED."
Write-Host "[PASS] Refreshed compact WebRTC provenance package manifest with $($hashRecords.Count) files."
