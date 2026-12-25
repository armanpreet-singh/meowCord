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
    & git -C $repository add -- framework-crates/example/Cargo.toml
    if ($LASTEXITCODE -ne 0) { throw "Could not stage fixture source." }
    & git -C $repository commit --quiet -m "fixture source"
    if ($LASTEXITCODE -ne 0) { throw "Could not commit fixture source." }

    $commit = (& git -C $repository rev-parse HEAD | Out-String).Trim().ToLowerInvariant()
    if ($LASTEXITCODE -ne 0) { throw "Could not resolve fixture commit." }
    $objectSpec = "{0}:{1}" -f $commit, "framework-crates/example/Cargo.toml"
    $expectedBlob = (& git -C $repository rev-parse $objectSpec | Out-String).Trim().ToLowerInvariant()
    if ($LASTEXITCODE -ne 0) { throw "Could not resolve expected fixture tree blob." }

    $actualBlob = Get-PinnedGitBlobSha1 -Repository "fixture/example" -Commit $commit -Path "framework-crates/example/Cargo.toml" -GitRemoteUrl $repository
    if ($actualBlob -cne $expectedBlob) { throw "Pinned Git fetch/tree lookup mismatch. Expected $expectedBlob, found $actualBlob." }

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

    # Simulate two transient raw-source HTTP 503 responses, then serve the exact
    # committed fixture bytes. The immutable Git blob check must still pass.
    $global:PinnedGitSourceEvidenceDownloadAttempts = 0
    $global:PinnedGitSourceEvidenceDownloadFixture = $fixturePath
    $global:PinnedGitSourceEvidenceDownloadMode = "transient-then-success"
    function global:Invoke-WebRequest {
        param(
            [string]$Uri,
            [string]$OutFile,
            [switch]$UseBasicParsing,
            [System.Management.Automation.ActionPreference]$ErrorAction
        )
        $global:PinnedGitSourceEvidenceDownloadAttempts++
        if ($global:PinnedGitSourceEvidenceDownloadMode -eq "not-found") {
            throw "404 Not Found"
        }
        if ($global:PinnedGitSourceEvidenceDownloadAttempts -le 2) {
            [System.IO.File]::WriteAllText($OutFile, "partial-response-$global:PinnedGitSourceEvidenceDownloadAttempts")
            throw "503 Backend.max_conn reached"
        }
        [System.IO.File]::Copy($global:PinnedGitSourceEvidenceDownloadFixture, $OutFile, $true)
    }
    try {
        $downloadDestination = Join-Path $temp "downloaded-fixture/Cargo.toml"
        $downloadRecord = Get-PinnedGitSourceFile -Repository "fixture/example" -Commit $commit -Path "framework-crates/example/Cargo.toml" -Destination $downloadDestination -GitRemoteUrl $repository
        if ($global:PinnedGitSourceEvidenceDownloadAttempts -ne 3) {
            throw "Transient raw-source download retry count mismatch. Expected 3 attempts, found $global:PinnedGitSourceEvidenceDownloadAttempts."
        }
        if ($downloadRecord.ExpectedGitBlobSha1 -cne $expectedBlob -or $downloadRecord.ActualGitBlobSha1 -cne $expectedBlob) {
            throw "Retrying raw-source download did not preserve immutable Git blob verification."
        }
        Write-Host "[PASS] Raw-source download retries transient HTTP 503 responses and verifies the immutable Git blob."
        $global:PinnedGitSourceEvidenceDownloadAttempts = 0
        $global:PinnedGitSourceEvidenceDownloadMode = "not-found"
        $notFoundRejected = $false
        try {
            [void](Get-PinnedGitSourceFile -Repository "fixture/example" -Commit $commit -Path "framework-crates/example/Cargo.toml" -Destination (Join-Path $temp "not-found/Cargo.toml") -GitRemoteUrl $repository)
        }
        catch {
            $notFoundRejected = $_.Exception.Message -match "404 Not Found"
        }
        if (-not $notFoundRejected -or $global:PinnedGitSourceEvidenceDownloadAttempts -ne 1) {
            throw "Non-transient HTTP 404 response was not rejected immediately."
        }
        Write-Host "[PASS] Non-transient HTTP 404 responses are not retried."

    }
    finally {
        Remove-Item Function:\global:Invoke-WebRequest -ErrorAction SilentlyContinue
        Remove-Variable PinnedGitSourceEvidenceDownloadAttempts -Scope Global -ErrorAction SilentlyContinue
        Remove-Variable PinnedGitSourceEvidenceDownloadFixture -Scope Global -ErrorAction SilentlyContinue
        Remove-Variable PinnedGitSourceEvidenceDownloadMode -Scope Global -ErrorAction SilentlyContinue
    }

    Write-Host "[PASS] Shallow Git fetch and commit:path lookup match a local Git tree blob."
    Write-Host "[PASS] Commit-pinned raw source URL encoding is exact."
    Write-Host "[PASS] Path traversal, mutable refs and invalid repository slugs are rejected."
    Write-Host "[PASS] Canonical Git blob SHA-1 detects source-content mutation."
}
finally {
    Clear-PinnedGitSourceStores
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
