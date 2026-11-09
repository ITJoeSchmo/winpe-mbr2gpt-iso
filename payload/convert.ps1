# Find MBR boot disk - dynamically detected, filtered to only MBR + Windows files
$bootDisk = Get-Disk | Where-Object { $_.PartitionStyle -eq 'MBR' } | ForEach-Object {
    $disk = $_
    Get-Partition -DiskNumber $disk.Number | ForEach-Object {
        $driveLetter = $_.DriveLetter
        if ($driveLetter) {
            $hasWindows = Test-Path "${driveLetter}:\Windows\System32\"
            if ($hasWindows) {
                [PSCustomObject]@{
                    Number = $disk.Number
                    Letter = $driveLetter
                }
            }
        }
    }
} | Select-Object -First 1

if (-not $bootDisk) {
    Write-Output "No MBR boot disk found - already GPT or no active partition detected. Exiting."
    exit 1
}

$diskIndex = $bootDisk.Number
$logPath = "$($bootDisk.Letter):\Windows\Temp\"

# Countdown warning
$host.UI.RawUI.FlushInputBuffer()
$countdownSeconds = 300
$enterCount = 0

for ($i = $countdownSeconds; $i -gt 0; $i--) {
    Clear-Host
    Write-Host ""
    Write-Host ""
    Write-Host ""
    Write-Host ""
    Write-Host "  #################################################################" -ForegroundColor Red
    Write-Host "  #################################################################" -ForegroundColor Red
    Write-Host "  ##                                                             ##" -ForegroundColor Red
    Write-Host "  ##   MBR2GPT WILL CONVERT MBR DISK $diskIndex ($($bootDisk.Letter):\) TO GPT  ##" -ForegroundColor Red -BackgroundColor Yellow
    Write-Host "  ##                                                             ##" -ForegroundColor Red
    Write-Host "  ##             CONVERTING IN $i SECONDS                       ##" -ForegroundColor Red -BackgroundColor Yellow
    Write-Host "  ##                                                             ##" -ForegroundColor Red
    Write-Host "  ##   LOG: $logPath                                             ##" -ForegroundColor Red -BackgroundColor Yellow
    Write-Host "  ##                                                             ##" -ForegroundColor Red
    Write-Host "  #################################################################" -ForegroundColor Red
    Write-Host "  #################################################################" -ForegroundColor Red
    Write-Host ""
    Write-Host "  To cancel: CTRL+C, close this window, or shut down the VM." -ForegroundColor Yellow
    Write-Host "  Press ENTER twice to skip countdown and convert immediately." -ForegroundColor Green

    if ($enterCount -eq 1) {
        Write-Host "  Press ENTER again to confirm..." -ForegroundColor Green
    }

    $host.UI.RawUI.FlushInputBuffer()
    Start-Sleep -Seconds 1

    if ([System.Console]::KeyAvailable) {
        $key = [System.Console]::ReadKey($true)

        if ($key.Key -eq [System.ConsoleKey]::Enter) {
            $enterCount++

            if ($enterCount -ge 2) {
                Write-Host "  Countdown skipped. Proceeding with conversion..." -ForegroundColor Green
                Start-Sleep -Seconds 2
                break
            }
        }
        else {
            $enterCount = 0
        }
    }
}

# Validate before attempting conversion
MBR2GPT.EXE /validate /disk:$diskIndex /logs:$logPath

if ($LASTEXITCODE -ne 0) {
    Write-Output "Validation failed on disk $diskIndex. Aborting"
    Start-Sleep -Seconds 15
    exit $LASTEXITCODE
}

# Convert
MBR2GPT.EXE /convert /disk:$diskIndex /logs:$logPath
$convertResult = $LASTEXITCODE

Write-Output "Convert exit code: $convertResult"

Start-Sleep -Seconds 15
exit $convertResult