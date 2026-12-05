[CmdletBinding()]
param(
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path

if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("meowCord-license-inventory-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
}

$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null

$targets = @(
    [pscustomobject]@{
        Name = "slint-tokio"
        Manifest = "poc/slint-tokio-windows/Cargo.toml"
        Package = "meowcord-slint-tokio-poc"
    },
    [pscustomobject]@{
        Name = "livekit-windows"
        Manifest = "poc/livekit-windows/Cargo.toml"
        Package = "meowcord-livekit-windows-poc"
    }
)

$inventory = New-Object System.Collections.Generic.List[object]
$lockfileRecords = New-Object System.Collections.Generic.List[object]
$licenseEvidenceRecords = New-Object System.Collections.Generic.List[object]
$licenseEvidenceDirectory = Join-Path $OutputDirectory "license-files"

function Invoke-CargoLockGeneration {
    param(
        [string]$ManifestPath,
        [string]$LogPath
    )

    Push-Location $RepoRoot
    try {
        $output = @(& cargo generate-lockfile --manifest-path $ManifestPath 2>&1)
        $exitCode = $LASTEXITCODE
    }
    finally {
        Pop-Location
    }

    if ($output.Count -eq 0) {
        Set-Content -LiteralPath $LogPath -Value "(no output)" -Encoding UTF8
    }
    else {
        $output | ForEach-Object { $_.ToString() } | Set-Content -LiteralPath $LogPath -Encoding UTF8
    }

    if ($exitCode -ne 0) {
        throw "cargo generate-lockfile failed for '$ManifestPath' with exit code $exitCode. See '$LogPath'."
    }
}


function Add-LicenseEvidenceFile {
    param(
        [string]$TargetName,
        [string]$PackageName,
        [string]$PackageVersion,
        [string]$PackageId,
        [string]$PackageDirectory,
        [string]$LicensePath,
        [string]$Origin,
        [System.Collections.Generic.List[object]]$Records,
        [string]$EvidenceDirectory,
        [hashtable]$SeenPaths
    )

    if ([string]::IsNullOrWhiteSpace($LicensePath)) {
        return
    }

    $trimCharacters = [char[]]@([System.IO.Path]::DirectorySeparatorChar, [System.IO.Path]::AltDirectorySeparatorChar)
    $packageRoot = [System.IO.Path]::GetFullPath($PackageDirectory).TrimEnd($trimCharacters)
    $rootPrefix = $packageRoot + [System.IO.Path]::DirectorySeparatorChar
    $resolvedLicensePath = [System.IO.Path]::GetFullPath($LicensePath)

    # Only copy files addressed inside the resolved package source directory.
    if (-not $resolvedLicensePath.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
        return
    }
    if (-not (Test-Path -LiteralPath $resolvedLicensePath -PathType Leaf)) {
        return
    }
    if ($SeenPaths.ContainsKey($resolvedLicensePath)) {
        return
    }
    $SeenPaths[$resolvedLicensePath] = $true

    $identityBytes = [System.Text.Encoding]::UTF8.GetBytes($PackageId)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $identityHash = [System.BitConverter]::ToString($sha.ComputeHash($identityBytes)).Replace("-", "").Substring(0, 12)
    }
    finally {
        $sha.Dispose()
    }

    $safeName = ($PackageName -replace '[^A-Za-z0-9._-]', '_')
    $safeVersion = ($PackageVersion -replace '[^A-Za-z0-9._-]', '_')
    $packageFolder = "$safeName-$safeVersion-$identityHash"
    $destinationDirectory = Join-Path $EvidenceDirectory (Join-Path $TargetName $packageFolder)
    New-Item -ItemType Directory -Path $destinationDirectory -Force | Out-Null

    $relativePath = $resolvedLicensePath.Substring($rootPrefix.Length).Replace("\", "/")
    $relativeArtifactPath = $relativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar)
    $destinationPath = Join-Path $destinationDirectory $relativeArtifactPath
    $destinationParent = Split-Path -Parent $destinationPath
    New-Item -ItemType Directory -Path $destinationParent -Force | Out-Null
    Copy-Item -LiteralPath $resolvedLicensePath -Destination $destinationPath -Force

    [void]$Records.Add([pscustomobject]@{
        Project = $TargetName
        Package = $PackageName
        Version = $PackageVersion
        PackageId = $PackageId
        Origin = $Origin
        RelativePath = $relativePath
        ArtifactPath = $destinationPath
        SizeBytes = (Get-Item -LiteralPath $resolvedLicensePath).Length
        Sha256 = (Get-FileHash -LiteralPath $resolvedLicensePath -Algorithm SHA256).Hash
    })
}

