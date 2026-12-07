[CmdletBinding()]
param([string]$OutputDirectory)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-jni-source-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
$sourceRoot = Join-Path $OutputDirectory "jni-source-evidence"
New-Item -ItemType Directory -Path $sourceRoot -Force | Out-Null

$specs = @(
    [pscustomobject]@{ Repository="jni-rs/jni-rs"; Tag="v0.22.4"; Commit="5ae9458a4ec44c5318f37ddc7569c1d4ae8a69e7"; Path="Cargo.toml"; Blob="2eaa2b24ddd6aaf81d2a42b920b73eefb27096be"; Bytes=654; Type="WORKSPACE_MANIFEST"; Package=""; Version="" },
    [pscustomobject]@{ Repository="jni-rs/jni-rs"; Tag="v0.22.4"; Commit="5ae9458a4ec44c5318f37ddc7569c1d4ae8a69e7"; Path="crates/jni/Cargo.toml"; Blob="a5950bfb0e20135b15fffba2804a02842a684d3f"; Bytes=2401; Type="PACKAGE_MANIFEST"; Package="jni"; Version="0.22.4" },
    [pscustomobject]@{ Repository="jni-rs/jni-rs"; Tag="v0.22.4"; Commit="5ae9458a4ec44c5318f37ddc7569c1d4ae8a69e7"; Path="crates/jni-macros/Cargo.toml"; Blob="ff519515832e4efed672eaf8c6789c9fe69b69c1"; Bytes=678; Type="PACKAGE_MANIFEST"; Package="jni-macros"; Version="0.22.4" },
    [pscustomobject]@{ Repository="jni-rs/jni-rs"; Tag="v0.22.4"; Commit="5ae9458a4ec44c5318f37ddc7569c1d4ae8a69e7"; Path="LICENSE-APACHE"; Blob="16fe87b06e802f094b3fbb0894b137bca2b16ef1"; Bytes=10847; Type="ALTERNATIVE_LICENSE_TEXT"; Package=""; Version="" },
    [pscustomobject]@{ Repository="jni-rs/jni-rs"; Tag="v0.22.4"; Commit="5ae9458a4ec44c5318f37ddc7569c1d4ae8a69e7"; Path="LICENSE-MIT"; Blob="74323882c4eeb6ce9f75f1f3269d212038f394d2"; Bytes=1104; Type="ALTERNATIVE_LICENSE_TEXT"; Package=""; Version="" },
    [pscustomobject]@{ Repository="jni-rs/jni-sys"; Tag="v0.4.1"; Commit="65ea279041232aec345dbd9483b3956c788862aa"; Path="Cargo.toml"; Blob="d7583c970e411c87b50b260940d5e77177c2ee30"; Bytes=660; Type="ROOT_PACKAGE_MANIFEST"; Package="jni-sys"; Version="0.4.1" },
    [pscustomobject]@{ Repository="jni-rs/jni-sys"; Tag="v0.4.1"; Commit="65ea279041232aec345dbd9483b3956c788862aa"; Path="jni-sys-macros/Cargo.toml"; Blob="66b0a800f19b3d6923bff335b45e4aad0141be11"; Bytes=473; Type="PACKAGE_MANIFEST"; Package="jni-sys-macros"; Version="0.4.1" },
    [pscustomobject]@{ Repository="jni-rs/jni-sys"; Tag="v0.4.1"; Commit="65ea279041232aec345dbd9483b3956c788862aa"; Path="LICENSE-APACHE"; Blob="8f71f43fee3f78649d238238cbde51e6d7055c82"; Bytes=11358; Type="ALTERNATIVE_LICENSE_TEXT"; Package=""; Version="" },
    [pscustomobject]@{ Repository="jni-rs/jni-sys"; Tag="v0.4.1"; Commit="65ea279041232aec345dbd9483b3956c788862aa"; Path="LICENSE-MIT"; Blob="2008402b8a1299cf118ea38e02116bfcc72e53c3"; Bytes=1071; Type="ALTERNATIVE_LICENSE_TEXT"; Package=""; Version="" }
)

