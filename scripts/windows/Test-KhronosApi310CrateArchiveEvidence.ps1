[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$path = Join-Path $PSScriptRoot "Export-KhronosApi310CrateArchiveEvidence.ps1"
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "khronos_api archive exporter is missing." }
$source = Get-Content -LiteralPath $path -Raw
$block = [regex]::Match($source, '(?ms)\$requiredPayloadPaths\s*=\s*@\((?<body>.*?)\)')
if (-not $block.Success) { throw "Required archive payload path table is missing." }
$payloadPaths = @([regex]::Matches($block.Groups["body"].Value, '"(?<path>[^"]+)"') | ForEach-Object { $_.Groups["path"].Value })
if ($payloadPaths.Count -ne 66 -or @($payloadPaths | Sort-Object -Unique).Count -ne 66) {
    throw "Expected 66 unique package payload paths, found $($payloadPaths.Count)."
}
$runtimeExtensions = @($payloadPaths | Where-Object { $_ -match '^api_webgl/extensions/[^/]+/extension\.xml$' -and $_ -ne "api_webgl/extensions/template/extension.xml" })
$template = @($payloadPaths | Where-Object { $_ -eq "api_webgl/extensions/template/extension.xml" })
$openGl = @($payloadPaths | Where-Object { $_ -match '^api/xml/.+\.xml$' })
$egl = @($payloadPaths | Where-Object { $_ -match '^api_egl/api/.+\.xml$' })
$angle = @($payloadPaths | Where-Object { $_ -match '^api_angle/scripts/.+\.xml$' })
$webgl = @($payloadPaths | Where-Object { $_ -match '^api_webgl/' })
if ($runtimeExtensions.Count -ne 36 -or $template.Count -ne 1 -or $openGl.Count -ne 3 -or
    $egl.Count -ne 1 -or $angle.Count -ne 5 -or $webgl.Count -ne 57) {
    throw "Payload partition changed: OpenGL=3, EGL=1, ANGLE=5, WebGL=57, runtime WebGL extensions=36 and template=1 expected."
}
$nestedExtensions = @($payloadPaths | Where-Object { $_ -match '^api_webgl/extensions/(proposals|rejected)/[^/]+/extension\.xml$' })
if ($nestedExtensions.Count -ne 18) { throw "Expected 18 nested proposal/rejected XML files from the Cargo include glob, found $($nestedExtensions.Count)." }
$requiredPins = @(
    "e2db585e1d738fc771bf08a151420d3ed193d9d895a36df7f6f8a9456b911ddc",
    "f150967b1c44ae888e6676f93f639ebc82771bdc",
    "rust-windowing/gl-rs",
    'License = "Apache-2.0"',
    '(Get-TomlString $manifest "license") -cne $expected.License',
    "Get-BuildScriptDeclarationMode", "IMPLICIT_ROOT_BUILD_RS", "EXPLICIT_BUILD_RS", "UNSUPPORTED_BUILD_PATH",
    'ext_name\s*!=\s*"template"',
    "ArchiveChecksumMatchesCargoLock",
    "tar.exe",
    "Assert-SafeArchiveEntry",
    "PUBLISHED_CRATE_ARCHIVE", "vcs-provenance/cargo-vcs-info.json", "PUBLISHED_CARGO_VCS_PROVENANCE"
)
foreach ($needle in $requiredPins) {
    if (-not $source.Contains($needle)) { throw "Archive exporter is missing required identity/security check: $needle" }
}

