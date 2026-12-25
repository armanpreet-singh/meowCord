[CmdletBinding()]
param([string]$OutputDirectory)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force

if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-pbjson-source-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$sourceRoot = Join-Path $OutputDirectory "pbjson-source-evidence"
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null

$repository = "influxdata/pbjson"
$tag = "0.9.0"
$commit = "48ee5989564e0ace82ad71b87736d3d1b2e0e1cd"
$specs = @(
    [pscustomobject]@{ Path="Cargo.toml"; Blob="e040b10759c8db3c264b36d828da6fcefb2fc14b"; Bytes=811; Type="WORKSPACE_MANIFEST"; Package="" },
    [pscustomobject]@{ Path="LICENSE"; Blob="42d41dfd83f6fd1083a41ed35f6d2d994a2e9dcc"; Bytes=1054; Type="WORKSPACE_LICENSE"; Package="" },
    [pscustomobject]@{ Path="pbjson/Cargo.toml"; Blob="5e04a015c6ad2543b45ff0e8a893f4225c21c9ed"; Bytes=383; Type="PACKAGE_MANIFEST"; Package="pbjson" },
    [pscustomobject]@{ Path="pbjson-build/Cargo.toml"; Blob="90c50033d14840356ce0b2ce8ec6de906076167b"; Bytes=468; Type="PACKAGE_MANIFEST"; Package="pbjson-build" },
    [pscustomobject]@{ Path="pbjson-types/Cargo.toml"; Blob="76858d09a4d0f467a1485d141fbeb77ef5b7dbd6"; Bytes=621; Type="PACKAGE_MANIFEST"; Package="pbjson-types" },
    [pscustomobject]@{ Path="pbjson-types/build.rs"; Blob="4430fca813570f7360f5f2b3b0ca71b67c5786e1"; Bytes=1533; Type="BUILD_SCRIPT"; Package="pbjson-types" },
    [pscustomobject]@{ Path="pbjson-types/descriptors.bin"; Blob="1b0a47beb00b91946e8b3af1d5a402346d946788"; Bytes=136945; Type="BUILD_INPUT_DESCRIPTOR_SET"; Package="pbjson-types" }
)