function Get-LicenseInventory {
    param(
        [pscustomobject]$Target
    )

    $manifestPath = Join-Path $RepoRoot $Target.Manifest
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        throw "Cargo manifest not found: $manifestPath"
    }

    $projectDirectory = Split-Path -Parent $manifestPath
    $lockfilePath = Join-Path $projectDirectory "Cargo.lock"
    $lockfileExisted = Test-Path -LiteralPath $lockfilePath -PathType Leaf
    $generatedLockfile = -not $lockfileExisted
    $slug = $Target.Name
    $metadataLog = Join-Path $OutputDirectory "$slug-metadata-stderr.log"
    $lockLog = Join-Path $OutputDirectory "$slug-lock-generation.log"

    try {
        if ($generatedLockfile) {
            Write-Host "Generating a temporary lockfile for $($Target.Package)..."
            Invoke-CargoLockGeneration -ManifestPath $manifestPath -LogPath $lockLog
        }

        Push-Location $RepoRoot
        try {
            $metadataJsonLines = @(& cargo metadata --manifest-path $manifestPath --all-features --format-version 1 --locked 2> $metadataLog)
            $metadataExitCode = $LASTEXITCODE
        }
        finally {
            Pop-Location
        }

        if ($metadataExitCode -ne 0) {
            $diagnostics = ""
            if (Test-Path -LiteralPath $metadataLog -PathType Leaf) {
                $diagnostics = Get-Content -LiteralPath $metadataLog -Raw
            }
            throw "cargo metadata failed for '$($Target.Manifest)' with exit code $metadataExitCode. $diagnostics"
        }

        $metadataJson = $metadataJsonLines -join [Environment]::NewLine
        $metadata = $metadataJson | ConvertFrom-Json

        $resolvedIds = @{}
        if ($null -ne $metadata.resolve -and $null -ne $metadata.resolve.nodes) {
            foreach ($node in $metadata.resolve.nodes) {
                $resolvedIds[[string]$node.id] = $true
            }
        }

        $workspaceIds = @{}
        foreach ($id in $metadata.workspace_members) {
            $workspaceIds[[string]$id] = $true
        }

        $packages = @(
            $metadata.packages |
                Where-Object { $resolvedIds.Count -eq 0 -or $resolvedIds.ContainsKey([string]$_.id) } |
                Sort-Object name, version, id
        )

        if ($packages.Count -eq 0) {
            throw "Cargo metadata returned no resolved packages for '$($Target.Manifest)'."
        }

        foreach ($package in $packages) {
            $licenseExpression = [string]$package.license
            $licenseFileDeclared = [string]$package.license_file
            $licenseFileExists = $false
            $licenseFilePath = ""
            $packageDirectory = Split-Path -Parent ([string]$package.manifest_path)

            if (-not [string]::IsNullOrWhiteSpace($licenseFileDeclared)) {
                if ([System.IO.Path]::IsPathRooted($licenseFileDeclared)) {
                    $licenseFilePath = [System.IO.Path]::GetFullPath($licenseFileDeclared)
                }
                else {
                    $licenseFilePath = [System.IO.Path]::GetFullPath((Join-Path $packageDirectory $licenseFileDeclared))
                }
                $licenseFileExists = Test-Path -LiteralPath $licenseFilePath -PathType Leaf
            }

            $licenseStatus = "LICENSE_UNDECLARED"
            if (-not [string]::IsNullOrWhiteSpace($licenseExpression)) {
                $licenseStatus = "SPDX_DECLARED_UNVALIDATED"
            }
            elseif (-not [string]::IsNullOrWhiteSpace($licenseFileDeclared) -and $licenseFileExists) {
                $licenseStatus = "LICENSE_FILE_PRESENT_REVIEW_REQUIRED"
            }
            elseif (-not [string]::IsNullOrWhiteSpace($licenseFileDeclared)) {
                $licenseStatus = "LICENSE_FILE_MISSING"
            }


            $packageId = [string]$package.id
            $seenLicenseEvidencePaths = @{}

            if ($licenseFileExists) {
                Add-LicenseEvidenceFile -TargetName $Target.Name -PackageName ([string]$package.name) -PackageVersion ([string]$package.version) -PackageId $packageId -PackageDirectory $packageDirectory -LicensePath $licenseFilePath -Origin "declared license_file" -Records $licenseEvidenceRecords -EvidenceDirectory $licenseEvidenceDirectory -SeenPaths $seenLicenseEvidencePaths
            }

            # Capture common package-root license and notice files even when Cargo
            # only supplies a license expression and no explicit license_file path.
            $rootEvidenceFiles = @(
                Get-ChildItem -LiteralPath $packageDirectory -File -ErrorAction SilentlyContinue |
                    Where-Object { $_.Name -match '^(LICENSE|LICENCE|COPYING|COPYRIGHT|NOTICE|UNLICENSE)([._-].*)?\z' } |
                    Sort-Object Name
            )
            foreach ($evidenceFile in $rootEvidenceFiles) {
                Add-LicenseEvidenceFile -TargetName $Target.Name -PackageName ([string]$package.name) -PackageVersion ([string]$package.version) -PackageId $packageId -PackageDirectory $packageDirectory -LicensePath $evidenceFile.FullName -Origin "package-root license/notice filename" -Records $licenseEvidenceRecords -EvidenceDirectory $licenseEvidenceDirectory -SeenPaths $seenLicenseEvidencePaths
            }

            $packageEvidence = @($licenseEvidenceRecords | Where-Object { $_.PackageId -eq $packageId -and $_.Project -eq $Target.Name })

            $source = [string]$package.source
            if ([string]::IsNullOrWhiteSpace($source)) {
                $source = "local/workspace"
            }

            $packageKind = "dependency"
            if ($workspaceIds.ContainsKey([string]$package.id)) {
                $packageKind = "workspace"
            }

            [void]$inventory.Add([pscustomobject]@{
                Project = $Target.Name
                Kind = $packageKind
                Name = [string]$package.name
                Version = [string]$package.version
                Source = $source
                LicenseExpression = $licenseExpression
                LicenseFileDeclared = $licenseFileDeclared
                LicenseFileExists = $licenseFileExists
                LicenseStatus = $licenseStatus
                LicenseEvidenceFileCount = $packageEvidence.Count
                LicenseEvidenceFiles = (($packageEvidence | ForEach-Object { $_.RelativePath } | Sort-Object -Unique) -join "; ")
                PackageId = $packageId
            })
        }

        $copiedLockfile = Join-Path $OutputDirectory "$slug-Cargo.lock"
        Copy-Item -LiteralPath $lockfilePath -Destination $copiedLockfile -Force
        $lockHash = (Get-FileHash -LiteralPath $lockfilePath -Algorithm SHA256).Hash

        [void]$lockfileRecords.Add([pscustomobject]@{
            Project = $Target.Name
            Path = $copiedLockfile
            Sha256 = $lockHash
            WasPresentInRepository = $lockfileExisted
            WasGeneratedForThisRun = $generatedLockfile
        })

        Write-Host "[PASS] Inventory generated for $($Target.Package): $($packages.Count) resolved packages"
    }
    finally {
        if ($generatedLockfile -and (Test-Path -LiteralPath $lockfilePath -PathType Leaf)) {
            Remove-Item -LiteralPath $lockfilePath -Force
        }
    }
}