$buildModeFunction = [regex]::Match($source, '(?ms)function Get-BuildScriptDeclarationMode\([^)]*\)\s*\{.*?^\}')
if (-not $buildModeFunction.Success) { throw "Build-script declaration mode helper is missing." }
Invoke-Expression $buildModeFunction.Value
if ((Get-BuildScriptDeclarationMode "") -cne "IMPLICIT_ROOT_BUILD_RS" -or
    (Get-BuildScriptDeclarationMode "build.rs") -cne "EXPLICIT_BUILD_RS" -or
    (Get-BuildScriptDeclarationMode "custom-build.ps1") -cne "UNSUPPORTED_BUILD_PATH") {
    throw "Build-script declaration fixture failed: omitted key must use Cargo's root build.rs default; only explicit build.rs is accepted."
}
if ($source -notmatch 'BuildScriptDeclarationMode\s*=\s*\$buildDeclarationMode' -or
    $source -notmatch 'BuildManifestValue\s*=\s*\$buildManifestValue') {
    throw "Archive summary must preserve the exact build-script declaration mode and manifest value."
}
foreach ($required in @(
    "api/xml/gl.xml", "api/xml/glx.xml", "api/xml/wgl.xml", "api_egl/api/egl.xml",
    "api_angle/scripts/gl_angle_ext.xml", "api_angle/scripts/egl_angle_ext.xml",
    "api_webgl/specs/latest/1.0/webgl.idl", "api_webgl/specs/latest/2.0/webgl2.idl",
    "api_webgl/extensions/template/extension.xml"
)) {
    if ($payloadPaths -cnotcontains $required) { throw "Pinned payload list is missing $required." }
}
if (-not $source.Contains('$payloadDiff = @(Compare-Object -ReferenceObject $requiredSorted -DifferenceObject $foundPayload)') -or
    $source -match '\(Compare-Object \$foundPayload \$requiredSorted\)\.Count') {
    throw "Archive payload comparison must array-wrap Compare-Object before reading Count, including the zero-difference case."
}
$payloadRoleFunction = [regex]::Match($source, '(?ms)function Get-PayloadRole\([^)]*\)\s*\{.*?^\}')
if (-not $payloadRoleFunction.Success) { throw "Payload role classifier is missing." }
Invoke-Expression $payloadRoleFunction.Value
$roleCases = @(
    @{ Path = "api_webgl/extensions/template/extension.xml"; Expected = "PACKAGED_TEMPLATE_NOT_RUNTIME_EXTENSION" },
    @{ Path = "api_webgl/extensions/ANGLE_instanced_arrays/extension.xml"; Expected = "BUILD_SCRIPT_DISCOVERED_INCLUDE_BYTES" },
    @{ Path = "api_webgl/extensions/proposals/EXT_clip_cull_distance/extension.xml"; Expected = "PACKAGE_INCLUDE_GLOB_ONLY_NOT_RUNTIME_EXTENSION" },
    @{ Path = "api_webgl/extensions/rejected/EXT_texture_storage/extension.xml"; Expected = "PACKAGE_INCLUDE_GLOB_ONLY_NOT_RUNTIME_EXTENSION" },
    @{ Path = "api/xml/gl.xml"; Expected = "LIBRARY_DIRECT_INCLUDE_BYTES" },
    @{ Path = "api_angle/scripts/gl.xml"; Expected = "PACKAGE_INCLUDE_GLOB_ONLY" }
)
foreach ($case in $roleCases) {
    $actual = Get-PayloadRole $case.Path
    if ($actual -cne $case.Expected) {
        throw "Payload role fixture mismatch for $($case.Path): expected '$($case.Expected)', got '$actual'."
    }
}

$emptyPayloadDiff = @(Compare-Object -ReferenceObject @("same") -DifferenceObject @("same"))
$nonEmptyPayloadDiff = @(Compare-Object -ReferenceObject @("expected") -DifferenceObject @("actual"))
if ($emptyPayloadDiff.Count -ne 0 -or $nonEmptyPayloadDiff.Count -ne 2) {
    throw "Array-wrapped Compare-Object must return stable Count values for empty and non-empty payload differences."
}
if ($source -notmatch 'CargoLockChecksumSha256\s*=\s*\$expectedChecksum' -or
    $source -notmatch 'ArchiveSha256\s*=\s*Get-Sha256 \$archive\.FullName' -or
    $source -notmatch 'ArchiveChecksumMatchesCargoLock\s*=\s*"True"') {
    throw "Archive exporter must record and enforce the actual archive digest against Cargo.lock."
}
if (-not $source.Contains('All 66 package payload files are present and hashed') -or
    -not $source.Contains('18 nested package-only WebGL files are distinguished')) {
    throw "Archive exporter success summary must report the complete 66-file package-glob inventory and nested WebGL role split."
}
Write-Host "[PASS] 66 unique Cargo include-glob payload paths are pinned with the expected registry/submodule split."
Write-Host "[PASS] Nested proposal/rejected WebGL payloads are classified separately from runtime, template and direct-include inputs."
Write-Host "[PASS] 36 WebGL extension XML inputs are distinguished from the packaged template."
Write-Host "[PASS] The exact Cargo.lock SHA-256, VCS commit, manifest and safe archive boundary are enforced."
Write-Host "[PASS] Implicit root build.rs, explicit build.rs and unsupported custom build paths are distinguished."