function Get-Sha256 {
    param([Parameter(Mandatory = $true)][string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Get-GitBlobSha1 {
    param([Parameter(Mandatory = $true)][string]$Path)
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $prefixText = "blob $($bytes.Length)"
    $prefix = [System.Text.Encoding]::UTF8.GetBytes($prefixText + [char]0)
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
foreach ($spec in $specs) {
    $folder = $spec.Repository.Replace("/", "--")
    $relativeSourcePath = "$folder/$($spec.Path)"
    $destination = Join-Path $sourceRoot $relativeSourcePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
    New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
    $url = "https://raw.githubusercontent.com/$($spec.Repository)/$($spec.Commit)/$($spec.Path)"
    Invoke-WebRequest -Uri $url -OutFile $destination -UseBasicParsing

    $actualSize = [int64](Get-Item -LiteralPath $destination).Length
    if ($actualSize -ne [int64]$spec.Bytes) {
        throw "Pinned JNI source size mismatch for $($spec.Repository)/$($spec.Path): expected $($spec.Bytes), found $actualSize."
    }
    $actualBlob = Get-GitBlobSha1 -Path $destination
    if ($actualBlob -cne $spec.Blob) {
        throw "Pinned JNI Git blob identity mismatch for $($spec.Repository)/$($spec.Path): expected $($spec.Blob), found $actualBlob."
    }

    $records.Add([pscustomobject]@{
        SourceRepository = $spec.Repository
        SourceTag = $spec.Tag
        SourceCommit = $spec.Commit
        SourcePath = $spec.Path
        SourceUrl = $url
        EvidenceType = $spec.Type
        PackageName = $spec.Package
        PackageVersion = $spec.Version
        ExpectedGitBlobSha1 = $spec.Blob
        ActualGitBlobSha1 = $actualBlob
        SizeBytes = $actualSize
        Sha256 = (Get-Sha256 -Path $destination)
        RelativePath = "jni-source-evidence/$relativeSourcePath"
    })
}

$sourceByKey = @{}
foreach ($record in $records) {
    $sourceByKey["$($record.SourceRepository)|$($record.SourcePath)"] = Join-Path $sourceRoot ($record.SourceRepository.Replace("/", "--") + "\" + $record.SourcePath.Replace("/", "\"))
}
$jniWorkspace = Get-Content -LiteralPath $sourceByKey["jni-rs/jni-rs|Cargo.toml"] -Raw
$jniPackage = Get-Content -LiteralPath $sourceByKey["jni-rs/jni-rs|crates/jni/Cargo.toml"] -Raw
$jniMacros = Get-Content -LiteralPath $sourceByKey["jni-rs/jni-rs|crates/jni-macros/Cargo.toml"] -Raw
$jniSysPackage = Get-Content -LiteralPath $sourceByKey["jni-rs/jni-sys|Cargo.toml"] -Raw
$jniSysMacros = Get-Content -LiteralPath $sourceByKey["jni-rs/jni-sys|jni-sys-macros/Cargo.toml"] -Raw

if ($jniWorkspace -notmatch '(?ms)\[workspace\.package\].*?license\s*=\s*"MIT OR Apache-2\.0"') {
    throw "Pinned jni-rs workspace manifest does not declare the expected MIT OR Apache-2.0 workspace license."
}
if ($jniPackage -notmatch '(?m)^name\s*=\s*"jni"\s*$' -or $jniPackage -notmatch '(?m)^version\s*=\s*"0\.22\.4"\s*$' -or $jniPackage -notmatch '(?m)^license\.workspace\s*=\s*true\s*$') {
    throw "Pinned jni 0.22.4 manifest identity or workspace-license inheritance does not match."
}
if ($jniMacros -notmatch '(?m)^name\s*=\s*"jni-macros"\s*$' -or $jniMacros -notmatch '(?m)^version\s*=\s*"0\.22\.4"\s*$' -or $jniMacros -notmatch '(?m)^license\s*=\s*"MIT OR Apache-2\.0"\s*$') {
    throw "Pinned jni-macros 0.22.4 manifest identity/license does not match."
}
if ($jniSysPackage -notmatch '(?m)^name\s*=\s*"jni-sys"\s*$' -or $jniSysPackage -notmatch '(?m)^version\s*=\s*"0\.4\.1"\s*$' -or $jniSysPackage -notmatch '(?m)^license\s*=\s*"MIT OR Apache-2\.0"\s*$') {
    throw "Pinned jni-sys 0.4.1 root package manifest identity/license does not match."
}
if ($jniSysMacros -notmatch '(?m)^name\s*=\s*"jni-sys-macros"\s*$' -or $jniSysMacros -notmatch '(?m)^version\s*=\s*"0\.4\.1"\s*$' -or $jniSysMacros -notmatch '(?m)^license\s*=\s*"MIT OR Apache-2\.0"\s*$') {
    throw "Pinned jni-sys-macros 0.4.1 manifest identity/license does not match."
}

$recordsPath = Join-Path $OutputDirectory "jni-workspace-source-evidence.csv"
$manifestPath = Join-Path $OutputDirectory "jni-workspace-source-sha256.csv"
$summaryPath = Join-Path $OutputDirectory "jni-workspace-source-summary.md"
$records | Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8

$manifestRows = New-Object System.Collections.Generic.List[object]
foreach ($file in @(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse | Where-Object { $_.FullName -ne $manifestPath } | Sort-Object FullName)) {
    $relative = $file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)).Replace("\", "/")
    $manifestRows.Add([pscustomobject]@{
        RelativePath = $relative
        SizeBytes = [int64]$file.Length
        Sha256 = (Get-Sha256 -Path $file.FullName)
    })
}
$manifestRows | Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8

$summary = @(
    "# P0.31 JNI Upstream Source and License Evidence",
    "",
    "- jni-rs tag: v0.22.4, commit 5ae9458a4ec44c5318f37ddc7569c1d4ae8a69e7",
    "- jni-sys tag: v0.4.1, commit 65ea279041232aec345dbd9483b3956c788862aa",
    "- Pinned source files captured: $($records.Count)",
    "- Package manifests: $(@($records | Where-Object { $_.EvidenceType -match "MANIFEST" }).Count)",
    "- Alternative license texts: $(@($records | Where-Object { $_.EvidenceType -eq "ALTERNATIVE_LICENSE_TEXT" }).Count)",
    "- Verified Git blob SHA-1 identities: $(@($records | Where-Object { $_.ExpectedGitBlobSha1 -eq $_.ActualGitBlobSha1 }).Count)",
    "",
    "The package manifests and alternative license texts are upstream source provenance. They do not establish which license alternative is selected, whether every published archive carries all applicable notices, or whether native and transitive obligations are satisfied. All four P0.17 JNI queue records remain OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8

Write-Host "[PASS] Captured nine exact files from two immutable JNI upstream commits."
Write-Host "[PASS] Verified all Git blob SHA-1 identities, byte sizes and package manifest declarations."
Write-Host "[PASS] Captured both alternative license texts for each upstream repository."
Write-Host "[PASS] Generated SHA-256/size manifest for $($manifestRows.Count) evidence files."
