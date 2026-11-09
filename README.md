# WinPE MBR2GPT ISO

Builds a bootable Windows PE ISO for automated offline MBR-to-GPT conversion using Microsoft's MBR2GPT utility.

## Overview

MBR2GPT can convert a Windows system disk from the legacy Master Boot Record (MBR) partition style to GUID Partition Table (GPT) without reinstalling Windows.

While MBR2GPT can normally run from the full Windows operating system, some conversions are better performed offline.

This project builds a customized Windows PE environment that automatically:

1. Boots into Windows PE.
2. Initializes WinPE with `wpeinit`.
3. Launches PowerShell.
4. Identifies an MBR disk containing a Windows installation.
5. Displays a five-minute safety countdown.
6. Validates the disk using MBR2GPT.
7. Converts the disk from MBR to GPT if validation succeeds.
8. Writes MBR2GPT logs to the Windows volume.
9. Shuts the system down when processing completes.

## Warning

This project modifies disk partitioning.

The generated ISO is designed for automated conversion. After booting, it automatically identifies an MBR disk containing a Windows installation and proceeds with MBR2GPT after a five-minute countdown.

Test the workflow thoroughly before using it against production systems.

## Safety Controls

The conversion process includes several safeguards:

- Only disks using the MBR partition style are considered.
- A Windows installation must be detected on the disk.
- A five-minute countdown occurs before conversion.
- Pressing Enter twice allows an operator to deliberately bypass the countdown.
- `MBR2GPT /validate` must succeed before conversion is attempted.
- Conversion is aborted if validation fails.

During the countdown, the WinPE session can also be stopped by closing the PowerShell window, pressing Ctrl+C, or shutting down the system.

## Requirements

The build must be performed on Windows with:

- Windows Assessment and Deployment Kit (ADK)
- Windows PE Add-on for the Windows ADK
- PowerShell
- Administrator privileges

The build currently targets AMD64 systems.

## Repository Structure

```text
winpe-mbr2gpt-iso/
├── .gitignore
├── Build-WinPE.ps1
├── README.md
└── payload/
    ├── convert.ps1
    └── startnet.cmd
```

### Build-WinPE.ps1

Creates the customized WinPE working image, adds the required WinPE optional components, installs the MBR2GPT payload, commits the image, and generates the final ISO.

### payload/startnet.cmd

Runs automatically when WinPE starts.

It initializes WinPE, launches the conversion script in a maximized PowerShell window, and shuts down WinPE when the script exits.

### payload/convert.ps1

Detects the Windows MBR disk, provides the safety countdown, validates the disk, runs MBR2GPT, and records MBR2GPT logs on the Windows volume.

## Building the ISO

Open an elevated PowerShell session and run:

```powershell
.\Build-WinPE.ps1
```

The build process:

```text
Windows ADK + WinPE Add-on
          |
          v
     copype amd64
          |
          v
      Mount boot.wim
          |
          +-- WinPE-WMI
          +-- WinPE-NetFX
          +-- WinPE-Scripting
          +-- WinPE-PowerShell
          +-- WinPE-StorageWMI
          |
          v
   Add WinPE payload
          |
          v
     Commit boot.wim
          |
          v
       oscdimg
          |
          v
 WinPE_MBR2GPT.iso
```

The generated ISO is written to:

```text
C:\WinPE_MBR2GPT.iso
```

## Boot Behavior

The ISO uses the Windows ADK `efisys_noprompt.bin` boot image so that UEFI systems can boot the ISO without displaying the normal:

```text
Press any key to boot from CD or DVD...
```

prompt.

Once WinPE starts, `startnet.cmd` runs:

```cmd
wpeinit
powershell -ExecutionPolicy Bypass -File X:\Windows\System32\convert.ps1 -WindowStyle Maximized
```

The conversion script then searches for an MBR disk containing:

```text
\Windows\System32\
```

If no matching disk is found, conversion is not attempted.

## Conversion

Before modifying the disk, the script runs:

```text
MBR2GPT.EXE /validate
```

Conversion proceeds only if validation succeeds.

The conversion itself uses:

```text
MBR2GPT.EXE /convert
```

After conversion completes, WinPE shuts the system down.

## Logs

MBR2GPT logs are written directly to:

```text
<Windows Drive>:\Windows\Temp\
```

This ensures the logs persist after the WinPE RAM disk is destroyed.

## Generated Files

Build artifacts and ISO files are intentionally excluded from source control.

The generated ISO can always be recreated from the source contained in this repository.
