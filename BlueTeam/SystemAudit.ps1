#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Comprehensive system audit tool for hardware and OS details.

.DESCRIPTION
    Collects detailed system hardware information including RAM type,
    CPU, GPU, storage type (HDD / SATA SSD / NVMe), motherboard, BIOS,
    and OS specifications. Can export results to a readable text report.

.NOTES
    Author: Aariz (Homelab Project)
    Recommended: Run as Administrator for best accuracy
    Tested On: Windows 10 / 11
#>

# ===== Settings =====
$debugMode   = $false
$exportToTxt = $true
# $reportPath  = "$env:USERPROFILE\Desktop\SystemReport.txt"
$reportPath = Join-Path $env:USERPROFILE "Downloads\SystemReport_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"

Write-Host "`n===== System Audit Report =====" -ForegroundColor Cyan

# Helper: Append section to report
function Add-Section {
    param ($title, $data)
    if ($exportToTxt) {
        Add-Content $reportPath "`n--- $title ---`n"
        $data | Out-String | Add-Content $reportPath
    }
}

# ===== RAM Info =====
Write-Host "`n RAM Information " -ForegroundColor Cyan

$ramInfo = Get-CimInstance Win32_PhysicalMemory | ForEach-Object {
    $ddrTypes = @{
        20 = "DDR"
        21 = "DDR2"
        22 = "DDR2 FB-DIMM"
        24 = "DDR3"
        26 = "DDR4"
        27 = "DDR5"
    }

    $typeCode = [int]$_.SMBIOSMemoryType
    if ($debugMode) { Write-Host "Raw SMBIOSMemoryType: $typeCode" -ForegroundColor Yellow }

    [PSCustomObject]@{
        Manufacturer  = $_.Manufacturer
        CapacityGB    = [math]::Round($_.Capacity / 1GB)
        SpeedMHz      = $_.Speed
        DDR_Type      = $ddrTypes[$typeCode] ?? "Unknown"
        FormFactor    = switch ($_.FormFactor) {
            8  { "DIMM (Desktop)" }
            12 { "SODIMM (Laptop)" }
            default { "Other ($($_.FormFactor))" }
        }
        Slot          = $_.DeviceLocator
    }
}

$ramInfo | Format-Table -AutoSize
Add-Section "RAM" $ramInfo

# ===== Storage Info =====
Write-Host "`n Storage Information " -ForegroundColor Cyan

try {
    $storageInfo = Get-PhysicalDisk | ForEach-Object {
        $interface = switch ($_.BusType) {
            "NVMe" { "NVMe SSD" }
            "SATA" {
                if ($_.MediaType -eq "SSD") { "SATA SSD" } else { "SATA HDD" }
            }
            default { $_.MediaType }
        }

        [PSCustomObject]@{
            Name      = $_.FriendlyName
            Interface = $interface
            SizeGB    = [math]::Round($_.Size / 1GB, 2)
            Serial    = $_.SerialNumber
        }
    }
}
catch {
    # Compatibility mode for older Windows versions
    $storageInfo = Get-CimInstance Win32_DiskDrive | ForEach-Object {
        [PSCustomObject]@{
            Name      = $_.Model
            Interface = $_.InterfaceType
            SizeGB    = [math]::Round($_.Size / 1GB, 2)
            Serial    = $_.SerialNumber
        }
    }
}

$storageInfo | Format-Table -AutoSize
Add-Section "Storage" $storageInfo

# ===== GPU Info =====
Write-Host "`n Graphics Card Information " -ForegroundColor Cyan

$gpuInfo = Get-CimInstance Win32_VideoController | ForEach-Object {
    [PSCustomObject]@{
        Name          = $_.Name
        VRAM_GB       = [math]::Round($_.AdapterRAM / 1GB, 2)
        DriverVersion = $_.DriverVersion
        Processor     = $_.VideoProcessor
    }
}

$gpuInfo | Format-Table -AutoSize
Add-Section "GPU" $gpuInfo

# ===== CPU Info =====
Write-Host "`n Processor Information " -ForegroundColor Cyan

$cpuInfo = Get-CimInstance Win32_Processor | ForEach-Object {
    [PSCustomObject]@{
        Name            = $_.Name
        Cores           = $_.NumberOfCores
        Threads         = $_.NumberOfLogicalProcessors
        MaxClockMHz     = $_.MaxClockSpeed
        Manufacturer    = $_.Manufacturer
    }
}

$cpuInfo | Format-Table -AutoSize
Add-Section "CPU" $cpuInfo

# ===== BIOS & Motherboard Info =====
Write-Host "`n BIOS Information " -ForegroundColor Cyan
$biosInfo = Get-CimInstance Win32_BIOS | Select-Object Manufacturer, SMBIOSBIOSVersion, @{n="ReleaseDate";e={[datetime]::ParseExact($_.ReleaseDate.Substring(0,14),"yyyyMMddHHmmss",$null)}}
$biosInfo | Format-Table -AutoSize
Add-Section "BIOS" $biosInfo

Write-Host "`n Motherboard Information " -ForegroundColor Cyan
$boardInfo = Get-CimInstance Win32_BaseBoard | Select-Object Manufacturer, Product, SerialNumber
$boardInfo | Format-Table -AutoSize
Add-Section "Motherboard" $boardInfo

# ===== OS Info =====
Write-Host "`n OS Information " -ForegroundColor Cyan

$osInfo = Get-CimInstance Win32_OperatingSystem | Select-Object Caption, Version, OSArchitecture, BuildNumber, @{n="LastBoot";e={($_.LastBootUpTime) | Get-Date}}
$osInfo | Format-Table -AutoSize
Add-Section "Operating System" $osInfo

# ===== Export Notice =====
if ($exportToTxt) {
    Write-Host "`nSystem report saved to: $reportPath" -ForegroundColor Green
}
