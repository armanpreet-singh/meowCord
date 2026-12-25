# Validates PowerShell parser syntax for the repository's dependency-inventory scripts.
# Kept outside the workflow YAML to stay below GitHub Actions' workflow-file size limit.

$scriptText = Get-Content -LiteralPath scripts/windows/Export-DependencyLicenseInventory.ps1 -Raw
[void][scriptblock]::Create($scriptText)
$uiKit022ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2UIKit022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($uiKit022ArchiveText)
$uiKit022ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2UIKit022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($uiKit022ArchiveTestText)
$uiKit022SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2UIKit022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($uiKit022SourceText)
$uiKit022SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2UIKit022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($uiKit022SourceTestText)
$userNotifications022ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2UserNotifications022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($userNotifications022ArchiveText)
$userNotifications022ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2UserNotifications022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($userNotifications022ArchiveTestText)
$userNotifications022SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2UserNotifications022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($userNotifications022SourceText)
$userNotifications022SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2UserNotifications022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($userNotifications022SourceTestText)
$profiling118ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Profiling118CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($profiling118ArchiveText)
$profiling118ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Profiling118CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($profiling118ArchiveTestText)
$profiling118SourceText = Get-Content -LiteralPath scripts/windows/Export-Profiling118UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($profiling118SourceText)
$profiling118SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Profiling118UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($profiling118SourceTestText)
$coreFoundation032ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreFoundation032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreFoundation032ArchiveText)
$coreFoundation032ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreFoundation032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreFoundation032ArchiveTestText)
$coreFoundation032SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreFoundation032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreFoundation032SourceText)
$coreFoundation032SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreFoundation032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreFoundation032SourceTestText)
$coreGraphics032ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreGraphics032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreGraphics032ArchiveText)
$coreGraphics032ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreGraphics032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreGraphics032ArchiveTestText)
$coreGraphics032SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreGraphics032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreGraphics032SourceText)
$coreGraphics032SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreGraphics032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreGraphics032SourceTestText)
$coreText032ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreText032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreText032ArchiveText)
$coreText032ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreText032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreText032ArchiveTestText)
$coreText032SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreText032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreText032SourceText)
$coreText032SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreText032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreText032SourceTestText)
$encode410ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2Encode410CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($encode410ArchiveText)
$encode410ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2Encode410CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($encode410ArchiveTestText)
$encode410SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2Encode410WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($encode410SourceText)
$encode410SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2Encode410WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($encode410SourceTestText)
$ioSurface032ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2IoSurface032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($ioSurface032ArchiveText)
$ioSurface032ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2IoSurface032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($ioSurface032ArchiveTestText)
$ioSurface032SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2IoSurface032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($ioSurface032SourceText)
$ioSurface032SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2IoSurface032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($ioSurface032SourceTestText)
$cloudKit032ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2CloudKit032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($cloudKit032ArchiveText)
$cloudKit032ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CloudKit032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($cloudKit032ArchiveTestText)
$cloudKit032SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2CloudKit032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($cloudKit032SourceText)
$cloudKit032SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CloudKit032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($cloudKit032SourceTestText)
$coreData032ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreData032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreData032ArchiveText)
$coreData032ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreData032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreData032ArchiveTestText)
$coreData032SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreData032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreData032SourceText)
$coreData032SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreData032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreData032SourceTestText)
$coreImage032ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreImage032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreImage032ArchiveText)
$coreImage032ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreImage032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreImage032ArchiveTestText)
$coreImage032SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreImage032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreImage032SourceText)
$coreImage032SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreImage032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreImage032SourceTestText)
$coreLocation032ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreLocation032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreLocation032ArchiveText)
$coreLocation032ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreLocation032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreLocation032ArchiveTestText)
$coreLocation032SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreLocation032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreLocation032SourceText)
$coreLocation032SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreLocation032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreLocation032SourceTestText)
$quartzCore032ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2QuartzCore032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($quartzCore032ArchiveText)
$quartzCore032ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2QuartzCore032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($quartzCore032ArchiveTestText)
$quartzCore032SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2QuartzCore032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($quartzCore032SourceText)
$quartzCore032SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2QuartzCore032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($quartzCore032SourceTestText)
$uiKit032ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2UIKit032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($uiKit032ArchiveText)
$uiKit032ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2UIKit032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($uiKit032ArchiveTestText)
$uiKit032SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2UIKit032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($uiKit032SourceText)
$uiKit032SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2UIKit032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($uiKit032SourceTestText)
$userNotifications032ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2UserNotifications032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($userNotifications032ArchiveText)
$userNotifications032ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2UserNotifications032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($userNotifications032ArchiveTestText)
$userNotifications032SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2UserNotifications032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($userNotifications032SourceText)
$userNotifications032SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2UserNotifications032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($userNotifications032SourceTestText)
$metal032ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2Metal032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($metal032ArchiveText)
$metal032ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2Metal032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($metal032ArchiveTestText)
$metal032SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2Metal032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($metal032SourceText)
$metal032SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2Metal032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($metal032SourceTestText)
$clipboardWin550ArchiveText = Get-Content -LiteralPath scripts/windows/Export-ClipboardWin550CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($clipboardWin550ArchiveText)
$clipboardWin550ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-ClipboardWin550CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($clipboardWin550ArchiveTestText)
$clipboardWin550SourceText = Get-Content -LiteralPath scripts/windows/Export-ClipboardWin550WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($clipboardWin550SourceText)
$clipboardWin550SourceTestText = Get-Content -LiteralPath scripts/windows/Test-ClipboardWin550WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($clipboardWin550SourceTestText)
$dispatch020ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Dispatch020CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($dispatch020ArchiveText)
$dispatch020ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Dispatch020CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($dispatch020ArchiveTestText)
$dispatch020SourceText = Get-Content -LiteralPath scripts/windows/Export-Dispatch020UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($dispatch020SourceText)
$dispatch020SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Dispatch020UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($dispatch020SourceTestText)
$drmFourcc220ArchiveText = Get-Content -LiteralPath scripts/windows/Export-DrmFourcc220CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($drmFourcc220ArchiveText)
$drmFourcc220ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-DrmFourcc220CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($drmFourcc220ArchiveTestText)
$drmFourcc220SourceText = Get-Content -LiteralPath scripts/windows/Export-DrmFourcc220UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($drmFourcc220SourceText)
$drmFourcc220SourceTestText = Get-Content -LiteralPath scripts/windows/Test-DrmFourcc220UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($drmFourcc220SourceTestText)
$glGenerator014ArchiveText = Get-Content -LiteralPath scripts/windows/Export-GlGenerator014CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($glGenerator014ArchiveText)
$glGenerator014ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-GlGenerator014CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($glGenerator014ArchiveTestText)
$glGenerator014SourceText = Get-Content -LiteralPath scripts/windows/Export-GlGenerator014UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($glGenerator014SourceText)
$glGenerator014SourceTestText = Get-Content -LiteralPath scripts/windows/Test-GlGenerator014UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($glGenerator014SourceTestText)
$khronosApi310ArchiveText = Get-Content -LiteralPath scripts/windows/Export-KhronosApi310CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($khronosApi310ArchiveText)
$khronosApi310ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-KhronosApi310CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($khronosApi310ArchiveTestText)
$khronosApi310SourceText = Get-Content -LiteralPath scripts/windows/Export-KhronosApi310UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($khronosApi310SourceText)
$khronosApi310SourceTestText = Get-Content -LiteralPath scripts/windows/Test-KhronosApi310UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($khronosApi310SourceTestText)
$khronosApi310InvokeText = Get-Content -LiteralPath scripts/windows/Invoke-KhronosApi310Evidence.ps1 -Raw
[void][scriptblock]::Create($khronosApi310InvokeText)
$libseatPairArchiveText = Get-Content -LiteralPath scripts/windows/Export-LibseatPairCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($libseatPairArchiveText)
$libseatPairArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-LibseatPairCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($libseatPairArchiveTestText)
$libseatPairSourceText = Get-Content -LiteralPath scripts/windows/Export-LibseatPairUpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($libseatPairSourceText)
$libseatPairSourceTestText = Get-Content -LiteralPath scripts/windows/Test-LibseatPairUpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($libseatPairSourceTestText)
$libseatPairInvokeText = Get-Content -LiteralPath scripts/windows/Invoke-LibseatPairEvidence.ps1 -Raw
[void][scriptblock]::Create($libseatPairInvokeText)
$rspolib012ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Rspolib012CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($rspolib012ArchiveText)
$rspolib012ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Rspolib012CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($rspolib012ArchiveTestText)
$rspolib012SourceText = Get-Content -LiteralPath scripts/windows/Export-Rspolib012UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($rspolib012SourceText)
$rspolib012SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Rspolib012UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($rspolib012SourceTestText)
$rspolib012InvokeText = Get-Content -LiteralPath scripts/windows/Invoke-Rspolib012Evidence.ps1 -Raw
[void][scriptblock]::Create($rspolib012InvokeText)
$taffy0151ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Taffy015CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($taffy0151ArchiveText)
$taffy0151ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Taffy015CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($taffy0151ArchiveTestText)
$taffy0151SourceText = Get-Content -LiteralPath scripts/windows/Export-Taffy015UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($taffy0151SourceText)
$taffy0151SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Taffy015UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($taffy0151SourceTestText)
$taffy0151InvokeText = Get-Content -LiteralPath scripts/windows/Invoke-Taffy015Evidence.ps1 -Raw
[void][scriptblock]::Create($taffy0151InvokeText)
$vtablePairArchiveText = Get-Content -LiteralPath scripts/windows/Export-VtablePairCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($vtablePairArchiveText)
$vtablePairArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-VtablePairCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($vtablePairArchiveTestText)
$vtablePairSourceText = Get-Content -LiteralPath scripts/windows/Export-VtablePairUpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($vtablePairSourceText)
$vtablePairSourceTestText = Get-Content -LiteralPath scripts/windows/Test-VtablePairUpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($vtablePairSourceTestText)
$vtablePairInvokeText = Get-Content -LiteralPath scripts/windows/Invoke-VtablePairEvidence.ps1 -Raw
[void][scriptblock]::Create($vtablePairInvokeText)
$vtablePairScriptsTestText = Get-Content -LiteralPath scripts/windows/Test-VtablePairEvidenceScripts.ps1 -Raw
[void][scriptblock]::Create($vtablePairScriptsTestText)
$constFieldOffsetPairArchiveText = Get-Content -LiteralPath scripts/windows/Export-ConstFieldOffsetPairCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($constFieldOffsetPairArchiveText)
$constFieldOffsetPairArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-ConstFieldOffsetPairCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($constFieldOffsetPairArchiveTestText)
$constFieldOffsetPairSourceText = Get-Content -LiteralPath scripts/windows/Export-ConstFieldOffsetPairUpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($constFieldOffsetPairSourceText)
$constFieldOffsetPairSourceTestText = Get-Content -LiteralPath scripts/windows/Test-ConstFieldOffsetPairUpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($constFieldOffsetPairSourceTestText)
$constFieldOffsetPairInvokeText = Get-Content -LiteralPath scripts/windows/Invoke-ConstFieldOffsetPairEvidence.ps1 -Raw
[void][scriptblock]::Create($constFieldOffsetPairInvokeText)
$constFieldOffsetPairScriptsTestText = Get-Content -LiteralPath scripts/windows/Test-ConstFieldOffsetPairEvidenceScripts.ps1 -Raw
[void][scriptblock]::Create($constFieldOffsetPairScriptsTestText)
$objcSysArchiveText = Get-Content -LiteralPath scripts/windows/Export-ObjcSysCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($objcSysArchiveText)
$objcSysArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-ObjcSysCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($objcSysArchiveTestText)
$objcSysSourceText = Get-Content -LiteralPath scripts/windows/Export-ObjcSysUpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($objcSysSourceText)
$objcSysSourceTestText = Get-Content -LiteralPath scripts/windows/Test-ObjcSysUpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($objcSysSourceTestText)
$objcSysInvokeText = Get-Content -LiteralPath scripts/windows/Invoke-ObjcSys035Evidence.ps1 -Raw
[void][scriptblock]::Create($objcSysInvokeText)
$objcSysScriptsTestText = Get-Content -LiteralPath scripts/windows/Test-ObjcSysEvidenceScripts.ps1 -Raw
[void][scriptblock]::Create($objcSysScriptsTestText)
$spirvArchiveText = Get-Content -LiteralPath scripts/windows/Export-Spirv040ArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($spirvArchiveText)
$spirvArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Spirv040ArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($spirvArchiveTestText)
$spirvSourceText = Get-Content -LiteralPath scripts/windows/Export-Spirv040UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($spirvSourceText)
$spirvSourceTestText = Get-Content -LiteralPath scripts/windows/Test-Spirv040UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($spirvSourceTestText)
$spirvInvokeText = Get-Content -LiteralPath scripts/windows/Invoke-Spirv040Evidence.ps1 -Raw
[void][scriptblock]::Create($spirvInvokeText)
$spirvScriptsTestText = Get-Content -LiteralPath scripts/windows/Test-Spirv040EvidenceScripts.ps1 -Raw
[void][scriptblock]::Create($spirvScriptsTestText)
$spdxScriptText = Get-Content -LiteralPath scripts/windows/Validate-DependencyLicenseExpressions.ps1 -Raw
[void][scriptblock]::Create($spdxScriptText)
$queueScriptText = Get-Content -LiteralPath scripts/windows/New-PackageLicenseReviewQueue.ps1 -Raw
[void][scriptblock]::Create($queueScriptText)
$queueTestText = Get-Content -LiteralPath scripts/windows/Test-PackageLicenseReviewQueue.ps1 -Raw
[void][scriptblock]::Create($queueTestText)
$crateEvidenceText = Get-Content -LiteralPath scripts/windows/Export-LiveKitCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($crateEvidenceText)
$crateEvidenceTestText = Get-Content -LiteralPath scripts/windows/Test-LiveKitCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($crateEvidenceTestText)
$workspaceEvidenceText = Get-Content -LiteralPath scripts/windows/Export-LiveKitWorkspaceLicenseProvenance.ps1 -Raw
[void][scriptblock]::Create($workspaceEvidenceText)
$workspaceEvidenceTestText = Get-Content -LiteralPath scripts/windows/Test-LiveKitWorkspaceLicenseProvenance.ps1 -Raw
[void][scriptblock]::Create($workspaceEvidenceTestText)
$appKit032ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2AppKit032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($appKit032ArchiveText)
$appKit032ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2AppKit032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($appKit032ArchiveTestText)
$appKit032SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2AppKit032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($appKit032SourceText)
$appKit032SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2AppKit032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($appKit032SourceTestText)
$foundation032ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2Foundation032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($foundation032ArchiveText)
$foundation032ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2Foundation032CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($foundation032ArchiveTestText)
$foundation032SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2Foundation032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($foundation032SourceText)
$foundation032SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2Foundation032WorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($foundation032SourceTestText)
$foundation022ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2Foundation022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($foundation022ArchiveText)
$foundation022ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2Foundation022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($foundation022ArchiveTestText)
$foundation022SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2Foundation022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($foundation022SourceText)
$foundation022SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2Foundation022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($foundation022SourceTestText)
$cloudKit022ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2CloudKit022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($cloudKit022ArchiveText)
$cloudKit022ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CloudKit022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($cloudKit022ArchiveTestText)
$cloudKit022SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2CloudKit022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($cloudKit022SourceText)
$cloudKit022SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CloudKit022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($cloudKit022SourceTestText)