Get-Command "cargo" -ErrorAction Stop | Out-Null
& cargo --version
if ($LASTEXITCODE -ne 0) {
    throw "Unable to read the Cargo version."
}

foreach ($target in $targets) {
    Get-LicenseInventory -Target $target
}

$csvPath = Join-Path $OutputDirectory "dependency-license-inventory.csv"
$inventory |
    Sort-Object Project, Name, Version, Source |
    Export-Csv -LiteralPath $csvPath -NoTypeInformation -Encoding UTF8


$evidenceCsvPath = Join-Path $OutputDirectory "dependency-license-evidence-files.csv"
if ($licenseEvidenceRecords.Count -gt 0) {
    $licenseEvidenceRecords |
        Sort-Object Project, Package, Version, RelativePath |
        Select-Object Project, Package, Version, PackageId, Origin, RelativePath, ArtifactPath, SizeBytes, Sha256 |
        Export-Csv -LiteralPath $evidenceCsvPath -NoTypeInformation -Encoding UTF8
}
else {
    $evidenceHeader = @("Project", "Package", "Version", "PackageId", "Origin", "RelativePath", "ArtifactPath", "SizeBytes", "Sha256") -join ","
    Set-Content -LiteralPath $evidenceCsvPath -Value $evidenceHeader -Encoding UTF8
}


