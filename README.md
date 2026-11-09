\# WinPE MBR2GPT ISO



Builds a bootable Windows PE ISO for automated offline MBR-to-GPT conversion using Microsoft's MBR2GPT utility.



\## Overview



MBR2GPT can convert a Windows system disk from the legacy Master Boot Record (MBR) partition style to GUID Partition Table (GPT) without reinstalling Windows.



Although MBR2GPT can run from the full Windows operating system, some conversions are better performed offline.



This project builds a customized Windows PE environment that automatically:



1\. Boots into Windows PE.

2\. Initializes WinPE.

3\. Launches PowerShell.

4\. Identifies an MBR disk containing a Windows installation.

5\. Displays a five-minute safety countdown.

6\. Validates the disk using MBR2GPT.

7\. Converts the disk from MBR to GPT if validation succeeds.

8\. Writes MBR2GPT logs to the Windows volume.

9\. Shuts the system down when processing completes.



\## Warning



This project modifies disk partitioning.



The generated ISO is designed for automated conversion. After booting, it automatically identifies an MBR disk containing a Windows installation and proceeds with MBR2GPT after a five-minute countdown.



Test the workflow thoroughly before using it against production systems.



\## Safety Controls



The conversion process includes several safeguards:



\- Only disks using the MBR partition style are considered.

\- A Windows installation must be detected on the disk.

\- A five-minute countdown occurs before conversion.

\- Pressing Enter twice deliberately bypasses the countdown.

\- `MBR2GPT /validate` must succeed before conversion is attempted.

\- Conversion is aborted if validation fails.



During the countdown, the WinPE session can also be stopped by pressing Ctrl+C, closing the PowerShell window, or shutting down the system.



\## Requirements



The ISO must be built on Windows with:



\- Windows Assessment and Deployment Kit (ADK)

\- Windows PE Add-on for the Windows ADK

\- PowerShell

\- Administrator privileges



The build currently targets AMD64 systems.



\## Repository Structure



```text

winpe-mbr2gpt-iso/

├── .gitignore

├── Build-WinPE.ps1

├── README.md

└── payload/

&#x20;   ├── convert.ps1

&#x20;   └── startnet.cmd

```



\### Build-WinPE.ps1



Creates the WinPE working image, adds the required WinPE optional components, installs the MBR2GPT payload, commits the image, and generates the final ISO.



\### payload/startnet.cmd



Runs automatically when WinPE starts.



It initializes WinPE, launches the conversion script in a maximized PowerShell window, and shuts down WinPE when the script exits.



\### payload/convert.ps1



Identifies the Windows MBR disk, displays the safety countdown, validates the disk, runs MBR2GPT, and records the MBR2GPT logs on the Windows volume.



\## Building



Open an elevated PowerShell session:



```powershell

.\\Build-WinPE.ps1

```



The build process is:



```text

Windows ADK + WinPE Add-on

&#x20;         |

&#x20;         v

&#x20;    copype amd64

&#x20;         |

&#x20;         v

&#x20;     Mount boot.wim

&#x20;         |

&#x20;         +-- WinPE-WMI

&#x20;         +-- WinPE-NetFX

&#x20;         +-- WinPE-Scripting

&#x20;         +-- WinPE-PowerShell

&#x20;         +-- WinPE-StorageWMI

&#x20;         |

&#x20;         v

&#x20;  Add MBR2GPT payload

&#x20;         |

&#x20;         v

&#x20;    Commit boot.wim

&#x20;         |

&#x20;         v

&#x20;      oscdimg

&#x20;         |

&#x20;         v

&#x20;WinPE\_MBR2GPT.iso

```



The generated ISO is written to:



```text

C:\\WinPE\_MBR2GPT.iso

```



\## Boot Behavior



The ISO uses the Windows ADK `efisys\_noprompt.bin` boot image so UEFI systems can boot the ISO without displaying the normal:



```text

Press any key to boot from CD or DVD...

```



prompt.



Once WinPE starts, `startnet.cmd` runs:



```cmd

wpeinit

powershell -ExecutionPolicy Bypass -File X:\\Windows\\System32\\convert.ps1 -WindowStyle Maximized

```



\## Disk Detection



The conversion script considers disks using the MBR partition style and searches their partitions for:



```text

\\Windows\\System32\\

```



The first matching disk is selected for validation.



If no matching MBR disk is found, the script exits without attempting a conversion.



\## Safety Countdown



Before validation and conversion, a five-minute countdown displays the disk that will be converted.



The conversion can be started immediately by pressing Enter twice.



Otherwise the operator can cancel the operation before the countdown expires.



\## Conversion



Before modifying the disk, the script executes:



```text

MBR2GPT.EXE /validate

```



Conversion proceeds only when validation succeeds.



The conversion is then performed with:



```text

MBR2GPT.EXE /convert

```



After processing completes, the WinPE environment shuts the system down.



\## Logs



MBR2GPT logs are written directly to:



```text

<Windows Drive>:\\Windows\\Temp\\

```



Writing the logs to the Windows volume allows them to persist after the WinPE RAM disk is destroyed.



\## Generated Files



Generated ISO files and WinPE working directories are excluded from source control.



The ISO can be recreated from the source contained in this repository.

