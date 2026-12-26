[CmdletBinding()]
param([string]$CargoLockPath,[string]$RegistryCacheRoot,[string]$OutputDirectory,[string]$ExpectedChecksumForFixture)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$packageName = "scoped-tls-hkt"
$version = "0.1.5"
$packageRoot = "scoped-tls-hkt-0.1.5"
$repositoryUrl = "https://github.com/Diggsey/scoped-tls-hkt"
$sourceRepository = "Diggsey/scoped-tls-hkt"
$licenseExpression = "MIT/Apache-2.0"
$fixedChecksum = "e9603871ffe5df3ac39cb624790c296dbd47a400d202f56bf3e414045099524d"
$expectedChecksum = if ([string]::IsNullOrWhiteSpace($ExpectedChecksumForFixture)) { $fixedChecksum } else { $ExpectedChecksumForFixture.ToLowerInvariant() }
if ($expectedChecksum -notmatch '^[0-9a-f]{64}$') { throw "Expected checksum must be a 64-character SHA-256 value." }

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\")).Path
if ([string]::IsNullOrWhiteSpace($CargoLockPath)) { $CargoLockPath = Join-Path $repoRoot "poc\slint-tokio-windows\Cargo.lock" }
if ([string]::IsNullOrWhiteSpace($RegistryCacheRoot)) {
    $cargoHome = if ($env:CARGO_HOME) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE ".cargo" }
    $RegistryCacheRoot = Join-Path $cargoHome "registry\cache"
}
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) { $OutputDirectory = Join-Path ([IO.Path]::GetTempPath()) ("meowCord-scoped-tls-hkt-0.1.5-" + (Get-Date -Format "yyyyMMdd-HHmmss")) }
$CargoLockPath = [IO.Path]::GetFullPath($CargoLockPath)
$RegistryCacheRoot = [IO.Path]::GetFullPath($RegistryCacheRoot)
$OutputDirectory = [IO.Path]::GetFullPath($OutputDirectory)
if (-not (Test-Path -LiteralPath $CargoLockPath -PathType Leaf)) { throw "Cargo.lock not found." }
if (-not (Test-Path -LiteralPath $RegistryCacheRoot -PathType Container)) { throw "Cargo registry cache not found." }
$tar = Get-Command tar.exe -ErrorAction SilentlyContinue
if ($null -eq $tar) { throw "tar.exe is required." }