$reportPath = Join-Path $OutputDirectory "dependency-license-inventory.md"
$report = New-Object System.Collections.Generic.List[string]
$report.Add("# meowCord Dependency License Inventory")
$report.Add("")
$generatedAt = Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz'
$cargoVersion = ((& cargo --version) -join " ").Trim()
if ($LASTEXITCODE -ne 0) {
    throw "Unable to record the Cargo version in the report."
}
$report.Add("- Generated: $generatedAt")
$report.Add("- Cargo: $cargoVersion")
$report.Add('- Resolution: `cargo metadata --all-features --locked` for each isolated PoC')
$report.Add('- Output directory: ' + $OutputDirectory)
$report.Add("")
$report.Add("> This is a machine-generated inventory of Cargo package metadata. It is not a legal opinion, an SPDX expression validation, a license compatibility decision, or a review of bundled native binaries and source license texts.")
$report.Add("")
$report.Add("## Project summaries")
$report.Add("")

foreach ($target in $targets) {
    $projectPackages = @($inventory | Where-Object { $_.Project -eq $target.Name })
    $missing = @($projectPackages | Where-Object { $_.LicenseStatus -eq "LICENSE_UNDECLARED" -or $_.LicenseStatus -eq "LICENSE_FILE_MISSING" })
    $declared = @($projectPackages | Where-Object { $_.LicenseStatus -eq "SPDX_DECLARED_UNVALIDATED" })
    $fileOnly = @($projectPackages | Where-Object { $_.LicenseStatus -eq "LICENSE_FILE_PRESENT_REVIEW_REQUIRED" })

    $lock = $lockfileRecords | Where-Object { $_.Project -eq $target.Name } | Select-Object -First 1
    $lockOrigin = "present before inventory"
    if ($lock.WasGeneratedForThisRun) {
        $lockOrigin = "generated temporarily for this inventory; not retained in the repository"
    }

    $report.Add("### $($target.Package)")
    $report.Add("")
    $report.Add("- Resolved packages: $($projectPackages.Count)")
    $report.Add("- SPDX license expressions declared: $($declared.Count)")
    $report.Add("- License-file-only declarations: $($fileOnly.Count)")
    $report.Add("- Missing declarations or missing declared files: $($missing.Count)")
    $projectEvidence = @($licenseEvidenceRecords | Where-Object { $_.Project -eq $target.Name })
    $report.Add("- Candidate license/notice source files captured: $($projectEvidence.Count)")
    $report.Add("- Lockfile: $lockOrigin")
    $report.Add('- Lockfile SHA-256: `' + $lock.Sha256 + '`')
    $report.Add("")
}

$report.Add("## Package inventory")
$report.Add("")
$report.Add("| Project | Kind | Package | Version | Declared license | License file | Status |")
$report.Add("|---|---|---|---|---|---|---|")

foreach ($item in ($inventory | Sort-Object Project, Name, Version, Source)) {
    $license = $item.LicenseExpression
    if ([string]::IsNullOrWhiteSpace($license)) {
        $license = "(none)"
    }
    $licenseFile = $item.LicenseFileDeclared
    if ([string]::IsNullOrWhiteSpace($licenseFile)) {
        $licenseFile = "(none)"
    }
    $safe = @($item.Project, $item.Kind, $item.Name, $item.Version, $license, $licenseFile, $item.LicenseStatus) |
        ForEach-Object { ([string]$_).Replace("|", "\|").Replace("`r", " ").Replace("`n", " ") }
    $report.Add("| $($safe -join ' | ') |")
}

