[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$exporter=Join-Path $PSScriptRoot "Export-SlintHelperCrateArchiveEvidence.ps1"
if(-not(Test-Path -LiteralPath $exporter -PathType Leaf)){throw "Slint helper archive exporter not found: $exporter"}
$tarCommand=Get-Command tar.exe -ErrorAction SilentlyContinue
if($null -eq $tarCommand){throw "tar.exe is required for the Slint helper archive fixture."}
$packages=@(
 [pscustomobject]@{Name="const-field-offset";Version="0.2.1"},
 [pscustomobject]@{Name="const-field-offset-macro";Version="0.2.1"},
 [pscustomobject]@{Name="vtable";Version="0.5.1"},
 [pscustomobject]@{Name="vtable-macro";Version="0.5.1"}
)
function Assert-Equal{param([object]$Actual,[object]$Expected,[string]$Description);if([string]$Actual -cne [string]$Expected){throw "$Description failed. Expected '$Expected'; got '$Actual'."}}
function Get-Sha256{param([string]$Path);return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()}

$temp=Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-slint-helper-crate-test-"+[guid]::NewGuid().ToString("N"))
$cache=Join-Path $temp "registry-cache"
$source=Join-Path $temp "source"
$output=Join-Path $temp "output"
$negative=Join-Path $temp "negative"
$lock=Join-Path $temp "Cargo.lock"
$badLock=Join-Path $temp "Cargo-negative.lock"
New-Item -ItemType Directory -Path $cache -Force|Out-Null
New-Item -ItemType Directory -Path $source -Force|Out-Null
try{
 $entries=New-Object System.Collections.Generic.List[string]
 for($i=0;$i -lt $packages.Count;$i++){
  $pkg=$packages[$i];$root="$($pkg.Name)-$($pkg.Version)";$dir=Join-Path $source $root
  New-Item -ItemType Directory -Path $dir -Force|Out-Null
  Set-Content -LiteralPath (Join-Path $dir "Cargo.toml") -Value @("[package]",('name = "{0}"' -f $pkg.Name),('version = "{0}"' -f $pkg.Version),'license = "MIT OR Apache-2.0"') -Encoding UTF8
  Set-Content -LiteralPath (Join-Path $dir "Cargo.toml.orig") -Value @("[package]",('name = "{0}"' -f $pkg.Name),('version = "{0}"' -f $pkg.Version),'license.workspace = true') -Encoding UTF8
  if(($i%2)-eq 0){
   Set-Content -LiteralPath (Join-Path $dir "LICENSE-MIT") -Value "MIT fixture $root" -Encoding UTF8
   Set-Content -LiteralPath (Join-Path $dir "LICENSE-APACHE") -Value "Apache fixture $root" -Encoding UTF8
  }
  $archive=Join-Path $cache "$root.crate"
  & $tarCommand.Source -czf $archive -C $source $root
  if($LASTEXITCODE -ne 0 -or -not(Test-Path -LiteralPath $archive -PathType Leaf)){throw "Unable to create archive fixture for $root."}
  $checksum=Get-Sha256 -Path $archive
  $entries.Add(@("[[package]]",('name = "{0}"' -f $pkg.Name),('version = "{0}"' -f $pkg.Version),'source = "registry+https://github.com/rust-lang/crates.io-index"',('checksum = "{0}"' -f $checksum))-join [Environment]::NewLine)
 }
 Set-Content -LiteralPath $lock -Value ("version = 4"+[Environment]::NewLine+($entries -join ([Environment]::NewLine+[Environment]::NewLine))) -Encoding UTF8
 & $exporter -CargoLockPath $lock -RegistryCacheRoot $cache -OutputDirectory $output
 $archiveCsv=Join-Path $output "slint-helper-crate-archives.csv"
 $evidenceCsv=Join-Path $output "slint-helper-crate-evidence-files.csv"
 $hashCsv=Join-Path $output "slint-helper-crate-evidence-sha256.csv"
 foreach($path in @($archiveCsv,$evidenceCsv,$hashCsv)){if(-not(Test-Path -LiteralPath $path -PathType Leaf)){throw "Missing expected archive fixture output: $path"}}
 $archives=@(Import-Csv -LiteralPath $archiveCsv)
 $evidence=@(Import-Csv -LiteralPath $evidenceCsv)
 $hashes=@(Import-Csv -LiteralPath $hashCsv)
 Assert-Equal $archives.Count 4 "Package archive count"
 Assert-Equal @($archives|Where-Object{$_.ArchiveChecksumMatchesCargoLock -ne "True"}).Count 0 "Archive checksum mismatch count"
 Assert-Equal @($archives|Where-Object{$_.ManifestIdentityStatus -ne "MATCH"}).Count 0 "Published manifest mismatch count"
 Assert-Equal @($archives|Where-Object{$_.NormalizedManifestLicense -ne "MIT OR Apache-2.0"}).Count 0 "Published license expression count"
 Assert-Equal @($evidence|Where-Object{$_.EvidenceType -eq "PUBLISHED_CRATE_ARCHIVE"}).Count 4 "Retained archive byte count"
 Assert-Equal @($evidence|Where-Object{$_.EvidenceType -eq "NORMALIZED_PACKAGE_MANIFEST"}).Count 4 "Normalized manifest count"
 Assert-Equal @($archives|Where-Object{[int]$_.CandidateLicenseNoticeFileCount -gt 0}).Count 2 "Packages with synthetic license candidates"
 foreach($row in $evidence){
  if(-not(Test-Path -LiteralPath $row.ArtifactPath -PathType Leaf)){throw "Missing copied evidence: $($row.ArtifactPath)"}
  Assert-Equal (Get-Sha256 -Path $row.ArtifactPath) $row.Sha256 "Evidence hash for $($row.Package)/$($row.RelativePath)"
  Assert-Equal (Get-Item -LiteralPath $row.ArtifactPath).Length ([int64]$row.SizeBytes) "Evidence size for $($row.Package)/$($row.RelativePath)"
 }
 foreach($row in $hashes){
  $path=Join-Path $output $row.RelativePath.Replace("/",[System.IO.Path]::DirectorySeparatorChar)
  if(-not(Test-Path -LiteralPath $path -PathType Leaf)){throw "Manifest references missing file $path"}
  Assert-Equal (Get-Sha256 -Path $path) $row.Sha256 "Manifest hash for $($row.RelativePath)"
  Assert-Equal (Get-Item -LiteralPath $path).Length ([int64]$row.SizeBytes) "Manifest size for $($row.RelativePath)"
 }
 $bad=Get-Content -LiteralPath $lock -Raw
 $line=Get-Content -LiteralPath $lock|Where-Object{$_ -match '^\s*checksum\s*='}|Select-Object -First 1
 if([string]::IsNullOrWhiteSpace($line)){throw "Cannot locate negative checksum fixture line."}
 $idx=$bad.IndexOf($line,[System.StringComparison]::Ordinal)
 if($idx -lt 0){throw "Cannot locate exact checksum fixture text."}
 $replacement="checksum = "+[char]34+("0"*64)+[char]34
 $bad=$bad.Substring(0,$idx)+$replacement+$bad.Substring($idx+$line.Length)
 Set-Content -LiteralPath $badLock -Value $bad -Encoding UTF8
 $rejected=$false
 try{& $exporter -CargoLockPath $badLock -RegistryCacheRoot $cache -OutputDirectory $negative}catch{$rejected=$true}
 if(-not $rejected){throw "Exporter accepted a deliberately corrupted Cargo.lock checksum."}
 Write-Host "[PASS] Verified four exact Slint helper crate archives against Cargo.lock."
 Write-Host "[PASS] Verified normalized package identity and MIT OR Apache-2.0 expression."
 Write-Host "[PASS] Retained crate archives and captured package-contained license candidates."
 Write-Host "[PASS] Independently verified file evidence and manifest SHA-256/size data."
 Write-Host "[PASS] Rejected a deliberately corrupted Cargo.lock checksum."
}finally{
 if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Recurse -Force}
}