function Get-Sha256([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function Get-TomlString([string]$Text,[string]$Key) {
    $m = [regex]::Match($Text,'(?m)^\s*' + [regex]::Escape($Key) + '\s*=\s*"(?<v>[^"]*)"\s*(?:#.*)?$')
    if ($m.Success) { return [string]$m.Groups["v"].Value }
    return ""
}
function Assert-SafeEntry([string]$Entry) {
    $n = $Entry.Replace("\","/")
    if ([string]::IsNullOrWhiteSpace($n) -or $n.StartsWith("/") -or $n -match '^[A-Za-z]:' -or $n -match '(^|/)\.\.?(/|$)' -or $n.Contains(":") -or $n -match '[\x00-\x1f]') { throw "Unsafe archive entry: '$Entry'." }
    $trimmed = $n.TrimEnd("/")
    if ($trimmed -cne $packageRoot -and -not $trimmed.StartsWith("$packageRoot/",[StringComparison]::Ordinal)) { throw "Archive entry is outside package root: '$Entry'." }
}

$lockText = Get-Content -LiteralPath $CargoLockPath -Raw
$blocks = [regex]::Matches($lockText,'(?ms)^\[\[package\]\]\s*(?<body>.*?)(?=^\[\[package\]\]|\z)')
$matches = @()
foreach ($block in $blocks) {
    $body = [string]$block.Groups["body"].Value
    $nm = [regex]::Match($body,'(?m)^name\s*=\s*"(?<v>[^"]+)"\s*$')
    $vm = [regex]::Match($body,'(?m)^version\s*=\s*"(?<v>[^"]+)"\s*$')
    $sm = [regex]::Match($body,'(?m)^source\s*=\s*"(?<v>[^"]+)"\s*$')
    $cm = [regex]::Match($body,'(?m)^checksum\s*=\s*"(?<v>[0-9a-fA-F]{64})"\s*$')
    if ($nm.Success -and $vm.Success -and $sm.Success -and $cm.Success -and $nm.Groups["v"].Value -ceq $packageName -and $vm.Groups["v"].Value -ceq $version -and $sm.Groups["v"].Value -ceq "registry+https://github.com/rust-lang/crates.io-index") {
        $matches += [pscustomobject]@{Checksum=$cm.Groups["v"].Value.ToLowerInvariant()}
    }
}
if ($matches.Count -ne 1 -or $matches[0].Checksum -cne $expectedChecksum) { throw "Expected one scoped-tls-hkt 0.1.5 Cargo.lock row with checksum $expectedChecksum; found $($matches.Count)." }

$archiveName = "$packageName-$version.crate"
$cached = @(Get-ChildItem -LiteralPath $RegistryCacheRoot -Filter $archiveName -File -Recurse)
$sourceArchive = $null
foreach ($item in $cached) { if ((Get-Sha256 $item.FullName) -ceq $expectedChecksum) { $sourceArchive=$item; break } }
if ($null -eq $sourceArchive) { throw "No cached $archiveName matches Cargo.lock." }

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$archiveDir = Join-Path $OutputDirectory "crate-archives"
$treeRoot = Join-Path $OutputDirectory "package-tree"
$licenseRoot = Join-Path $OutputDirectory "license-files"
New-Item -ItemType Directory -Path $archiveDir,$treeRoot,$licenseRoot -Force | Out-Null
$savedArchive = Join-Path $archiveDir $archiveName
Copy-Item -LiteralPath $sourceArchive.FullName -Destination $savedArchive -Force
$listing = @(& $tar.Source -tzf $savedArchive 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $listing.Count -eq 0) { throw "Could not list the crate archive." }
if (@($listing | Group-Object { $_.Replace("\","/").TrimEnd("/") } | Where-Object Count -gt 1).Count -gt 0) { throw "Archive contains duplicate member paths." }
foreach ($entry in $listing) { Assert-SafeEntry ([string]$entry) }
$verbose = @(& $tar.Source -tvzf $savedArchive 2>&1 | ForEach-Object { $_.ToString() })
if ($LASTEXITCODE -ne 0 -or $verbose.Count -eq 0) { throw "Could not inspect archive member types." }
foreach ($entry in $verbose) { if ($entry.Length -gt 0 -and $entry[0] -notin @("-","d")) { throw "Non-regular archive member: $entry" } }
& $tar.Source -xzf $savedArchive -C $treeRoot | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Could not extract crate archive." }
$packageDir = Join-Path $treeRoot $packageRoot
if (-not (Test-Path -LiteralPath $packageDir -PathType Container)) { throw "Expected package root missing." }
$reparse = @(Get-ChildItem -LiteralPath $packageDir -Force -Recurse | Where-Object { ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0 })
if ($reparse.Count -gt 0) { throw "Archive contains reparse points." }

$manifest = Join-Path $packageDir "Cargo.toml"
$originalManifest = Join-Path $packageDir "Cargo.toml.orig"
$vcsPath = Join-Path $packageDir ".cargo_vcs_info.json"
foreach ($f in @($manifest,$originalManifest,$vcsPath)) { if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { throw "Required package metadata missing: $f" } }
foreach ($f in @($manifest,$originalManifest)) {
    $text = Get-Content -LiteralPath $f -Raw
    if ((Get-TomlString $text "name") -cne $packageName -or (Get-TomlString $text "version") -cne $version -or (Get-TomlString $text "license") -cne $licenseExpression -or (Get-TomlString $text "repository") -cne $repositoryUrl) {
        throw "Package manifest identity, repository or raw license mismatch."
    }
}
$vcs = Get-Content -LiteralPath $vcsPath -Raw | ConvertFrom-Json
$vcsCommit = ([string]$vcs.git.sha1).ToLowerInvariant()
$vcsPackagePath = ""
if ($null -ne $vcs.PSObject.Properties["path_in_vcs"]) { $vcsPackagePath = ([string]$vcs.PSObject.Properties["path_in_vcs"].Value).Replace("\","/").Trim("/") }
if ($vcsPackagePath -eq ".") { $vcsPackagePath = "" }
if ($vcsCommit -notmatch '^[0-9a-f]{40}$' -or $vcsPackagePath -cne "") { throw "Embedded Cargo VCS commit/path is invalid: '$vcsCommit' / '$vcsPackagePath'." }
foreach ($f in @("LICENSE-APACHE","LICENSE-MIT","README.md","src/lib.rs")) { if (-not (Test-Path -LiteralPath (Join-Path $packageDir $f) -PathType Leaf)) { throw "Required published file missing: $f" } }

$rows = [Collections.Generic.List[object]]::new()
$candidates = [Collections.Generic.List[string]]::new()
foreach ($file in @(Get-ChildItem -LiteralPath $packageDir -File -Recurse -Force)) {
    $relative = $file.FullName.Substring($packageDir.Length).TrimStart([IO.Path]::DirectorySeparatorChar,[IO.Path]::AltDirectorySeparatorChar).Replace("\","/")
    $leaf = [IO.Path]::GetFileName($relative)
    $role = "PUBLISHED_SOURCE_OR_PACKAGE_CONTEXT"
    if ($relative -in @("Cargo.lock",".cargo_vcs_info.json","Cargo.toml")) { $role="GENERATED_CARGO_PACKAGE_METADATA" }
    elseif ($relative -ceq "Cargo.toml.orig") { $role="ORIGINAL_PUBLISHED_MANIFEST" }
    if ($leaf -match '^(?i:LICENSE|COPYING|NOTICE|COPYRIGHT|AUTHORS)([-_.].*)?$') {
        $candidates.Add($relative)
        $target = Join-Path $licenseRoot $relative
        New-Item -ItemType Directory -Path (Split-Path -Parent $target) -Force | Out-Null
        Copy-Item -LiteralPath $file.FullName -Destination $target -Force
        $role="PACKAGE_LICENSE_TEXT_CANDIDATE"
    }
    $rows.Add([pscustomobject]@{Package=$packageName;Version=$version;RelativePath=$relative;Role=$role;SizeBytes=[int64]$file.Length;Sha256=(Get-Sha256 $file.FullName)})
}
$candidateSet = @($candidates | Sort-Object)
if (($candidateSet -join ";") -cne "LICENSE-APACHE;LICENSE-MIT") { throw "Expected exactly LICENSE-APACHE and LICENSE-MIT; found $($candidateSet -join ', ')." }
$rows | Export-Csv -LiteralPath (Join-Path $OutputDirectory "scoped-tls-hkt-package-files.csv") -NoTypeInformation -Encoding UTF8
[pscustomobject]@{Project="slint-tokio";Package=$packageName;Version=$version;CargoLockSha256=$expectedChecksum;ArchiveChecksumMatchesCargoLock="True"} | Export-Csv -LiteralPath (Join-Path $OutputDirectory "scoped-tls-hkt-lock-verification.csv") -NoTypeInformation -Encoding UTF8
$archiveRow = [pscustomobject]@{
    Project="slint-tokio";Package=$packageName;Version=$version;RegistryArchive=$archiveName
    CargoLockSha256=$expectedChecksum;ArchiveSha256=(Get-Sha256 $savedArchive);ArchiveSizeBytes=[int64](Get-Item -LiteralPath $savedArchive).Length
    ArchiveChecksumMatchesCargoLock="True";LicenseExpressionOriginal=$licenseExpression;LicenseExpressionInterpretation="UNRESOLVED_LEGACY_SLASH"
    RepositoryUrl=$repositoryUrl;SourceRepository=$sourceRepository;ReleaseTag="NOT_ASSERTED";ReleaseTagCommit=""
    CargoVcsMetadataPresent="True";VcsCommit=$vcsCommit;VcsPathInRepository=$vcsPackagePath
    ArchiveMemberCount=$rows.Count;LicenseNoticeCandidateCount=$candidateSet.Count;LicenseNoticeCandidatePaths=($candidateSet -join ";")
    BuildScriptPresent=(Test-Path -LiteralPath (Join-Path $packageDir "build.rs") -PathType Leaf).ToString()
}
$archiveRow | Export-Csv -LiteralPath (Join-Path $OutputDirectory "scoped-tls-hkt-crate-archive.csv") -NoTypeInformation -Encoding UTF8
$summary = @("# scoped-tls-hkt 0.1.5 Archive Evidence","","- Archive SHA-256: $($archiveRow.ArchiveSha256)","- Archive size: $($archiveRow.ArchiveSizeBytes) bytes","- Cargo.lock checksum: $expectedChecksum; exact match: True","- Original license expression: $licenseExpression (unresolved legacy slash)","- Upstream repository: $sourceRepository","- Embedded Cargo VCS commit: $vcsCommit","- Release tag: not asserted","- Candidate files: $($candidateSet -join ', ')")
Set-Content -LiteralPath (Join-Path $OutputDirectory "scoped-tls-hkt-crate-archive-summary.md") -Value $summary -Encoding UTF8
Write-Host "[PASS] Exact archive matches the Slint/Tokio Cargo.lock checksum."
Write-Host "[PASS] Published manifest identity, source repository and embedded VCS commit validated."
Write-Host "[PASS] LICENSE-APACHE and LICENSE-MIT separately preserved and hashed."
Write-Host "[PASS] Original MIT/Apache-2.0 string remains unresolved; no SPDX operator inferred."
