#Requires -RunAsAdministrator

$AdkRoot = 'C:\Program Files (x86)\Windows Kits\10\Assessment and Deployment Kit'
$WinPERoot = "$AdkRoot\Windows Preinstallation Environment"
$DeploymentTools = "$AdkRoot\Deployment Tools"

$BuildPath = 'C:\WinPE_Build'
$MountPath = 'C:\WinPE_Mount'
$OutputISO = 'C:\WinPE_MBR2GPT.iso'

$OCs = "$WinPERoot\amd64\WinPE_OCs"
$OscdimgPath = "$DeploymentTools\amd64\Oscdimg"
$Oscdimg = "$OscdimgPath\oscdimg.exe"
$Etfsboot = "$OscdimgPath\etfsboot.com"
$Efisys = "$OscdimgPath\efisys_noprompt.bin"
$Copype = "$WinPERoot\copype.cmd"
$PayloadPath = Join-Path $PSScriptRoot 'payload'

$RequiredFiles = @(
    $Copype
    $Oscdimg
    $Etfsboot
    $Efisys
    (Join-Path $PayloadPath 'startnet.cmd')
    (Join-Path $PayloadPath 'convert.ps1')
)

$MissingFiles = $RequiredFiles | Where-Object { -not (Test-Path -LiteralPath $_) }

if ($MissingFiles) {
    Write-Error "Required files were not found:`n$($MissingFiles -join "`n")"
    exit 1
}

Remove-Item -LiteralPath $BuildPath -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $MountPath -Recurse -Force -ErrorAction SilentlyContinue

Write-Host 'Creating WinPE working files...'
& $Copype amd64 $BuildPath

if ($LASTEXITCODE -ne 0) {
    throw "copype failed with exit code $LASTEXITCODE."
}

New-Item -ItemType Directory -Path $MountPath -Force | Out-Null

$BootWim = Join-Path $BuildPath 'media\sources\boot.wim'

Write-Host 'Mounting WinPE image...'
& DISM.EXE /Mount-Image /ImageFile:$BootWim /Index:1 /MountDir:$MountPath

if ($LASTEXITCODE -ne 0) {
    throw "DISM failed to mount boot.wim with exit code $LASTEXITCODE."
}

$Packages = @(
    'WinPE-WMI.cab'
    'WinPE-NetFX.cab'
    'WinPE-Scripting.cab'
    'WinPE-PowerShell.cab'
    'WinPE-StorageWMI.cab'
)

foreach ($Package in $Packages) {
    $PackagePath = Join-Path $OCs $Package

    Write-Host "Adding $Package..."
    & DISM.EXE /Add-Package /Image:$MountPath /PackagePath:$PackagePath

    if ($LASTEXITCODE -ne 0) {
        throw "Failed to add $Package with exit code $LASTEXITCODE."
    }
}

$System32 = Join-Path $MountPath 'Windows\System32'

Write-Host 'Copying MBR2GPT payload...'

Copy-Item `
    -LiteralPath (Join-Path $PayloadPath 'startnet.cmd') `
    -Destination (Join-Path $System32 'startnet.cmd') `
    -Force

Copy-Item `
    -LiteralPath (Join-Path $PayloadPath 'convert.ps1') `
    -Destination (Join-Path $System32 'convert.ps1') `
    -Force

Write-Host 'Committing WinPE image...'
& DISM.EXE /Unmount-Image /MountDir:$MountPath /Commit

if ($LASTEXITCODE -ne 0) {
    throw "DISM failed to commit boot.wim with exit code $LASTEXITCODE."
}

$BootData = '2#p0,e,b"{0}"#pEF,e,b"{1}"' -f $Etfsboot, $Efisys

Write-Host 'Creating bootable ISO...'
& $Oscdimg `
    "-bootdata:$BootData" `
    -u2 `
    -udfver102 `
    (Join-Path $BuildPath 'media') `
    $OutputISO

if ($LASTEXITCODE -ne 0) {
    throw "oscdimg failed with exit code $LASTEXITCODE."
}

Write-Host ''
Write-Host "ISO created successfully: $OutputISO" -ForegroundColor Green