$contacts022ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2Contacts022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($contacts022ArchiveText)
$contacts022ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2Contacts022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($contacts022ArchiveTestText)
$contacts022SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2Contacts022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($contacts022SourceText)
$contacts022SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2Contacts022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($contacts022SourceTestText)
$coreData022ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreData022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreData022ArchiveText)
$coreData022ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreData022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreData022ArchiveTestText)
$coreData022SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreData022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreData022SourceText)
$coreData022SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreData022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreData022SourceTestText)
$coreImage022ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreImage022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreImage022ArchiveText)
$coreImage022ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreImage022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreImage022ArchiveTestText)
$coreImage022SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreImage022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreImage022SourceText)
$coreImage022SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreImage022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreImage022SourceTestText)
$coreLocation022ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreLocation022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreLocation022ArchiveText)
$coreLocation022ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreLocation022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($coreLocation022ArchiveTestText)
$coreLocation022SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2CoreLocation022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreLocation022SourceText)
$coreLocation022SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CoreLocation022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($coreLocation022SourceTestText)
$linkPresentation022ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2LinkPresentation022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($linkPresentation022ArchiveText)
$linkPresentation022ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2LinkPresentation022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($linkPresentation022ArchiveTestText)
$linkPresentation022SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2LinkPresentation022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($linkPresentation022SourceText)
$linkPresentation022SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2LinkPresentation022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($linkPresentation022SourceTestText)
$metal022ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2Metal022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($metal022ArchiveText)
$metal022ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2Metal022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($metal022ArchiveTestText)
$metal022SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2Metal022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($metal022SourceText)
$metal022SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2Metal022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($metal022SourceTestText)
$quartzCore022ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2QuartzCore022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($quartzCore022ArchiveText)
$quartzCore022ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2QuartzCore022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($quartzCore022ArchiveTestText)
$quartzCore022SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2QuartzCore022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($quartzCore022SourceText)
$quartzCore022SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2QuartzCore022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($quartzCore022SourceTestText)
$symbols022ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2Symbols022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($symbols022ArchiveText)
$symbols022ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2Symbols022CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($symbols022ArchiveTestText)
$symbols022SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2Symbols022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($symbols022SourceText)
$symbols022SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2Symbols022UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($symbols022SourceTestText)
$pinnedGitSourceModuleText = Get-Content -LiteralPath scripts/windows/PinnedGitSourceEvidence.psm1 -Raw
[void][scriptblock]::Create($pinnedGitSourceModuleText)
$pinnedGitSourceTestText = Get-Content -LiteralPath scripts/windows/Test-PinnedGitSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($pinnedGitSourceTestText)
$packageScopeCrosswalkText = Get-Content -LiteralPath scripts/windows/Test-LiveKitPackageLicenseScopeCrosswalk.ps1 -Raw
[void][scriptblock]::Create($packageScopeCrosswalkText)
$slintArchiveText = Get-Content -LiteralPath scripts/windows/Export-SlintHelperCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($slintArchiveText)
$slintArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-SlintHelperCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($slintArchiveTestText)
$slintSourceText = Get-Content -LiteralPath scripts/windows/Export-SlintHelperWorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($slintSourceText)
$slintSourceTestText = Get-Content -LiteralPath scripts/windows/Test-SlintHelperWorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($slintSourceTestText)
$jniArchiveText = Get-Content -LiteralPath scripts/windows/Export-JniCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($jniArchiveText)
$jniArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-JniCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($jniArchiveTestText)
$jniSourceText = Get-Content -LiteralPath scripts/windows/Export-JniWorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($jniSourceText)
$jniSourceTestText = Get-Content -LiteralPath scripts/windows/Test-JniWorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($jniSourceTestText)
$pbjsonArchiveText = Get-Content -LiteralPath scripts/windows/Export-PbjsonCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($pbjsonArchiveText)
$pbjsonArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-PbjsonCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($pbjsonArchiveTestText)
$pbjsonSourceText = Get-Content -LiteralPath scripts/windows/Export-PbjsonWorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($pbjsonSourceText)
$pbjsonSourceTestText = Get-Content -LiteralPath scripts/windows/Test-PbjsonWorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($pbjsonSourceTestText)
$androidNdkArchiveText = Get-Content -LiteralPath scripts/windows/Export-AndroidNdkCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($androidNdkArchiveText)
$androidNdkArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-AndroidNdkCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($androidNdkArchiveTestText)
$androidNdkSourceText = Get-Content -LiteralPath scripts/windows/Export-AndroidNdkWorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($androidNdkSourceText)
$androidNdkSourceTestText = Get-Content -LiteralPath scripts/windows/Test-AndroidNdkWorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($androidNdkSourceTestText)
$lyonArchiveText = Get-Content -LiteralPath scripts/windows/Export-LyonCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($lyonArchiveText)
$lyonArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-LyonCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($lyonArchiveTestText)
$lyonSourceText = Get-Content -LiteralPath scripts/windows/Export-LyonWorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($lyonSourceText)
$lyonSourceTestText = Get-Content -LiteralPath scripts/windows/Test-LyonWorkspaceSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($lyonSourceTestText)
$refiArchiveText = Get-Content -LiteralPath scripts/windows/Export-RefiCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($refiArchiveText)
$refiArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-RefiCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($refiArchiveTestText)
$refiSourceText = Get-Content -LiteralPath scripts/windows/Export-RefiUpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($refiSourceText)
$refiSourceTestText = Get-Content -LiteralPath scripts/windows/Test-RefiUpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($refiSourceTestText)
$block2ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Block2CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($block2ArchiveText)
$block2ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Block2CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($block2ArchiveTestText)
$block2SourceText = Get-Content -LiteralPath scripts/windows/Export-Block2UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($block2SourceText)
$block2SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Block2UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($block2SourceTestText)
$dispatch2ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Dispatch2CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($dispatch2ArchiveText)
$dispatch2ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Dispatch2CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($dispatch2ArchiveTestText)
$dispatch2SourceText = Get-Content -LiteralPath scripts/windows/Export-Dispatch2UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($dispatch2SourceText)
$dispatch2SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Dispatch2UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($dispatch2SourceTestText)
$objc2ArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($objc2ArchiveText)
$objc2ArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2CrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($objc2ArchiveTestText)
$objc2SourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($objc2SourceText)
$objc2SourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($objc2SourceTestText)
$objc2LegacyArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2LegacyCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($objc2LegacyArchiveText)
$objc2LegacyArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2LegacyCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($objc2LegacyArchiveTestText)
$objc2LegacySourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2LegacyUpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($objc2LegacySourceText)
$objc2LegacySourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2LegacyUpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($objc2LegacySourceTestText)
$objcSysArchiveText = Get-Content -LiteralPath scripts/windows/Export-ObjcSysCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($objcSysArchiveText)
$objcSysArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-ObjcSysCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($objcSysArchiveTestText)
$objcSysSourceText = Get-Content -LiteralPath scripts/windows/Export-ObjcSysUpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($objcSysSourceText)
$objcSysSourceTestText = Get-Content -LiteralPath scripts/windows/Test-ObjcSysUpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($objcSysSourceTestText)
$spirvArchiveText = Get-Content -LiteralPath scripts/windows/Export-Spirv040ArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($spirvArchiveText)
$spirvArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Spirv040ArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($spirvArchiveTestText)
$spirvSourceText = Get-Content -LiteralPath scripts/windows/Export-Spirv040UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($spirvSourceText)
$spirvSourceTestText = Get-Content -LiteralPath scripts/windows/Test-Spirv040UpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($spirvSourceTestText)
$spirvInvokeText = Get-Content -LiteralPath scripts/windows/Invoke-Spirv040Evidence.ps1 -Raw
[void][scriptblock]::Create($spirvInvokeText)
$spirvScriptsTestText = Get-Content -LiteralPath scripts/windows/Test-Spirv040EvidenceScripts.ps1 -Raw
[void][scriptblock]::Create($spirvScriptsTestText)
$objc2FrameworkArchiveText = Get-Content -LiteralPath scripts/windows/Export-Objc2FrameworkCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($objc2FrameworkArchiveText)
$objc2FrameworkArchiveTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2FrameworkCrateArchiveEvidence.ps1 -Raw
[void][scriptblock]::Create($objc2FrameworkArchiveTestText)
$objc2FrameworkSourceText = Get-Content -LiteralPath scripts/windows/Export-Objc2FrameworkUpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($objc2FrameworkSourceText)
$objc2FrameworkSourceTestText = Get-Content -LiteralPath scripts/windows/Test-Objc2FrameworkUpstreamSourceEvidence.ps1 -Raw
[void][scriptblock]::Create($objc2FrameworkSourceTestText)
$spdxData = Get-Content -LiteralPath scripts/windows/data/spdx-license-list-3.29.0.json -Raw | ConvertFrom-Json
if ($spdxData.licenseListVersion -ne "3.29.0" -or $spdxData.licenses.Count -lt 700 -or $spdxData.exceptions.Count -lt 80) {
  throw "Pinned SPDX identifier data failed version or completeness checks."
}