$report.Add("")
$report.Add("## Source license and notice file evidence")
$report.Add("")
$report.Add("Candidate files matching common package-root names (LICENSE, LICENCE, COPYING, COPYRIGHT, NOTICE and UNLICENSE, including suffixed variants) and existing in-package `license_file` declarations are copied into the `license-files/` artifact directory. `dependency-license-evidence-files.csv` records package identity, source-relative path, evidence origin, file size and SHA-256.")
$report.Add("")
$report.Add("> These files are evidence for human review, not proof that a package has disclosed every applicable license, that a file is authoritative, or that the dependency graph is license-compatible.")
$report.Add("")

$report.Add("## Lockfile snapshots")
$report.Add("")
$report.Add('The corresponding `*-Cargo.lock` files are included in the workflow artifact. A lockfile generated only for this inventory run is deleted from the working tree after its snapshot is copied, so this script does not silently introduce unreviewed lockfiles.')
$report.Add("")

foreach ($lock in $lockfileRecords) {
    $report.Add('- **' + $lock.Project + '**: SHA-256 `' + $lock.Sha256 + '`; repository lockfile present: ' + $lock.WasPresentInRepository + '; generated temporarily: ' + $lock.WasGeneratedForThisRun + '.')
}

$report.Add("")
$report.Add("## Review required before distribution")
$report.Add("")
$report.Add("1. Review every declared SPDX expression and inspect any license-file-only declaration against the package source.")
$report.Add("2. Resolve every missing license declaration and every missing declared license file.")
$report.Add("3. Review license compatibility for the intended distribution model, including Slint's licensing options and required attribution/disclosure.")
$report.Add("4. Inspect bundled native/WebRTC components and their notices separately; Cargo package metadata alone is not a complete inventory of redistributed materials.")
$report.Add("5. Commit and review the exact Cargo.lock files intended for release builds. The included lockfile snapshots are the exact dependency resolutions used for this report.")

Set-Content -LiteralPath $reportPath -Value $report -Encoding UTF8

Write-Host ""
Write-Host "Dependency license inventory complete."
Write-Host "Markdown report: $reportPath"
Write-Host "CSV inventory: $csvPath"
Write-Host "License evidence CSV: $evidenceCsvPath"
Write-Host "License text/notice copies: $licenseEvidenceDirectory"
Write-Host "Lockfile snapshots: $OutputDirectory"
Write-Host "Review the report and attached lockfiles; no license compatibility verdict was inferred."
 } |
                    Sort-Object Name
            )
            foreach ($evidenceFile in $rootEvidenceFiles) {
                Add-LicenseEvidenceFile -TargetName $Target.Name -PackageName ([string]$package.name) -PackageVersion ([string]$package.version) -PackageId $packageId -PackageDirectory $packageDirectory -LicensePath $evidenceFile.FullName -Origin "package-root license/notice filename" -Records $licenseEvidenceRecords -EvidenceDirectory $licenseEvidenceDirectory -SeenPaths $seenLicenseEvidencePaths
            }

            $packageEvidence = @($licenseEvidenceRecords | Where-Object { $_.PackageId -eq $packageId -and $_.Project -eq $Target.Name })

            $source = [string]$package.source
            if ([string]::IsNullOrWhiteSpace($source)) {
                $source = "local/workspace"
            }

            $packageKind = "dependency"
            if ($workspaceIds.ContainsKey([string]$package.id)) {
                $packageKind = "workspace"
            }

            [void]$inventory.Add([pscustomobject]@{
                Project = $Target.Name
                Kind = $packageKind
                Name = [string]$package.name
                Version = [string]$package.version
                Source = $source
                LicenseExpression = $licenseExpression
                LicenseFileDeclared = $licenseFileDeclared
                LicenseFileExists = $licenseFileExists
                LicenseStatus = $licenseStatus
                LicenseEvidenceFileCount = $packageEvidence.Count
                LicenseEvidenceFiles = (($packageEvidence | ForEach-Object { $_.RelativePath } | Sort-Object -Unique) -join "; ")
                PackageId = $packageId
            })
        }

        $copiedLockfile = Join-Path $OutputDirectory "$slug-Cargo.lock"
        Copy-Item -LiteralPath $lockfilePath -Destination $copiedLockfile -Force
        $lockHash = (Get-FileHash -LiteralPath $lockfilePath -Algorithm SHA256).Hash

        [void]$lockfileRecords.Add([pscustomobject]@{
            Project = $Target.Name
            Path = $copiedLockfile
            Sha256 = $lockHash
            WasPresentInRepository = $lockfileExisted
            WasGeneratedForThisRun = $generatedLockfile
        })

        Write-Host "[PASS] Inventory generated for $($Target.Package): $($packages.Count) resolved packages"
    }
    finally {
        if ($generatedLockfile -and (Test-Path -LiteralPath $lockfilePath -PathType Leaf)) {
            Remove-Item -LiteralPath $lockfilePath -Force
        }
    }
}