function Get-Sha256 {
    param([Parameter(Mandatory = $true)][string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-GitBlobSha1 {
    param([Parameter(Mandatory = $true)][string]$Path)
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $prefix = [System.Text.Encoding]::UTF8.GetBytes(("blob {0}" -f $bytes.Length) + [char]0)
    $payload = New-Object byte[] ($prefix.Length + $bytes.Length)
    [System.Buffer]::BlockCopy($prefix, 0, $payload, 0, $prefix.Length)
    [System.Buffer]::BlockCopy($bytes, 0, $payload, $prefix.Length, $bytes.Length)
    $sha = [System.Security.Cryptography.SHA1]::Create()
    try {
        return ([System.BitConverter]::ToString($sha.ComputeHash($payload))).Replace("-", "").ToLowerInvariant()
    }
    finally { $sha.Dispose() }
}

$records = New-Object System.Collections.Generic.List[object]
try {
    foreach ($spec in $specs) {
        $destination = Join-Path $sourceRoot $spec.Path.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
        New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
        $pinned = Get-PinnedGitSourceFile -Repository $repository -Commit $commit -Path $spec.Path -Destination $destination
        $url = $pinned.RawUrl

        $actualSize = [int64]$pinned.SizeBytes
        if ($actualSize -ne [int64]$spec.Bytes) {
            throw "Pinned pbjson source size mismatch for $($spec.Path): expected $($spec.Bytes), found $actualSize."
        }
        $actualBlob = [string]$pinned.ActualGitBlobSha1
        if ($actualBlob -cne $spec.Blob) {
            throw "Pinned pbjson Git blob mismatch for $($spec.Path): expected $($spec.Blob), found $actualBlob."
        }
        $records.Add([pscustomobject]@{
            SourceRepository = $repository
            SourceTag = $tag
            SourceCommit = $commit
            SourcePath = $spec.Path
            SourceUrl = $url
            EvidenceType = $spec.Type
            PackageName = $spec.Package
            ExpectedGitBlobSha1 = $spec.Blob
            ActualGitBlobSha1 = $actualBlob
            SizeBytes = $actualSize
            Sha256 = (Get-Sha256 -Path $destination)
            RelativePath = "pbjson-source-evidence/$($spec.Path)"
        })
    }
}
finally {
    Clear-PinnedGitSourceStores
}

$workspacePath = Join-Path $sourceRoot "Cargo.toml"
$pbjsonPath = Join-Path $sourceRoot "pbjson\Cargo.toml"
$buildPath = Join-Path $sourceRoot "pbjson-build\Cargo.toml"
$typesPath = Join-Path $sourceRoot "pbjson-types\Cargo.toml"
$buildScriptPath = Join-Path $sourceRoot "pbjson-types\build.rs"
$workspace = Get-Content -LiteralPath $workspacePath -Raw
$memberManifests = @(
    [pscustomobject]@{ Name="pbjson"; Text=(Get-Content -LiteralPath $pbjsonPath -Raw) },
    [pscustomobject]@{ Name="pbjson-build"; Text=(Get-Content -LiteralPath $buildPath -Raw) },
    [pscustomobject]@{ Name="pbjson-types"; Text=(Get-Content -LiteralPath $typesPath -Raw) }
)
if ($workspace -notmatch '(?ms)\[workspace\.package\].*?version\s*=\s*"0\.9\.0".*?license\s*=\s*"MIT"') {
    throw "Pinned pbjson workspace does not declare version 0.9.0 and MIT."
}
foreach ($member in $memberManifests) {
    if ($member.Text -notmatch ('(?m)^name\s*=\s*"' + [regex]::Escape($member.Name) + '"\s*$')) {
        throw "Pinned pbjson member manifest has wrong package name: $($member.Name)."
    }
    if ($member.Text -notmatch '(?m)^version\.workspace\s*=\s*true\s*$' -or $member.Text -notmatch '(?m)^license\.workspace\s*=\s*true\s*$') {
        throw "Pinned pbjson member $($member.Name) does not inherit workspace version and MIT license."
    }
}
$typesManifest = Get-Content -LiteralPath $typesPath -Raw
if ($typesManifest -notmatch '(?ms)\[build-dependencies\].*?prost-build\.workspace\s*=\s*true' -or -not (Test-Path -LiteralPath $buildScriptPath -PathType Leaf)) {
    throw "pbjson-types build-dependency/build-script evidence is incomplete."
}
$buildScript = Get-Content -LiteralPath $buildScriptPath -Raw
if ($buildScript -notmatch 'descriptors\.bin' -or $buildScript -notmatch 'pbjson_build::Builder') {
    throw "Pinned pbjson-types build script does not match expected descriptor/pbjson-build flow."
}

$recordsPath = Join-Path $OutputDirectory "pbjson-workspace-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "pbjson-workspace-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "pbjson-workspace-source-summary.md"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8

$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{ RelativePath=$relative; SizeBytes=[int64]$file.Length; Sha256=(Get-Sha256 -Path $file.FullName) })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8

$summary = @(
    "# P0.32 pbjson Upstream Source Evidence",
    "",
    "- Upstream tag: 0.9.0",
    "- Immutable commit: $commit",
    "- Pinned source files: $($records.Count)",
    "- Workspace/member manifests inherit MIT: 3/3 member packages",
    "- Build-script and descriptor evidence: captured for pbjson-types",
    "- Git blob SHA-1 identities: $(@($records | Where-Object { $_.ExpectedGitBlobSha1 -eq $_.ActualGitBlobSha1 }).Count)",
    "",
    "The root MIT LICENSE is recorded as workspace provenance, not assumed to be present in each published crate archive. The pbjson-types build script and descriptor set are build-input provenance, not a claim of native binary output."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8

Write-Host "[PASS] Captured seven exact files from immutable InfluxData pbjson 0.9.0 commit."
Write-Host "[PASS] Verified all Git blob SHA-1 identities, byte sizes and three workspace-inheriting MIT manifests."
Write-Host "[PASS] Captured pbjson-types build.rs and descriptors.bin build-input provenance."
Write-Host "[PASS] Generated SHA-256/size manifest for $($manifestRows.Count) evidence files."
