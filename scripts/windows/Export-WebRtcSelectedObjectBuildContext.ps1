[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$NinjaRoot,
    [Parameter(Mandatory = $true)][string]$StaticMemberCrosswalkPath,
    [Parameter(Mandatory = $true)][string]$SelectedSourceCrosswalkPath,
    [Parameter(Mandatory = $true)][string]$SelectedSourceEvidencePath,
    [Parameter(Mandatory = $true)][string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$expectedMembers = @(
    "obj/modules/desktop_capture/desktop_capture/cropping_window_capturer_win.obj",
    "obj/modules/desktop_capture/desktop_capture/dxgi_duplicator_controller.obj",
    "obj/modules/desktop_capture/desktop_capture/full_screen_win_application_handler.obj",
    "obj/modules/desktop_capture/desktop_capture/dxgi_desktop_frame.obj",
    "obj/modules/desktop_capture/desktop_capture/wgc_capture_session.obj"
)

function ConvertTo-HexString {
    param([Parameter(Mandatory = $true)][byte[]]$Bytes)
    return [System.BitConverter]::ToString($Bytes).Replace("-", "").ToLowerInvariant()
}
function Get-Sha256 {
    param([Parameter(Mandatory = $true)][string]$Value)
    return ConvertTo-HexString -Bytes ([System.Security.Cryptography.SHA256]::HashData([System.Text.Encoding]::UTF8.GetBytes($Value)))
}
function Get-FileSha256 {
    param([Parameter(Mandatory = $true)][string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Split-NinjaTokens {
    param([string]$Value)
    if ([string]::IsNullOrWhiteSpace($Value)) { return @() }
    return @($Value.Trim() -split '\s+' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
}
function Normalize-SourceInput {
    param([Parameter(Mandatory = $true)][string]$Path)
    $normalized = $Path.Replace("\", "/").Trim()
    if ($normalized.StartsWith("../", [System.StringComparison]::Ordinal)) { $normalized = $normalized.Substring(3) }
    return $normalized
}
function Read-NinjaBuildEntries {
    param([Parameter(Mandatory = $true)][string]$Path)
    $lines = [System.IO.File]::ReadAllLines($Path)
    $entries = New-Object System.Collections.Generic.List[object]
    for ($index = 0; $index -lt $lines.Length; $index++) {
        $line = $lines[$index]
        if ($line -notmatch '^build\s+(?<outputs>.*?)\s*:\s*(?<rule>\S+)(?<rest>.*)$') { continue }
        $outputsText = $Matches.outputs
        $rule = $Matches.rule
        $rest = $Matches.rest
        $orderParts = [regex]::Split($rest, '\s+\|\|\s+', 2)
        $beforeOrder = $orderParts[0]
        $orderOnlyText = if ($orderParts.Count -gt 1) { $orderParts[1] } else { "" }
        $implicitParts = [regex]::Split($beforeOrder, '(?<!\|)\s+\|(?!\|)\s+', 2)
        $explicitText = $implicitParts[0]
        $implicitText = if ($implicitParts.Count -gt 1) { $implicitParts[1] } else { "" }
        $outputs = @(Split-NinjaTokens -Value $outputsText)
        $explicitInputs = @(Split-NinjaTokens -Value $explicitText)
        $implicitInputs = @(Split-NinjaTokens -Value $implicitText)
        $orderOnlyInputs = @(Split-NinjaTokens -Value $orderOnlyText)
        $variables = [ordered]@{}
        for ($next = $index + 1; $next -lt $lines.Length; $next++) {
            if ($lines[$next] -match '^build\s+') { break }
            if ($lines[$next] -match '^\s+(?<name>[A-Za-z_][A-Za-z0-9_]*)\s*=\s*(?<value>.*)$') {
                $variables[$Matches.name] = $Matches.value
            }
        }
        $entries.Add([pscustomobject]@{
            LineNumber = $index + 1
            Outputs = $outputs
            Rule = $rule
            ExplicitInputs = $explicitInputs
            ImplicitInputs = $implicitInputs
            OrderOnlyInputs = $orderOnlyInputs
            Variables = $variables
        })
    }
    return $entries.ToArray()
}
function Read-NinjaSettings {
    param([Parameter(Mandatory = $true)][string]$Path,[Parameter(Mandatory = $true)][string]$Scope)
    $lines = [System.IO.File]::ReadAllLines($Path)
    $settings = New-Object System.Collections.Generic.List[object]
    for ($index = 0; $index -lt $lines.Length; $index++) {
        if ($lines[$index] -match '^\s*build\s+') { break }
        if ($lines[$index] -match '^(?<name>[A-Za-z_][A-Za-z0-9_]*)\s*=\s*(?<value>.*)$') {
            $settings.Add([pscustomobject]@{
                SettingScope = $Scope
                SettingName = $Matches.name
                SettingValue = $Matches.value
                SourceFile = [System.IO.Path]::GetFileName($Path)
                LineNumber = $index + 1
                ValueSha256 = Get-Sha256 -Value $Matches.value
            })
        }
    }
    return $settings.ToArray()
}
function Read-GnArgs {
    param([Parameter(Mandatory = $true)][string]$Path)
    $lines = [System.IO.File]::ReadAllLines($Path)
    $settings = New-Object System.Collections.Generic.List[object]
    for ($index = 0; $index -lt $lines.Length; $index++) {
        if ($lines[$index] -match '^\s*(?<name>[A-Za-z_][A-Za-z0-9_]*)\s*=\s*(?<value>.*?)\s*$') {
            $settings.Add([pscustomobject]@{
                SettingScope = "GN_ARGUMENT"
                SettingName = $Matches.name
                SettingValue = $Matches.value
                SourceFile = [System.IO.Path]::GetFileName($Path)
                LineNumber = $index + 1
                ValueSha256 = Get-Sha256 -Value $Matches.value
            })
        }
    }
    return $settings.ToArray()
}
function Get-SingleBuildEntry {
    param([object[]]$Entries,[string]$OutputPath,[string]$Description)
    $matches = @($Entries | Where-Object { $_.Outputs -contains $OutputPath })
    if ($matches.Count -ne 1) { throw "Expected exactly one $Description build edge for '$OutputPath'; found $($matches.Count)." }
    return $matches[0]
}
function Assert-CsvColumns {
    param([object[]]$Rows,[string[]]$RequiredColumns,[string]$Description)
    if ($Rows.Count -eq 0) { throw "$Description contains no data rows." }
    $available = @($Rows[0].PSObject.Properties.Name)
    foreach ($column in $RequiredColumns) {
        if ($column -notin $available) { throw "$Description is missing required CSV column '$column'." }
    }
}

$NinjaRoot = [System.IO.Path]::GetFullPath($NinjaRoot)
$StaticMemberCrosswalkPath = [System.IO.Path]::GetFullPath($StaticMemberCrosswalkPath)
$SelectedSourceCrosswalkPath = [System.IO.Path]::GetFullPath($SelectedSourceCrosswalkPath)
$SelectedSourceEvidencePath = [System.IO.Path]::GetFullPath($SelectedSourceEvidencePath)
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$gnArgsPath = Join-Path $NinjaRoot "args.gn"
$desktopCaptureNinjaPath = Join-Path $NinjaRoot "desktop_capture.ninja"
$webrtcNinjaPath = Join-Path $NinjaRoot "webrtc.ninja"
foreach ($requiredPath in @($gnArgsPath,$desktopCaptureNinjaPath,$webrtcNinjaPath,$StaticMemberCrosswalkPath,$SelectedSourceCrosswalkPath,$SelectedSourceEvidencePath)) {
    if (-not (Test-Path -LiteralPath $requiredPath -PathType Leaf)) { throw "Required P0.25 build-context input is missing: $requiredPath" }
}

$staticMembers = @(Import-Csv -LiteralPath $StaticMemberCrosswalkPath)
$selectedCrosswalk = @(Import-Csv -LiteralPath $SelectedSourceCrosswalkPath)
$sourceEvidence = @(Import-Csv -LiteralPath $SelectedSourceEvidencePath)
Assert-CsvColumns -Rows $staticMembers -RequiredColumns @("ArchiveMember","ArchiveMemberIndex","ExactLibraryInputMatch") -Description "P0.21 static-member crosswalk"
Assert-CsvColumns -Rows $selectedCrosswalk -RequiredColumns @("ArchiveMember","CandidateSourceInputs","SourceCandidateKind","MapEvidenceStatus","MapSymbolReferenceCount") -Description "P0.23 selected-source crosswalk"
Assert-CsvColumns -Rows $sourceEvidence -RequiredColumns @("EvidenceType","ArchiveMember","SourcePath","Sha256","GitBlobSha1","MapSymbolReferenceCount") -Description "P0.24 source evidence"
$selectedSourceRows = @($sourceEvidence | Where-Object { $_.EvidenceType -eq "SELECTED_SOURCE_FILE" })
if ($selectedSourceRows.Count -ne 5) { throw "P0.24 source evidence must contain five selected source rows; found $($selectedSourceRows.Count)." }

$gnSettings = @(Read-GnArgs -Path $gnArgsPath)
$targetSettings = @(Read-NinjaSettings -Path $desktopCaptureNinjaPath -Scope "DESKTOP_CAPTURE_TARGET")
if ($gnSettings.Count -lt 5 -or $targetSettings.Count -lt 8) { throw "Expected pinned GN args and desktop_capture target settings; found $($gnSettings.Count) and $($targetSettings.Count)." }
$allSettings = @($gnSettings) + @($targetSettings)
$settingsFingerprintText = (@($allSettings | Sort-Object SettingScope,LineNumber | ForEach-Object { "$($_.SettingScope)|$($_.SettingName)|$($_.SettingValue)" }) -join [System.Environment]::NewLine)
$settingsFingerprint = Get-Sha256 -Value $settingsFingerprintText

$desktopEntries = @(Read-NinjaBuildEntries -Path $desktopCaptureNinjaPath)
$webrtcEntries = @(Read-NinjaBuildEntries -Path $webrtcNinjaPath)
$desktopArchive = Get-SingleBuildEntry -Entries $desktopEntries -OutputPath "obj/modules/desktop_capture/desktop_capture.lib" -Description "desktop_capture archive"
$webrtcArchive = Get-SingleBuildEntry -Entries $webrtcEntries -OutputPath "obj/webrtc.lib" -Description "WebRTC archive"
$inputGroup = Get-SingleBuildEntry -Entries $desktopEntries -OutputPath "phony/modules/desktop_capture/desktop_capture.inputs" -Description "desktop_capture input group"
$inputDepsGroup = Get-SingleBuildEntry -Entries $desktopEntries -OutputPath "phony/modules/desktop_capture/desktop_capture.inputdeps" -Description "desktop_capture generated input dependency group"

$staticMemberByPath = @{}
foreach ($member in $staticMembers) {
    $key = [string]$member.ArchiveMember
    if ($staticMemberByPath.ContainsKey($key)) { throw "Duplicate archive member path in P0.21 crosswalk: $key" }
    $staticMemberByPath[$key] = $member
}
$selectedCrosswalkByMember = @{}
foreach ($row in $selectedCrosswalk) {
    $key = [string]$row.ArchiveMember
    if ($row.SourceCandidateKind -eq "EXACT_SOURCE_PATH_CANDIDATE" -and -not [string]::IsNullOrWhiteSpace($row.CandidateSourceInputs)) {
        if ($selectedCrosswalkByMember.ContainsKey($key)) { throw "Duplicate P0.23 selected source-edge row for '$key'." }
        $selectedCrosswalkByMember[$key] = $row
    }
}

$desktopCaptureNinjaSha = Get-FileSha256 -Path $desktopCaptureNinjaPath
$webrtcNinjaSha = Get-FileSha256 -Path $webrtcNinjaPath
$gnArgsSha = Get-FileSha256 -Path $gnArgsPath
$buildContext = New-Object System.Collections.Generic.List[object]
$objectDependencyRecords = New-Object System.Collections.Generic.List[object]
$archiveMembershipRecords = New-Object System.Collections.Generic.List[object]
$seenMembers = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)

foreach ($source in $selectedSourceRows) {
    $memberPath = [string]$source.ArchiveMember
    if (-not $seenMembers.Add($memberPath)) { throw "Duplicate selected source evidence for archive member '$memberPath'." }
    if ($memberPath -notin $expectedMembers) { throw "Unexpected P0.24 selected archive member: '$memberPath'." }
    if (-not $staticMemberByPath.ContainsKey($memberPath)) { throw "Selected source member is absent from P0.21 archive inventory: '$memberPath'." }
    if (-not $selectedCrosswalkByMember.ContainsKey($memberPath)) { throw "Selected source member lacks an exact P0.23 source-edge record: '$memberPath'." }

    $crosswalk = $selectedCrosswalkByMember[$memberPath]
    $sourcePath = [string]$source.SourcePath
    $crosswalkSourcePath = Normalize-SourceInput -Path ([string]$crosswalk.CandidateSourceInputs)
    if ($crosswalkSourcePath -cne $sourcePath) { throw "P0.24 source path '$sourcePath' does not match P0.23 edge '$($crosswalk.CandidateSourceInputs)' for '$memberPath'." }

    $objectEdges = @($desktopEntries | Where-Object { $_.Outputs -contains $memberPath })
    if ($objectEdges.Count -ne 1) { throw "Expected one desktop_capture object edge for '$memberPath'; found $($objectEdges.Count)." }
    $edge = $objectEdges[0]
    if ($edge.Rule -ne "cxx") { throw "Selected object '$memberPath' uses unexpected Ninja rule '$($edge.Rule)'." }
    if ($edge.ExplicitInputs.Count -ne 1) { throw "Selected object '$memberPath' must have one explicit source input; found $($edge.ExplicitInputs.Count)." }
    if ((Normalize-SourceInput -Path $edge.ExplicitInputs[0]) -cne $sourcePath) { throw "Ninja object edge for '$memberPath' does not name P0.24 source '$sourcePath'." }
    if ($edge.ImplicitInputs.Count -ne 2 -or
        $edge.ImplicitInputs -notcontains "phony/modules/desktop_capture/desktop_capture.inputs" -or
        $edge.ImplicitInputs -notcontains "phony/modules/desktop_capture/desktop_capture.inputdeps") {
        throw "Selected object '$memberPath' does not reference both desktop_capture target dependency groups."
    }

    $desktopArchiveCount = @($desktopArchive.ExplicitInputs | Where-Object { $_ -ceq $memberPath }).Count
    $webrtcArchiveCount = @($webrtcArchive.ExplicitInputs | Where-Object { $_ -ceq $memberPath }).Count
    if ($desktopArchiveCount -ne 1 -or $webrtcArchiveCount -ne 1) {
        throw "Expected '$memberPath' once in desktop_capture.lib and webrtc.lib; got $desktopArchiveCount and $webrtcArchiveCount."
    }

    foreach ($dependency in $edge.ImplicitInputs) {
        $objectDependencyRecords.Add([pscustomobject]@{
            AssociationScope = "OBJECT_EDGE"
            ObjectTarget = $memberPath
            DependencyGroup = ""
            DependencyKind = "NINJA_IMPLICIT_INPUT"
            DependencyPath = $dependency
            SourceGraph = "desktop_capture.ninja"
            SourceLineNumber = $edge.LineNumber
            EvidenceBoundary = "Declared Ninja implicit dependency group; not a per-file header include or proof the dependency was built in this application run."
        })
    }

    $sourceFilePart = if ($edge.Variables.Contains("source_file_part")) { [string]$edge.Variables["source_file_part"] } else { "" }
    $sourceNamePart = if ($edge.Variables.Contains("source_name_part")) { [string]$edge.Variables["source_name_part"] } else { "" }
    $buildContext.Add([pscustomobject]@{
        ArchiveMember = $memberPath
        ArchiveMemberIndex = $staticMemberByPath[$memberPath].ArchiveMemberIndex
        SourcePath = $sourcePath
        SourceGitBlobSha1 = $source.GitBlobSha1
        SourceSha256 = $source.Sha256
        MapSymbolReferenceCount = [int]$source.MapSymbolReferenceCount
        ObjectTarget = $edge.Outputs[0]
        NinjaGraph = "desktop_capture.ninja"
        BuildEdgeLine = $edge.LineNumber
        Rule = $edge.Rule
        DirectSourceInput = $edge.ExplicitInputs[0]
        SourceFilePart = $sourceFilePart
        SourceNamePart = $sourceNamePart
        ImplicitDependencyGroupCount = $edge.ImplicitInputs.Count
        ImplicitDependencyGroups = $edge.ImplicitInputs -join ";"
        DesktopCaptureArchiveInputOccurrences = $desktopArchiveCount
        WebRtcArchiveInputOccurrences = $webrtcArchiveCount
        DesktopCaptureArchiveEdgeLine = $desktopArchive.LineNumber
        WebRtcArchiveEdgeLine = $webrtcArchive.LineNumber
        GnArgsSha256 = $gnArgsSha
        DesktopCaptureNinjaSha256 = $desktopCaptureNinjaSha
        WebRtcNinjaSha256 = $webrtcNinjaSha
        TargetCompileSettingsSha256 = $settingsFingerprint
        RuleCommandDefinitionAvailable = $false
        EvidenceBoundary = "P0.24 source identity joins exact P0.23 source path, P0.21 archive path and pinned Ninja graph; rule command template, per-file header depfile and actual object compilation transcript are absent from this captured fragment."
    })

    $archiveMembershipRecords.Add([pscustomobject]@{
        ArchiveMember = $memberPath
        SourcePath = $sourcePath
        SourceSha256 = $source.Sha256
        DesktopCaptureArchive = "obj/modules/desktop_capture/desktop_capture.lib"
        DesktopCaptureExplicitInputOccurrences = $desktopArchiveCount
        DesktopCaptureArchiveEdgeLine = $desktopArchive.LineNumber
        WebRtcArchive = "obj/webrtc.lib"
        WebRtcExplicitInputOccurrences = $webrtcArchiveCount
        WebRtcArchiveEdgeLine = $webrtcArchive.LineNumber
        ArchiveMembershipEvidence = "NINJA_ARCHIVE_EDGE_INPUT"
        EvidenceBoundary = "Both static-archive graph edges name this object path once; does not prove archive creation in the app build or final-link extraction beyond P0.22 symbol evidence."
    })
}

if ($buildContext.Count -ne 5) { throw "P0.25 must export five selected object build-context rows; found $($buildContext.Count)." }
$symbolTotal = [int](($buildContext | Measure-Object -Property MapSymbolReferenceCount -Sum).Sum)
if ($symbolTotal -ne 7) { throw "P0.25 selected object symbol rows do not reconcile to seven; found $symbolTotal." }

$groupDependencyRecords = New-Object System.Collections.Generic.List[object]
foreach ($dependency in $inputGroup.ExplicitInputs) {
    $groupDependencyRecords.Add([pscustomobject]@{
        AssociationScope = "TARGET_GROUP"
        ObjectTarget = ""
        DependencyGroup = "phony/modules/desktop_capture/desktop_capture.inputs"
        DependencyKind = "PHONY_EXPLICIT_INPUT"
        DependencyPath = $dependency
        SourceGraph = "desktop_capture.ninja"
        SourceLineNumber = $inputGroup.LineNumber
        EvidenceBoundary = "Target-wide group input shared by desktop_capture object edges; duplicated entries are retained. Not a per-file include dependency."
    })
}
foreach ($dependency in $inputDepsGroup.OrderOnlyInputs) {
    $groupDependencyRecords.Add([pscustomobject]@{
        AssociationScope = "TARGET_GROUP"
        ObjectTarget = ""
        DependencyGroup = "phony/modules/desktop_capture/desktop_capture.inputdeps"
        DependencyKind = "PHONY_ORDER_ONLY_INPUT"
        DependencyPath = $dependency
        SourceGraph = "desktop_capture.ninja"
        SourceLineNumber = $inputDepsGroup.LineNumber
        EvidenceBoundary = "Target-wide generated dependency group shared by desktop_capture object edges; not a per-file header include list."
    })
}
foreach ($dependency in $inputDepsGroup.ExplicitInputs) {
    $groupDependencyRecords.Add([pscustomobject]@{
        AssociationScope = "TARGET_GROUP"
        ObjectTarget = ""
        DependencyGroup = "phony/modules/desktop_capture/desktop_capture.inputdeps"
        DependencyKind = "PHONY_EXPLICIT_INPUT"
        DependencyPath = $dependency
        SourceGraph = "desktop_capture.ninja"
        SourceLineNumber = $inputDepsGroup.LineNumber
        EvidenceBoundary = "Target-wide generated dependency group shared by desktop_capture object edges."
    })
}
$allDependencies = $objectDependencyRecords.ToArray() + $groupDependencyRecords.ToArray()
if ($allDependencies.Count -eq 0) { throw "P0.25 found no object or target dependency records." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$buildContextPath = Join-Path $OutputDirectory "webrtc-selected-object-build-context.csv"
$settingsPath = Join-Path $OutputDirectory "webrtc-selected-build-settings.csv"
$dependenciesPath = Join-Path $OutputDirectory "webrtc-selected-target-dependencies.csv"
$membershipPath = Join-Path $OutputDirectory "webrtc-selected-object-archive-membership.csv"
$summaryPath = Join-Path $OutputDirectory "webrtc-selected-object-build-context-summary.md"
$buildContext | Export-Csv -LiteralPath $buildContextPath -NoTypeInformation -Encoding UTF8
$allSettings | Export-Csv -LiteralPath $settingsPath -NoTypeInformation -Encoding UTF8
$allDependencies | Export-Csv -LiteralPath $dependenciesPath -NoTypeInformation -Encoding UTF8
$archiveMembershipRecords | Export-Csv -LiteralPath $membershipPath -NoTypeInformation -Encoding UTF8

$summaryLines = @(
    "# P0.25 Selected WebRTC Object Build Context",
    "",
    "- GN args file SHA-256: $gnArgsSha",
    "- desktop_capture.ninja SHA-256: $desktopCaptureNinjaSha",
    "- webrtc.ninja SHA-256: $webrtcNinjaSha",
    "- GN argument settings captured: $($gnSettings.Count)",
    "- desktop_capture target settings captured: $($targetSettings.Count)",
    "- Selected object source/build edges: $($buildContext.Count)",
    "- Selected archive members present once in desktop_capture.lib edge: $(@($archiveMembershipRecords | Where-Object { $_.DesktopCaptureExplicitInputOccurrences -eq 1 }).Count)",
    "- Selected archive members present once in webrtc.lib edge: $(@($archiveMembershipRecords | Where-Object { $_.WebRtcExplicitInputOccurrences -eq 1 }).Count)",
    "- Object-edge implicit dependency references: $($objectDependencyRecords.Count)",
    "- Target-wide phony group dependencies: $($groupDependencyRecords.Count)",
    "- P0.23/P0.24 map symbol rows reconciled: $symbolTotal",
    "- Compiler settings fingerprint SHA-256: $settingsFingerprint",
    "",
    "## Captured target context",
    "",
    "The five P0.24-selected source paths each have one cxx object edge in desktop_capture.ninja. Each edge names one direct source input and the same two implicit target dependency groups. The target-level settings include defines, include directories, base compiler flags, C++ flags and GN args.",
    "",
    "The selected object paths each occur once in the desktop_capture.lib build edge and once in the webrtc.lib build edge. These graph relationships preserve the transition from the desktop_capture target objects into the WebRTC static archive input list.",
    "",
    "## Important limits",
    "",
    "The captured archive contains args.gn, desktop_capture.ninja and webrtc.ninja, but not the root build.ninja/toolchain rule definition. The cxx rule command template is therefore not reconstructed. The selected object edges do not contain per-file compiler depfiles or expanded header include lists. The shared inputdeps phony target is a target-level generated-input dependency group, not a separate header dependency list for each source file.",
    "",
    "The graph records build declarations, not a new execution trace. They do not prove that these source bytes were compiled into the archive object, that every generated prerequisite was produced, or that the application re-ran the upstream WebRTC build. P0.24 Git blob identity and P0.22 final-link map attribution remain distinct evidence layers.",
    "",
    "No complete source closure, dependency license closure, legal compatibility decision or redistribution approval is made by P0.25."
)
Set-Content -LiteralPath $summaryPath -Value $summaryLines -Encoding UTF8

$reviewDirectory = Join-Path $OutputDirectory "review-package"
New-Item -ItemType Directory -Path $reviewDirectory -Force | Out-Null
foreach ($file in @(
    @{ Source = $buildContextPath; Name = "webrtc-selected-object-build-context.csv" },
    @{ Source = $settingsPath; Name = "webrtc-selected-build-settings.csv" },
    @{ Source = $dependenciesPath; Name = "webrtc-selected-target-dependencies.csv" },
    @{ Source = $membershipPath; Name = "webrtc-selected-object-archive-membership.csv" },
    @{ Source = $summaryPath; Name = "webrtc-selected-object-build-context-summary.md" }
)) {
    Copy-Item -LiteralPath $file.Source -Destination (Join-Path $reviewDirectory $file.Name) -Force
}
$hashManifestPath = Join-Path $reviewDirectory "review-package-sha256.csv"
$hashRecords = New-Object System.Collections.Generic.List[object]
$reviewFiles = @(Get-ChildItem -LiteralPath $reviewDirectory -File -Recurse | Where-Object { $_.FullName -ne $hashManifestPath } | Sort-Object FullName)
foreach ($file in $reviewFiles) {
    $relativePath = $file.FullName.Substring($reviewDirectory.Length).TrimStart([char]'\')
    $hashRecords.Add([pscustomobject]@{
        RelativePath = $relativePath.Replace("\", "/")
        SizeBytes = [int64]$file.Length
        Sha256 = Get-FileSha256 -Path $file.FullName
    })
}
$hashRecords | Export-Csv -LiteralPath $hashManifestPath -NoTypeInformation -Encoding UTF8

Write-Host "[PASS] Reconciled five P0.24 source identities with five exact desktop_capture cxx edges."
Write-Host "[PASS] Verified each selected object once in desktop_capture.lib and webrtc.lib Ninja archive edges."
Write-Host "[PASS] Captured $($allSettings.Count) GN/target settings and $($allDependencies.Count) dependency records."
Write-Host "[PASS] Refreshed compact WebRTC provenance review package with $($hashRecords.Count) manifest rows."
