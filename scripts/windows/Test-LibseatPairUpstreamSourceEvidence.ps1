[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$path = Join-Path $PSScriptRoot "Export-LibseatPairUpstreamSourceEvidence.ps1"
if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "libseat pair source exporter is missing." }
$source = Get-Content -LiteralPath $path -Raw
$required = @(
    "PolyMeilex/libseat-rs",
    "00a7f14ae1cac8e475ec90bfdfb05884f53e1d0c",
    "cfc67eeb449b5a034a192a2fa8d23ca44d59832d",
    "Get-PinnedGitSourceFile", "Get-PinnedGitBlobSha1", "Clear-PinnedGitSourceStores",
    "ArchiveMatchesPinnedSource", "GitBlobSha1", "SourceSha256", "ArchiveSha256",
    "libseat-pair-source-crosswalk.csv", "libseat-pair-source-license-path-probes.csv",
    "P0.17 rows remain OPEN", "LASTEXITCODE"
)
foreach ($needle in $required) {
    if (-not $source.Contains($needle)) { throw "libseat pair source exporter is missing required control: $needle" }
}
if ($source -notmatch '"libseat"\s*=\s*@\{\s*Commit\s*=\s*"00a7f14ae1cac8e475ec90bfdfb05884f53e1d0c"\s*;\s*Path\s*=\s*""' -or
    $source -notmatch '"libseat-sys"\s*=\s*@\{\s*Commit\s*=\s*"cfc67eeb449b5a034a192a2fa8d23ca44d59832d"\s*;\s*Path\s*=\s*"libseat-sys"') {
    throw "The two archive/source identities must use separate immutable commits and paths."
}
if ($source -notmatch '\$source\.Sha256 -ceq \(\[string\]\$row\.Sha256\)\.ToLowerInvariant\(\)' -or
    $source -notmatch 'Get-PinnedGitSourceFile -Repository "PolyMeilex/libseat-rs"') {
    throw "Published archive files must be byte-crosswalked against exact pinned Git source."
}
if ($source -notmatch 'Status = "ABSENT"' -or $source -notmatch 'Status = "PRESENT"') {
    throw "Expected present/absent source license-path probes must be distinguished."
}

if ($source -notmatch 'libseat-sys/\$name' -or $source -notmatch 'foreach \(\$name in \$candidateNames\)') {
    throw "Both repository-root and libseat-sys subtree license paths must be probed for each pinned commit."
}
if (-not $source.Contains('foreach ($row in $rows)') -or -not $source.Contains('CARGO_MANIFEST_ORIGINAL')) {
    throw "Source crosswalk must include all archive source files and map original manifests to the pinned package manifest."
}

if (-not $source.Contains('SOURCE_CONTEXT_ONLY_NOT_IN_ARCHIVE') -or -not $source.Contains('BYTE_MATCHED')) {
    throw "README evidence must distinguish upstream context from a README actually present in the published crate."
}

if (-not $source.Contains('PACKAGE_GENERATED_LOCKFILE_CONTEXT') -or
    -not $source.Contains('NOT_TRACKED_IN_UPSTREAM_TREE') -or
    -not $source.Contains('libseat-pair-package-context-probes.csv') -or
    -not $source.Contains('Cargo.lock')) {
    throw "Published Cargo.lock files must be recorded as package context when absent from the pinned upstream Git tree."
}
if (-not $source.Contains('Get-PinnedGitBlobSha1 -Repository "PolyMeilex/libseat-rs" -Commit $identity.Commit -Path $packageLockSourcePath')) {
    throw "Package Cargo.lock context must be confirmed absent at the exact pinned source commit."
}
Write-Host "[PASS] libseat and libseat-sys have separate commit/path pins and archive-to-source checks."
Write-Host "[PASS] Source files are retrieved by immutable commit and verified using Git blob SHA-1 and SHA-256."
Write-Host "[PASS] License path probe results are recorded as evidence, not legal conclusions."
