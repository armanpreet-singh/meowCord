[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter = Join-Path $PSScriptRoot "Export-WebRtcSelectedObjectBuildContext.ps1"
if (-not (Test-Path -LiteralPath $exporter -PathType Leaf)) {
    throw "Selected object build-context exporter not found: $exporter"
}

function Assert-Equal {
    param([object]$Actual,[object]$Expected,[string]$Description)
    if ([string]$Actual -cne [string]$Expected) {
        throw "$Description failed. Expected '$Expected'; got '$Actual'."
    }
}

function New-SelectedFixture {
    param([string]$Root)
    New-Item -ItemType Directory -Path $Root -Force | Out-Null
    $ninjaRoot = Join-Path $Root "ninja"
    New-Item -ItemType Directory -Path $ninjaRoot -Force | Out-Null

    $members = @(
        "obj/modules/desktop_capture/desktop_capture/cropping_window_capturer_win.obj",
        "obj/modules/desktop_capture/desktop_capture/dxgi_duplicator_controller.obj",
        "obj/modules/desktop_capture/desktop_capture/full_screen_win_application_handler.obj",
        "obj/modules/desktop_capture/desktop_capture/dxgi_desktop_frame.obj",
        "obj/modules/desktop_capture/desktop_capture/wgc_capture_session.obj"
    )
    $sources = @(
        "modules/desktop_capture/cropping_window_capturer_win.cc",
        "modules/desktop_capture/win/dxgi_duplicator_controller.cc",
        "modules/desktop_capture/win/full_screen_win_application_handler.cc",
        "modules/desktop_capture/win/dxgi_desktop_frame.cc",
        "modules/desktop_capture/win/wgc_capture_session.cc"
    )
    $symbolCounts = @(1,1,1,3,1)

    $gn = @('is_debug = false','is_clang = true','target_cpu = "x64"','is_component_build = false','rtc_enable_protobuf = false')
    Set-Content -LiteralPath (Join-Path $ninjaRoot "args.gn") -Value $gn -Encoding utf8

    $desktopLines = New-Object System.Collections.Generic.List[string]
    foreach ($line in @(
        "defines = -DWIN32 -DWEBRTC_WIN",
        "include_dirs = -I.. -Igen",
        "cflags = /W4 /WX",
        "cflags_cc = /std:c++20 /GR-",
        'cc_module_name = //modules/desktop_capture$:desktop_capture',
        "label_name = desktop_capture",
        "target_out_dir = obj/modules/desktop_capture",
        "target_output_name = desktop_capture",
        "build phony/modules/desktop_capture/desktop_capture.inputs: phony ../unsafe_buffers_paths.txt",
        "build phony/modules/desktop_capture/desktop_capture.inputdeps: phony || phony/third_party/perfetto/protos/cpp_gen phony/third_party/perfetto/protos/zero_gen"
    )) {
        $desktopLines.Add($line)
    }
    for ($index = 0; $index -lt $members.Count; $index++) {
        $leaf = [System.IO.Path]::GetFileNameWithoutExtension($sources[$index])
        $desktopLines.Add("build $($members[$index]): cxx ../$($sources[$index]) | phony/modules/desktop_capture/desktop_capture.inputs phony/modules/desktop_capture/desktop_capture.inputdeps")
        $desktopLines.Add("  source_file_part = $leaf.cc")
        $desktopLines.Add("  source_name_part = $leaf")
    }
    $desktopInputs = $members -join " "
    $desktopLines.Add("build obj/modules/desktop_capture/desktop_capture.lib: alink $desktopInputs")
    Set-Content -LiteralPath (Join-Path $ninjaRoot "desktop_capture.ninja") -Value $desktopLines.ToArray() -Encoding utf8
    Set-Content -LiteralPath (Join-Path $ninjaRoot "webrtc.ninja") -Value @("defines = -DWIN32","build obj/webrtc.lib: alink $desktopInputs") -Encoding utf8

    $staticRows = New-Object System.Collections.Generic.List[object]
    $crosswalkRows = New-Object System.Collections.Generic.List[object]
    $evidenceRows = New-Object System.Collections.Generic.List[object]
    for ($index = 0; $index -lt $members.Count; $index++) {
        $staticRows.Add([pscustomobject]@{ ArchiveMember=$members[$index]; ArchiveMemberIndex=$index+1; ExactLibraryInputMatch=$true })
        $crosswalkRows.Add([pscustomobject]@{
            ArchiveMember=$members[$index]
            CandidateSourceInputs="../" + $sources[$index]
            SourceCandidateKind="EXACT_SOURCE_PATH_CANDIDATE"
            MapEvidenceStatus="MAP_SYMBOL_REFERENCE_UNIQUE_BASENAME"
            MapSymbolReferenceCount=$symbolCounts[$index]
        })
        $evidenceRows.Add([pscustomobject]@{
            EvidenceType="SELECTED_SOURCE_FILE"
            ArchiveMember=$members[$index]
            SourcePath=$sources[$index]
            Sha256=("a" * 64)
            GitBlobSha1=("b" * 40)
            MapSymbolReferenceCount=$symbolCounts[$index]
        })
    }

    $staticPath = Join-Path $Root "static-members.csv"
    $crosswalkPath = Join-Path $Root "selected-crosswalk.csv"
    $evidencePath = Join-Path $Root "source-evidence.csv"
    $staticRows | Export-Csv -LiteralPath $staticPath -NoTypeInformation -Encoding UTF8
    $crosswalkRows | Export-Csv -LiteralPath $crosswalkPath -NoTypeInformation -Encoding UTF8
    $evidenceRows | Export-Csv -LiteralPath $evidencePath -NoTypeInformation -Encoding UTF8

    return [pscustomobject]@{
        NinjaRoot=$ninjaRoot
        StaticMemberCrosswalkPath=$staticPath
        SelectedSourceCrosswalkPath=$crosswalkPath
        SelectedSourceEvidencePath=$evidencePath
        Members=$members
    }
}

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-selected-object-context-" + [guid]::NewGuid().ToString("N"))
try {
    $fixture = New-SelectedFixture -Root $tempRoot
    $outputRoot = Join-Path $tempRoot "output"
    & $exporter -NinjaRoot $fixture.NinjaRoot -StaticMemberCrosswalkPath $fixture.StaticMemberCrosswalkPath -SelectedSourceCrosswalkPath $fixture.SelectedSourceCrosswalkPath -SelectedSourceEvidencePath $fixture.SelectedSourceEvidencePath -OutputDirectory $outputRoot

    $buildContext = @(Import-Csv -LiteralPath (Join-Path $outputRoot "webrtc-selected-object-build-context.csv"))
    $settings = @(Import-Csv -LiteralPath (Join-Path $outputRoot "webrtc-selected-build-settings.csv"))
    $dependencies = @(Import-Csv -LiteralPath (Join-Path $outputRoot "webrtc-selected-target-dependencies.csv"))
    $membership = @(Import-Csv -LiteralPath (Join-Path $outputRoot "webrtc-selected-object-archive-membership.csv"))

    Assert-Equal $buildContext.Count 5 "Selected object build-context rows"
    Assert-Equal @($settings | Where-Object { $_.SettingScope -eq "GN_ARGUMENT" }).Count 5 "GN argument rows"
    Assert-Equal @($settings | Where-Object { $_.SettingScope -eq "DESKTOP_CAPTURE_TARGET" }).Count 8 "Desktop capture target settings"
    Assert-Equal $dependencies.Count 13 "Object and target-wide dependency row count"
    Assert-Equal @($dependencies | Where-Object { $_.AssociationScope -eq "OBJECT_EDGE" }).Count 10 "Object-edge dependency count"
    Assert-Equal @($dependencies | Where-Object { $_.DependencyKind -eq "PHONY_ORDER_ONLY_INPUT" }).Count 2 "Generated target dependency count"
    Assert-Equal $membership.Count 5 "Selected archive membership rows"
    Assert-Equal @($membership | Where-Object { $_.DesktopCaptureExplicitInputOccurrences -eq 1 -and $_.WebRtcExplicitInputOccurrences -eq 1 }).Count 5 "Unique archive-edge memberships"
    Assert-Equal @($buildContext | Where-Object { $_.RuleCommandDefinitionAvailable -eq "False" }).Count 5 "Missing rule command boundary"
    $symbolTotal = [int](($buildContext | Measure-Object -Property MapSymbolReferenceCount -Sum).Sum)
    Assert-Equal $symbolTotal 7 "Map symbol row total"

    $dxgiRows = @($buildContext | Where-Object { $_.SourcePath -eq "modules/desktop_capture/win/dxgi_desktop_frame.cc" })
    Assert-Equal $dxgiRows.Count 1 "DXGI source context row"
    Assert-Equal $dxgiRows[0].MapSymbolReferenceCount 3 "DXGI map symbol count"
    Assert-Equal $dxgiRows[0].BuildEdgeLine 20 "DXGI edge line"

    $manifestPath = Join-Path $outputRoot "review-package/review-package-sha256.csv"
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw "P0.25 compact review-package manifest was not created." }
    $manifest = @(Import-Csv -LiteralPath $manifestPath)
    Assert-Equal $manifest.Count 5 "P0.25 fixture manifest row count"
    foreach ($entry in $manifest) {
        $path = Join-Path (Join-Path $outputRoot "review-package") ([string]$entry.RelativePath)
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "P0.25 fixture manifest file is missing: $($entry.RelativePath)" }
        $file = Get-Item -LiteralPath $path
        $hash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
        Assert-Equal $file.Length $entry.SizeBytes "Fixture output size"
        Assert-Equal $hash $entry.Sha256 "Fixture output SHA-256"
    }

    $negativeRoot = Join-Path $tempRoot "negative"
    $bad = New-SelectedFixture -Root $negativeRoot
    $badNinjaPath = Join-Path $bad.NinjaRoot "desktop_capture.ninja"
    $badText = [System.IO.File]::ReadAllText($badNinjaPath)
    $badLine = "build $($bad.Members[0]): cxx ../modules/desktop_capture/cropping_window_capturer_win.cc | phony/modules/desktop_capture/desktop_capture.inputs phony/modules/desktop_capture/desktop_capture.inputdeps"
    $badText = $badText.Replace($badLine, "")
    [System.IO.File]::WriteAllText($badNinjaPath, $badText)
    $rejected = $false
    try {
        & $exporter -NinjaRoot $bad.NinjaRoot -StaticMemberCrosswalkPath $bad.StaticMemberCrosswalkPath -SelectedSourceCrosswalkPath $bad.SelectedSourceCrosswalkPath -SelectedSourceEvidencePath $bad.SelectedSourceEvidencePath -OutputDirectory (Join-Path $negativeRoot "bad-output")
    }
    catch { $rejected = $true }
    if (-not $rejected) { throw "Missing selected object source edge was not rejected." }

    Write-Host "[PASS] Selected WebRTC object context fixture reconciled five sources, five object edges and seven map-symbol rows."
    Write-Host "[PASS] GN and target settings, implicit dependencies, archive memberships and compact hashes verified."
    Write-Host "[PASS] Missing selected object edge was rejected."
}
finally {
    if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force }
}