Get-Command "cargo" -ErrorAction Stop | Out-Null
& cargo --version
if ($LASTEXITCODE -ne 0) {
    throw "Unable to read the Cargo version."
}

foreach ($target in $targets) {
    Get-LicenseInventory -Target $target
}

$csvPath = Join-Path $OutputDirectory "dependency-license-inventory.csv"
$inventory |
    Sort-Object Project, Name, Version, Source |
    Export-Csv -LiteralPath $csvPath -NoTypeInformation -Encoding UTF8


$evidenceCsvPath = Join-Path $OutputDirectory "dependency-license-evidence-files.csv"
if ($licenseEvidenceRecords.Count -gt 0) {
    $licenseEvidenceRecords |
        Sort-Object Project, Package, Version, RelativePath |
        Select-Object Project, Package, Version, PackageId, Origin, RelativePath, ArtifactPath, SizeBytes, Sha256 |
        Export-Csv -LiteralPath $evidenceCsvPath -NoTypeInformation -Encoding UTF8
}
else {
    Set-Content -LiteralPath $evidenceCsvPath -Value '"Project","Package","Version","PackageId","Origin","RelativePath","ArtifactPath","SizeBytes","Sha256"' -Encoding UTF8
}


$reportPath = Join-Path $OutputDirectory "dependency-license-inventory.md"
$report = New-Object System.Collections.Generic.List[string]
$report.Add("# meowCord Dependency License Inventory")
$report.Add("")
$generatedAt = Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz'
$cargoVersion = ((& cargo --version) -join " ").Trim()
if ($LASTEXITCODE -ne 0) {
    throw "Unable to record the Cargo version in the report."
}
$report.Add("- Generated: $generatedAt")
$report.Add("- Cargo: $cargoVersion")
$report.Add('- Resolution: `cargo metadata --all-features --locked` for each isolated PoC')
$report.Add('- Output directory: ' + $OutputDirectory)
$report.Add("")
$report.Add("> This is a machine-generated inventory of Cargo package metadata. It is not a legal opinion, an SPDX expression validation, a license compatibility decision, or a review of bundled native binaries and source license texts.")
$report.Add("")
$report.Add("## Project summaries")
$report.Add("")

foreach ($target in $targets) {
    $projectPackages = @($inventory | Where-Object { $_.Project -eq $target.Name })
    $missing = @($projectPackages | Where-Object { $_.LicenseStatus -eq "LICENSE_UNDECLARED" -or $_.LicenseStatus -eq "LICENSE_FILE_MISSING" })
    $declared = @($projectPackages | Where-Object { $_.LicenseStatus -eq "SPDX_DECLARED_UNVALIDATED" })
    $fileOnly = @($projectPackages | Where-Object { $_.LicenseStatus -eq "LICENSE_FILE_PRESENT_REVIEW_REQUIRED" })

    $lock = $lockfileRecords | Where-Object { $_.Project -eq $target.Name } | Select-Object -First 1
    $lockOrigin = "present before inventory"
    if ($lock.WasGeneratedForThisRun) {
        $lockOrigin = "generated temporarily for this inventory; not retained in the repository"
    }

    $report.Add("### $($target.Package)")
    $report.Add("")
    $report.Add("- Resolved packages: $($projectPackages.Count)")
    $report.Add("- SPDX license expressions declared: $($declared.Count)")
    $report.Add("- License-file-only declarations: $($fileOnly.Count)")
    $report.Add("- Missing declarations or missing declared files: $($missing.Count)")
    $projectEvidence = @($licenseEvidenceRecords | Where-Object { $_.Project -eq $target.Name })
    $report.Add("- Candidate license/notice source files captured: $($projectEvidence.Count)")
    $report.Add("- Lockfile: $lockOrigin")
    $report.Add('- Lockfile SHA-256: `' + $lock.Sha256 + '`')
    $report.Add("")
}

