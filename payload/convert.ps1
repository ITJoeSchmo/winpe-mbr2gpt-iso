# Find an MBR disk containing a Windows installation.
$bootDisk = Get-Disk |
    Where-Object { $_.PartitionStyle -eq 'MBR' } |
    ForEach-Object {
        $disk = $_

        Get-Partition -DiskNumber $disk.Number | ForEach-Object {
            $driveLetter = $_.DriveLetter

            if ($driveLetter -and (Test-Path "${driveLetter}:\Windows\System32\")) {
                [PSCustomObject]@{
                    Number = $disk.Number
                    Letter = $driveLetter
                }
            }
        }
    } |
    Select-Object -First 1

if (-not $bootDisk) {
    Write-Output 'No MBR Windows disk found. Exiting.'
    exit 1
}

$diskIndex = $bootDisk.Number

Write-Output "Found Windows MBR disk $diskIndex."

MBR2GPT.EXE /validate /disk:$diskIndex

if ($LASTEXITCODE -ne 0) {
    Write-Output "Validation failed on disk $diskIndex. Aborting."
    exit $LASTEXITCODE
}

MBR2GPT.EXE /convert /disk:$diskIndex
exit $LASTEXITCODE