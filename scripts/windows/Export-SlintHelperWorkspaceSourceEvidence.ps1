[CmdletBinding()]
param(
    [string]$OutputDirectory,
    [string]$SourceRoot,
    [string]$ExpectedSourceManifestPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force

$SourceRepository = "slint-ui/slint"
$SourceTag = "v1.19.1"
$SourceCommit = "5d235f5fbf237c74d18c1c6af4dd1821fe46acd0"
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-slint-helper-source-evidence-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
if ([string]::IsNullOrWhiteSpace($SourceRoot)) { $SourceRoot = "" } else { $SourceRoot = [System.IO.Path]::GetFullPath($SourceRoot) }

$expectedFiles = @(
    [pscustomobject]@{ Path = "LICENSES/MIT.txt"; EvidenceType = "ALTERNATIVE_LICENSE_TEXT"; ExpectedGitBlobSha1 = "2071b23b0e08594ea6bc99ac71129ef992abf498"; ExpectedSizeBytes = 1078; PackageName = ""; PackageVersion = "" },
    [pscustomobject]@{ Path = "LICENSES/Apache-2.0.txt"; EvidenceType = "ALTERNATIVE_LICENSE_TEXT"; ExpectedGitBlobSha1 = "137069b823873b8bcf42979bcf8e9371052d26a2"; ExpectedSizeBytes = 10280; PackageName = ""; PackageVersion = "" },
    [pscustomobject]@{ Path = "helper_crates/const-field-offset/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST"; ExpectedGitBlobSha1 = "7e531fa04daf0ab17c2af3765213cc3f9966e495"; ExpectedSizeBytes = 539; PackageName = "const-field-offset"; PackageVersion = "0.2.1" },
    [pscustomobject]@{ Path = "helper_crates/const-field-offset/macro/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST"; ExpectedGitBlobSha1 = "5e743ddc3e531c6d998cf9308a17724f7d48d142"; ExpectedSizeBytes = 693; PackageName = "const-field-offset-macro"; PackageVersion = "0.2.1" },
    [pscustomobject]@{ Path = "helper_crates/vtable/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST"; ExpectedGitBlobSha1 = "ac22ef9d08f3e7b5f42fe3bcbf662976e838b57c"; ExpectedSizeBytes = 647; PackageName = "vtable"; PackageVersion = "0.5.1" },
    [pscustomobject]@{ Path = "helper_crates/vtable/macro/Cargo.toml"; EvidenceType = "PACKAGE_MANIFEST"; ExpectedGitBlobSha1 = "cddae7fe8d097ab374649a6429f9a0027642942f"; ExpectedSizeBytes = 593; PackageName = "vtable-macro"; PackageVersion = "0.5.1" }
)
if (-not [string]::IsNullOrWhiteSpace($ExpectedSourceManifestPath)) {
    if (-not (Test-Path -LiteralPath $ExpectedSourceManifestPath -PathType Leaf)) { throw "Expected source manifest missing: $ExpectedSourceManifestPath" }
    $expectedFiles = @(Import-Csv -LiteralPath $ExpectedSourceManifestPath)
}
if ($expectedFiles.Count -ne 6) { throw "Expected two license texts and four member manifests; found $($expectedFiles.Count)." }

function Get-Sha256Bytes {
    param([Parameter(Mandatory = $true)][byte[]]$Bytes)
    $algorithm = [System.Security.Cryptography.SHA256]::Create()
    try { return ([System.BitConverter]::ToString($algorithm.ComputeHash($Bytes))).Replace("-","").ToLowerInvariant() }
    finally { $algorithm.Dispose() }
}
function Get-GitBlobSha1 {
    param([Parameter(Mandatory = $true)][byte[]]$ContentBytes)
    $prefix = [System.Text.Encoding]::ASCII.GetBytes(("blob {0}" -f $ContentBytes.Length) + [char]0)
    $payload = New-Object byte[] ($prefix.Length + $ContentBytes.Length)
    [System.Buffer]::BlockCopy($prefix,0,$payload,0,$prefix.Length)
    [System.Buffer]::BlockCopy($ContentBytes,0,$payload,$prefix.Length,$ContentBytes.Length)
    $algorithm = [System.Security.Cryptography.SHA1]::Create()
    try { return ([System.BitConverter]::ToString($algorithm.ComputeHash($payload))).Replace("-","").ToLowerInvariant() }
    finally { $algorithm.Dispose() }
}
function Assert-SafeRelativePath {
    param([Parameter(Mandatory = $true)][string]$Path)
    $normalized=$Path.Replace("\","/")
    if ([string]::IsNullOrWhiteSpace($normalized) -or $normalized.StartsWith("/") -or $normalized -match '^[A-Za-z]:' -or $normalized -match '(^|/)\.\.?(/|$)' -or $normalized.Contains(":")) {
        throw "Unsafe upstream source path '$Path'."
    }
}

$records=New-Object System.Collections.Generic.List[object]
$evidenceRoot=Join-Path $OutputDirectory "slint-helper-source-evidence"
$downloadRoot=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-slint-upstream-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $evidenceRoot -Force | Out-Null
New-Item -ItemType Directory -Path $downloadRoot -Force | Out-Null
try {
    foreach($expected in $expectedFiles) {
        $relative=[string]$expected.Path
        Assert-SafeRelativePath -Path $relative
        $source=Join-Path $downloadRoot $relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar)
        New-Item -ItemType Directory -Path (Split-Path -Parent $source) -Force | Out-Null
        if([string]::IsNullOrWhiteSpace($SourceRoot)) {
            $pinned=Get-PinnedGitSourceFile -Repository $SourceRepository -Commit $SourceCommit -Path $relative -Destination $source
            $url=$pinned.RawUrl
        } else {
            $fixture=Join-Path $SourceRoot $relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar)
            if(-not (Test-Path -LiteralPath $fixture -PathType Leaf)){throw "Fixture file missing: $fixture"}
            Copy-Item -LiteralPath $fixture -Destination $source -Force
            $url="fixture://$relative"
        }
        $bytes=[System.IO.File]::ReadAllBytes($source)
        $size=[int64]$bytes.Length
        $blob=Get-GitBlobSha1 -ContentBytes $bytes
        $sha=Get-Sha256Bytes -Bytes $bytes
        if($size -ne [int64]$expected.ExpectedSizeBytes){throw "Source byte-size mismatch for '$relative'. Expected $($expected.ExpectedSizeBytes); got $size."}
        if($blob -cne [string]$expected.ExpectedGitBlobSha1){throw "Git blob SHA-1 mismatch for '$relative'. Expected $($expected.ExpectedGitBlobSha1); got $blob."}
        $text=[System.Text.UTF8Encoding]::new($false,$true).GetString($bytes)
        if([string]$expected.EvidenceType -eq "PACKAGE_MANIFEST") {
            $name=[regex]::Match($text,'(?m)^\s*name\s*=\s*"([^"]+)"\s*$')
            $version=[regex]::Match($text,'(?m)^\s*version\s*=\s*"([^"]+)"\s*$')
            $license=[regex]::Match($text,'(?m)^\s*license\s*=\s*"([^"]+)"\s*$')
            if(-not $name.Success -or -not $version.Success -or -not $license.Success -or
               $name.Groups[1].Value -cne [string]$expected.PackageName -or
               $version.Groups[1].Value -cne [string]$expected.PackageVersion -or
               $license.Groups[1].Value -cne "MIT OR Apache-2.0") {
                throw "Pinned Slint helper manifest identity or license expression mismatch for '$relative'."
            }
        }
        $destination=Join-Path $evidenceRoot $relative.Replace("/",[System.IO.Path]::DirectorySeparatorChar)
        New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
        Copy-Item -LiteralPath $source -Destination $destination -Force
        $records.Add([pscustomobject]@{
            SourceRepository=$SourceRepository
            SourceTag=$SourceTag
            SourceCommit=$SourceCommit
            SourcePath=$relative
            SourceUrl=$url
            EvidenceType=[string]$expected.EvidenceType
            PackageName=[string]$expected.PackageName
            PackageVersion=[string]$expected.PackageVersion
            ExpectedGitBlobSha1=[string]$expected.ExpectedGitBlobSha1
            ActualGitBlobSha1=$blob
            SizeBytes=$size
            Sha256=$sha
        })
    }
} finally {
    Clear-PinnedGitSourceStores
    if(Test-Path -LiteralPath $downloadRoot){Remove-Item -LiteralPath $downloadRoot -Recurse -Force}
}