$report.Add("## Package inventory")
$report.Add("")
$report.Add("| Project | Kind | Package | Version | Declared license | License file | Status |")
$report.Add("|---|---|---|---|---|---|---|")

foreach ($item in ($inventory | Sort-Object Project, Name, Version, Source)) {
    $license = $item.LicenseExpression
    if ([string]::IsNullOrWhiteSpace($license)) {
        $license = "(none)"
    }
    $licenseFile = $item.LicenseFileDeclared
    if ([string]::IsNullOrWhiteSpace($licenseFile)) {
        $licenseFile = "(none)"
    }
    $safe = @($item.Project, $item.Kind, $item.Name, $item.Version, $license, $licenseFile, $item.LicenseStatus) |
        ForEach-Object { ([string]$_).Replace("|", "\|").Replace("`r", " ").Replace("`n", " ") }
    $report.Add("| $($safe -join ' | ') |")
}

$report.Add("")
$report.Add("## Source license and notice file evidence")
$report.Add("")
$report.Add("Candidate files matching common package-root names (LICENSE, LICENCE, COPYING, COPYRIGHT, NOTICE and UNLICENSE, including suffixed variants) and existing in-package `license_file` declarations are copied into the `license-files/` artifact directory. `dependency-license-evidence-files.csv` records package identity, source-relative path, evidence origin, file size and SHA-256.")
$report.Add("")
$report.Add("> These files are evidence for human review, not proof that a package has disclosed every applicable license, that a file is authoritative, or that the dependency graph is license-compatible.")
$report.Add("")

$report.Add("## Lockfile snapshots")
$report.Add("")
$report.Add('The corresponding `*-Cargo.lock` files are included in the workflow artifact. A lockfile generated only for this inventory run is deleted from the working tree after its snapshot is copied, so this script does not silently introduce unreviewed lockfiles.')
$report.Add("")

foreach ($lock in $lockfileRecords) {
    $report.Add('- **' + $lock.Project + '**: SHA-256 `' + $lock.Sha256 + '`; repository lockfile present: ' + $lock.WasPresentInRepository + '; generated temporarily: ' + $lock.WasGeneratedForThisRun + '.')
}

$report.Add("")
$report.Add("## Review required before distribution")
$report.Add("")
$report.Add("1. Review every declared SPDX expression and inspect any license-file-only declaration against the package source.")
$report.Add("2. Resolve every missing license declaration and every missing declared license file.")
$report.Add("3. Review license compatibility for the intended distribution model, including Slint's licensing options and required attribution/disclosure.")
$report.Add("4. Inspect bundled native/WebRTC components and their notices separately; Cargo package metadata alone is not a complete inventory of redistributed materials.")
$report.Add("5. Commit and review the exact Cargo.lock files intended for release builds. The included lockfile snapshots are the exact dependency resolutions used for this report.")

Set-Content -LiteralPath $reportPath -Value $report -Encoding UTF8

Write-Host ""
Write-Host "Dependency license inventory complete."
Write-Host "Markdown report: $reportPath"
Write-Host "CSV inventory: $csvPath"
Write-Host "License evidence CSV: $evidenceCsvPath"
Write-Host "License text/notice copies: $licenseEvidenceDirectory"
Write-Host "Lockfile snapshots: $OutputDirectory"
Write-Host "Review the report and attached lockfiles; no license compatibility verdict was inferred."
