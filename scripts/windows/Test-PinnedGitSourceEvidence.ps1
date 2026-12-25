[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Import-Module (Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1") -Force

$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-pinned-git-source-test-" + [guid]::NewGuid().ToString("N"))
$repository = Join-Path $temp "repository"
New-Item -ItemType Directory -Path $repository -Force | Out-Null

try {
    & git -C $repository init --quiet
    if ($LASTEXITCODE -ne 0) { throw "Could not initialize the local Git source fixture." }
    & git -C $repository config core.autocrlf false
    if ($LASTEXITCODE -ne 0) { throw "Could not disable fixture line-ending conversion." }
    & git -C $repository config user.name "meowCord pinned source fixture"
    if ($LASTEXITCODE -ne 0) { throw "Could not configure fixture Git author." }
    & git -C $repository config user.email "fixture@example.invalid"
    if ($LASTEXITCODE -ne 0) { throw "Could not configure fixture Git email." }

    $fixturePath = Join-Path $repository "framework-crates/example/Cargo.toml"
    New-Item -ItemType Directory -Path (Split-Path -Parent $fixturePath) -Force | Out-Null
    $fixtureText = @'
[package]
name = "fixture"
version = "1.0.0"
'@
    [System.IO.File]::WriteAllText($fixturePath, $fixtureText, (New-Object System.Text.UTF8Encoding($false)))
    $binaryFixturePath = Join-Path $repository "framework-crates/example/binary.dat"
    $binaryFixtureBytes = [byte[]](0..255)
    [System.IO.File]::WriteAllBytes($binaryFixturePath, $binaryFixtureBytes)
    & git -C $repository add -- framework-crates/example/Cargo.toml framework-crates/example/binary.dat
    if ($LASTEXITCODE -ne 0) { throw "Could not stage text and binary fixture sources." }
    & git -C $repository commit --quiet -m "fixture source"
    if ($LASTEXITCODE -ne 0) { throw "Could not commit fixture source." }

    $commit = (& git -C $repository rev-parse HEAD | Out-String).Trim().ToLowerInvariant()
    if ($LASTEXITCODE -ne 0) { throw "Could not resolve fixture commit." }
    $objectSpec = "{0}:{1}" -f $commit, "framework-crates/example/Cargo.toml"
    $expectedBlob = (& git -C $repository rev-parse $objectSpec | Out-String).Trim().ToLowerInvariant()
    if ($LASTEXITCODE -ne 0) { throw "Could not resolve expected fixture tree blob." }

    $actualBlob = Get-PinnedGitBlobSha1 -Repository "fixture/example" -Commit $commit -Path "framework-crates/example/Cargo.toml" -GitRemoteUrl $repository
    if ($actualBlob -cne $expectedBlob) { throw "Pinned Git fetch/tree lookup mismatch. Expected $expectedBlob, found $actualBlob." }

    if (-not (Test-PinnedGitTransientTransportFailure -Message "fatal: unable to access remote: 503 Backend.max_conn reached")) {
        throw "Pinned Git transport retry classifier did not recognize a bare HTTP 503 response."
    }
    if (-not (Test-PinnedGitTransientTransportFailure -Message "remote: HTTP 429 rate limit exceeded")) {
        throw "Pinned Git transport retry classifier did not recognize HTTP 429."
    }
    if (-not (Test-PinnedGitTransientTransportFailure -Message "remote end hung up unexpectedly")) {
        throw "Pinned Git transport retry classifier did not recognize a transient disconnect."
    }
    if (Test-PinnedGitTransientTransportFailure -Message "fatal: Authentication failed (HTTP 403)") {
        throw "Pinned Git transport retry classifier treated a permanent authorization failure as transient."
    }
    if (Test-PinnedGitTransientTransportFailure -Message "fatal: not our ref 0123456789abcdef") {
        throw "Pinned Git transport retry classifier treated a missing Git ref as transient."
    }

    $rawUrl = Get-PinnedRawSourceUrl -Repository "madsmtm/objc2" -Commit "e282618be4c3a3b9542957e0c8540e9588472ce8" -Path "framework-crates/objc2-cloud-kit/Cargo.toml"
    $expectedUrl = "https://raw.githubusercontent.com/madsmtm/objc2/e282618be4c3a3b9542957e0c8540e9588472ce8/framework-crates/objc2-cloud-kit/Cargo.toml"
    if ($rawUrl -cne $expectedUrl) { throw "Immutable raw source URL fixture mismatch." }

    $rejected = $false
    try { [void](Get-PinnedGitBlobSha1 -Repository "fixture/example" -Commit $commit -Path "../outside" -GitRemoteUrl $repository) } catch { $rejected = $true }
    if (-not $rejected) { throw "Pinned Git tree lookup accepted path traversal." }

    $rejected = $false
    try { [void](Get-PinnedRawSourceUrl -Repository "fixture/example" -Commit "main" -Path "Cargo.toml") } catch { $rejected = $true }
    if (-not $rejected) { throw "Raw source URL accepted a mutable branch name." }

    $rejected = $false
    try { [void](Get-PinnedRawSourceUrl -Repository "not-a-repository" -Commit $commit -Path "Cargo.toml") } catch { $rejected = $true }
    if (-not $rejected) { throw "Raw source URL accepted an invalid repository slug." }

    $changedBytes = [System.Text.Encoding]::UTF8.GetBytes($fixtureText + "# changed" + [Environment]::NewLine)
    $changedBlob = Get-GitBlobSha1FromBytes -Bytes $changedBytes
    if ($changedBlob -ceq $expectedBlob) { throw "Canonical Git blob fixture failed to detect content mutation." }

    $emptyBytes = [byte[]]::new(0)
    $emptyBlob = Get-GitBlobSha1FromBytes -Bytes $emptyBytes
    $expectedEmptyBlob = "e69de29bb2d1d6434b8b29ae775ad8c2e48c5391"
    if ($emptyBlob -cne $expectedEmptyBlob) {
        throw "Canonical Git empty-blob SHA-1 mismatch. Expected $expectedEmptyBlob, found $emptyBlob."
    }

    # Extract text and binary source bytes directly from the fetched immutable Git commit.
    # The test uses a local Git remote so no network service or raw-content endpoint is involved.
    $downloadDestination = Join-Path $temp "downloaded-fixture/Cargo.toml"
    $downloadRecord = Get-PinnedGitSourceFile -Repository "fixture/example" -Commit $commit -Path "framework-crates/example/Cargo.toml" -Destination $downloadDestination -GitRemoteUrl $repository
    $expectedTextBase64 = [Convert]::ToBase64String([System.IO.File]::ReadAllBytes($fixturePath))
    $actualTextBase64 = [Convert]::ToBase64String([System.IO.File]::ReadAllBytes($downloadDestination))
    if ($actualTextBase64 -cne $expectedTextBase64 -or $downloadRecord.ExpectedGitBlobSha1 -cne $expectedBlob -or $downloadRecord.ActualGitBlobSha1 -cne $expectedBlob) {
        throw "Pinned text source extraction did not preserve the exact committed blob bytes."
    }

    $binaryObjectSpec = "{0}:{1}" -f $commit, "framework-crates/example/binary.dat"
    $expectedBinaryBlob = (& git -C $repository rev-parse $binaryObjectSpec | Out-String).Trim().ToLowerInvariant()
    if ($LASTEXITCODE -ne 0) { throw "Could not resolve expected binary fixture tree blob." }
    $binaryDestination = Join-Path $temp "downloaded-fixture/binary.dat"
    $binaryRecord = Get-PinnedGitSourceFile -Repository "fixture/example" -Commit $commit -Path "framework-crates/example/binary.dat" -Destination $binaryDestination -GitRemoteUrl $repository
    $expectedBinaryBase64 = [Convert]::ToBase64String($binaryFixtureBytes)
    $actualBinaryBase64 = [Convert]::ToBase64String([System.IO.File]::ReadAllBytes($binaryDestination))
    if ($actualBinaryBase64 -cne $expectedBinaryBase64 -or $binaryRecord.ExpectedGitBlobSha1 -cne $expectedBinaryBlob -or $binaryRecord.ActualGitBlobSha1 -cne $expectedBinaryBlob) {
        throw "Pinned binary source extraction did not preserve all committed bytes."
    }
    Write-Host "[PASS] Pinned text source bytes are extracted from the immutable Git object store and blob-verified."
    Write-Host "[PASS] Binary source extraction preserves all 256 byte values without text conversion."

    Write-Host "[PASS] Shallow Git fetch and commit:path lookup match a local Git tree blob."
    Write-Host "[PASS] Commit-pinned source URL reference encoding is exact."
    Write-Host "[PASS] Path traversal, mutable refs and invalid repository slugs are rejected."
    Write-Host "[PASS] Canonical Git blob SHA-1 detects source-content mutation."
}
finally {
    Clear-PinnedGitSourceStores
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