$licenseRows=@($records|Where-Object{$_.EvidenceType -eq "ALTERNATIVE_LICENSE_TEXT"})
$manifestRows=@($records|Where-Object{$_.EvidenceType -eq "PACKAGE_MANIFEST"})
if($licenseRows.Count -ne 2 -or $manifestRows.Count -ne 4){throw "Expected exactly two license texts and four member manifests."}

$recordsPath=Join-Path $OutputDirectory "slint-helper-workspace-source-evidence.csv"
$summaryPath=Join-Path $OutputDirectory "slint-helper-workspace-source-summary.md"
$manifestPath=Join-Path $OutputDirectory "slint-helper-workspace-source-sha256.csv"
$records|Export-Csv -LiteralPath $recordsPath -NoTypeInformation -Encoding UTF8
$summary=@(
    "# P0.30 Slint Helper Crate Upstream Source and License Evidence",
    "",
    "- Upstream repository: $SourceRepository",
    "- Tag: $SourceTag",
    "- Immutable commit: $SourceCommit",
    "- Captured files: $($records.Count)",
    "- Alternative license texts: $($licenseRows.Count)",
    "- Exact member manifests: $($manifestRows.Count)",
    "",
    "## Member manifests",
    ""
)
foreach($row in $manifestRows){$summary+="- $($row.PackageName) $($row.PackageVersion): $($row.SourcePath), Git blob $($row.ActualGitBlobSha1), SHA-256 $($row.Sha256), license MIT OR Apache-2.0"}
$summary+=@(
    "",
    "## Evidence boundaries",
    "",
    "The two license texts and four source manifests come from the immutable Slint v1.19.1 source tag. The published .crate archives and their package-contained license candidates are recorded separately by P0.30 archive evidence. This source provenance does not imply that both license texts are present inside each .crate archive or that all notice and redistribution obligations are satisfied. All four package review dispositions remain OPEN."
)
Set-Content -LiteralPath $summaryPath -Value $summary -Encoding UTF8

$hashRows=New-Object System.Collections.Generic.List[object]
$files=@(Get-ChildItem -LiteralPath $OutputDirectory -File -Recurse|Where-Object{$_.FullName-ne$manifestPath}|Sort-Object FullName)
foreach($file in $files){
 $relative=$file.FullName.Substring($OutputDirectory.Length).TrimStart([char[]]@([System.IO.Path]::DirectorySeparatorChar,[System.IO.Path]::AltDirectorySeparatorChar)).Replace("\","/")
 $hashRows.Add([pscustomobject]@{RelativePath=$relative;SizeBytes=[int64]$file.Length;Sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()})
}
$hashRows|Export-Csv -LiteralPath $manifestPath -NoTypeInformation -Encoding UTF8
Write-Host "[PASS] Re-downloaded six Slint v1.19.1 source files from immutable $SourceCommit."
Write-Host "[PASS] Verified two license texts and four exact member manifests by Git blob SHA-1 and byte size."
Write-Host "[PASS] Verified all four manifests declare MIT OR Apache-2.0."
Write-Host "[PASS] Refreshed workspace source SHA-256/size manifest with $($hashRows.Count) entries."
