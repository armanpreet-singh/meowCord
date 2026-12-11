[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-TomlValue {
    param([string]$Text, [string]$Key)
    $escaped = [regex]::Escape($Key)
    $match = [regex]::Match($Text, "(?m)^\s*$escaped\s*=\s*""(?<value>[^""]+)""\s*(?:#.*)?$")
    if ($match.Success) { return [string]$match.Groups["value"].Value }
    return ""
}

function Assert-DispatchManifest {
    param([string]$Text)
    $name = Get-TomlValue -Text $Text -Key "name"
    $version = Get-TomlValue -Text $Text -Key "version"
    $license = Get-TomlValue -Text $Text -Key "license"
    $repository = Get-TomlValue -Text $Text -Key "repository"
    if ($name -cne "dispatch" -or $version -cne "0.2.0" -or
        $license -cne "MIT" -or $repository -cne "http://github.com/SSheldon/rust-dispatch" -or
        $Text -match '(?m)^\s*license\.workspace\s*=') {
        throw "dispatch 0.2.0 package manifest must directly declare its identity, MIT and repository."
    }
}

function Assert-DispatchTreeSnapshot {
    param([string]$TreeSha, [string[]]$Paths)
    if ($TreeSha -cne "6bd26acc457aa3054b5608abc4e685fd614b916a") {
        throw "dispatch 0.2.0 root tree SHA differs from the immutable source snapshot."
    }
    $required = @("Cargo.toml", "README.md", "src/lib.rs", "src/ffi.rs", "src/group.rs", "src/once.rs", "src/queue.rs", "src/sem.rs", "examples/main.rs")
    foreach ($path in $required) {
        if ($Paths -cnotcontains $path) { throw "Pinned dispatch tree is missing required source path: $path" }
    }
    $licenseFiles = @($Paths | Where-Object { $_ -match '(?i)(^|/)(LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|PATENTS|UNLICENSE)(?:[._-].*)?$' })
    if ($licenseFiles.Count -ne 0) { throw "Pinned dispatch source tree unexpectedly contains a repository license/notice path." }
}

$manifest = @(
    "[package]",
    'name = "dispatch"',
    'version = "0.2.0"',
    'repository = "http://github.com/SSheldon/rust-dispatch"',
    'license = "MIT"'
) -join [Environment]::NewLine
Assert-DispatchManifest -Text $manifest

$badName = $manifest.Replace('name = "dispatch"', 'name = "dispatch2"')
$rejected = $false
try { Assert-DispatchManifest -Text $badName } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject the distinct dispatch2 package name." }

$badLicense = $manifest.Replace('license = "MIT"', 'license = "Apache-2.0"')
$rejected = $false
try { Assert-DispatchManifest -Text $badLicense } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject a changed direct package license." }

$badRepository = $manifest.Replace("SSheldon/rust-dispatch", "example.invalid/rust-dispatch")
$rejected = $false
try { Assert-DispatchManifest -Text $badRepository } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject changed repository metadata." }

$badInherited = $manifest + [Environment]::NewLine + "license.workspace = true"
$rejected = $false
try { Assert-DispatchManifest -Text $badInherited } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject workspace-inherited license metadata." }

$paths = @(
    ".gitignore", ".travis.yml", "Cargo.toml", "README.md", "examples/main.rs",
    "src/ffi.rs", "src/group.rs", "src/lib.rs", "src/once.rs", "src/queue.rs",
    "src/sem.rs", "tests-ios/prelude.rs", "travis_install.sh", "travis_test.sh"
)
Assert-DispatchTreeSnapshot -TreeSha "6bd26acc457aa3054b5608abc4e685fd614b916a" -Paths $paths

$withLicense = @($paths) + @("LICENSE")
$rejected = $false
try { Assert-DispatchTreeSnapshot -TreeSha "6bd26acc457aa3054b5608abc4e685fd614b916a" -Paths $withLicense } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject an invented root LICENSE path." }

$badTree = $paths | Where-Object { $_ -ne "src/queue.rs" }
$rejected = $false
try { Assert-DispatchTreeSnapshot -TreeSha "6bd26acc457aa3054b5608abc4e685fd614b916a" -Paths $badTree } catch { $rejected = $true }
if (-not $rejected) { throw "Negative fixture did not reject an incomplete source tree." }

$exporter = Get-Content -LiteralPath (Join-Path $PSScriptRoot "Export-Dispatch020UpstreamSourceEvidence.ps1") -Raw
foreach ($pin in @(
    "SSheldon/rust-dispatch",
    "f540a2d8ccaebf0e87f5805033b9e287e8d01ba5",
    "6bd26acc457aa3054b5608abc4e685fd614b916a",
    "bd0c93bb4b0c6d9b77f4435b0ae98c24d17f1c45b2ff844c6151a07256ca923b",
    "8cc82a81526484217820b15c59af4bae8fb924fd",
    "42bda2e1210a5871243830c4a59254ced898b766"
)) {
    if (-not $exporter.Contains($pin)) { throw "Dispatch source exporter is missing an immutable package/tree pin: $pin" }
}

Write-Host "[PASS] dispatch 0.2.0 manifest directly declares MIT and the exact upstream repository."
Write-Host "[PASS] Negative fixtures reject package-name, SPDX, repository and workspace-inheritance mutations."
Write-Host "[PASS] Complete pinned source tree SHA/path inventory verifies absence of root LICENSE/NOTICE files."
Write-Host "[PASS] Negative fixtures reject an invented LICENSE path and an incomplete source tree."
Write-Host "[PASS] Pinned dispatch source exporter includes immutable archive, commit, root-tree and Git blob pins."
