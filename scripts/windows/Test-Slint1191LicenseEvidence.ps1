[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\")).Path
$Runner = Join-Path $PSScriptRoot "Invoke-Slint1191LicenseEvidence.ps1"
$PinnedModule = Join-Path $PSScriptRoot "PinnedGitSourceEvidence.psm1"
$CargoLock = Join-Path $RepoRoot "poc\slint-tokio-windows\Cargo.lock"

foreach ($Path in @($Runner, $PinnedModule, $CargoLock)) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Required P0.96 input is missing: $Path"
    }
}

foreach ($Path in @($Runner, $PinnedModule)) {
    $Tokens = $null
    $Errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$Tokens, [ref]$Errors) | Out-Null
    if ($Errors.Count -gt 0) {
        throw "PowerShell syntax error in $Path : $($Errors[0].Message)"
    }
}

$ExpectedLockSha256 = "f8ad4ca070173533c87f2421bbb1e3dd1e65ade7c4e76f91626df42e9c86f03c"
$ActualLockSha256 = (Get-FileHash -LiteralPath $CargoLock -Algorithm SHA256).Hash.ToLowerInvariant()
if ($ActualLockSha256 -cne $ExpectedLockSha256) {
    throw "P0.96 was selected for a different lockfile. Expected $ExpectedLockSha256, found $ActualLockSha256."
}

$LockText = Get-Content -LiteralPath $CargoLock -Raw
$LockRows = [System.Collections.Generic.List[object]]::new()
foreach ($Block in [regex]::Matches($LockText, '(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]|\z)')) {
    $Body = [string]$Block.Groups["body"].Value
    $Name = [regex]::Match($Body, '(?m)^name\s*=\s*"(?<v>[^"]+)"')
    $Version = [regex]::Match($Body, '(?m)^version\s*=\s*"(?<v>[^"]+)"')
    $Source = [regex]::Match($Body, '(?m)^source\s*=\s*"(?<v>[^"]+)"')
    $Checksum = [regex]::Match($Body, '(?m)^checksum\s*=\s*"(?<v>[0-9a-fA-F]{64})"')
    if ($Name.Success -and $Version.Success -and $Source.Success -and $Checksum.Success) {
        $LockRows.Add([pscustomobject]@{
            Name = $Name.Groups["v"].Value
            Version = $Version.Groups["v"].Value
            Source = $Source.Groups["v"].Value
            Checksum = $Checksum.Groups["v"].Value.ToLowerInvariant()
        })
    }
}

$Expected = @{
    "slint" = "1c513481458768be8e3521948c1d00d3b90b6a56df93790a77773c69cbda1a60"
    "slint-build" = "b4f942e3dff10848c7027e465ecdde27297cff5f8db597800d61922e8c083931"
    "slint-macros" = "100eae657ddb5e10b8f3a5d61ac11ee6c8a9690d832673e89f117f1425259a66"
    "i-slint-backend-linuxkms" = "8d422c55c4b1b564d5622edfbb99036a68b558dbfee3f48257cc11c6cd4ba105"
    "i-slint-backend-selector" = "413d6a72d11da38259d1b53c6a32b60dbf820aef6b95d73fc236bdf76bdae316"
    "i-slint-backend-testing" = "930e2c0fc1722c5e14b5dca9ac3e1f11e7cf60f5f8ba50bc208b0671cebcdbe2"
    "i-slint-backend-winit" = "2d170c0918bd38f3afd3dcced2056f8741b8652867ab2554d58a47ad870eab09"
    "i-slint-common" = "676891b286d16a92564780d48b8890f2eca3a49f02b5ecdaa0201e84cb9c10b0"
    "i-slint-compiler" = "1667da24d1930e9f28e41a987e74611c6c923598d7c67a338ed585ad8b43a900"
    "i-slint-core" = "8764dedbc051cd5813c320dfe91e0c5be99169f171e1385c6fc183ae7e1b90ba"
    "i-slint-core-macros" = "c3321045008b1322dec5101fb5de8ebd32b28862ebefe4ef65ab30b6096e09ac"
    "i-slint-renderer-skia" = "8cfe63a57dc99c4a502b5cd805458380a98bcd30c80b21260d40597026fea11b"
    "i-slint-renderer-software" = "5ec483856c0dc16a6ad3d9048162231db2e018a389625967ce975ad8025d9b33"
}

foreach ($Name in $Expected.Keys) {
    $Matches = @($LockRows | Where-Object {
        $_.Name -ceq $Name -and $_.Version -ceq "1.19.1" -and
        $_.Source -ceq "registry+https://github.com/rust-lang/crates.io-index"
    })
    if ($Matches.Count -ne 1 -or $Matches[0].Checksum -cne $Expected[$Name]) {
        throw "Cargo.lock does not match the pinned Slint 1.19.1 record for $Name."
    }
}
if ($Expected.Count -ne 13) { throw "The P0.96 package fixture must contain exactly thirteen rows." }

$RunnerText = Get-Content -LiteralPath $Runner -Raw
foreach ($Required in @(
    "slint-ui/slint",
    "v1.19.1",
    "5d235f5fbf237c74d18c1c6af4dd1821fe46acd0",
    "GPL-3.0-only OR LicenseRef-Slint-Royalty-free-2.0 OR LicenseRef-Slint-Software-3.0",
    "REUSE.toml",
    "cargo tree"
)) {
    if (-not $RunnerText.Contains($Required)) { throw "P0.96 runner is missing required evidence scope: $Required" }
}

Import-Module $PinnedModule -Force
$EmptyBlob = Get-GitBlobSha1FromBytes -Bytes ([byte[]]@())
$AbcBlob = Get-GitBlobSha1FromBytes -Bytes ([System.Text.Encoding]::UTF8.GetBytes("abc"))
if ($EmptyBlob -cne "e69de29bb2d1d6434b8b29ae775ad8c2e48c5391") {
    throw "Pinned source helper failed the empty Git blob SHA-1 fixture."
}
if ($AbcBlob -cne "f2ba8f84ab5c1bce84a7b441cb1959cfc7093b7f") {
    throw "Pinned source helper failed the abc Git blob SHA-1 fixture."
}

Write-Host "[PASS] P0.96 PowerShell syntax, lockfile checksums, package fixtures and Git blob hash fixtures passed."
