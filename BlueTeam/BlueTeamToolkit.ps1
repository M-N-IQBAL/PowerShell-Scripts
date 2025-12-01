<#
.SYNOPSIS
    Aariz's Blue Team PowerShell Super Script
.DESCRIPTION
    Combines host/network inspection and threat-hunting capabilities in a menu-driven toolkit.
#>

# ----- Menu -----
function Show-Menu {
    Clear-Host
    Write-Host "`n===============================" -ForegroundColor Cyan
    Write-Host "       Blue Team Toolkit"
    Write-Host "===============================" -ForegroundColor Cyan
    Write-Host "1. View Active TCP Connections"
    Write-Host "2. View ARP Table"
    Write-Host "3. View Active Network Interfaces"
    Write-Host "4. View USB Device History"
    Write-Host "5. Trigger Windows Defender Quick Scan"
    Write-Host "6. Find Suspicious Processes"
    Write-Host "7. Scan: Suspicious Network Connections"
    Write-Host "8. Scan: Recently Created EXE Files"
    Write-Host "9. Scan: Suspicious Script Files in User Folders"
    Write-Host "10. Scan: DLLs Loaded by Running Processes"
    Write-Host "11. Run All Checks"
    Write-Host "12. View Windows Defender Exclusions"
    Write-Host "0. Exit"
}

# ----- Functions -----
function Get-SuspiciousConnections {
    Clear-Host
    Write-Host "`nActive TCP Connections (External):" -ForegroundColor Cyan
    Get-NetTCPConnection -State Established |
        Where-Object { $_.RemoteAddress -notlike "127.*" -and $_.RemoteAddress -notlike "192.168.*" } |
        Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort, State |
        Format-Table -AutoSize
    Pause
}

function Get-ARPTable {
    Clear-Host
    Write-Host "`nARP Table:" -ForegroundColor Cyan
    arp -a
    Pause
}

function Get-ActiveAdapters {
    Clear-Host
    Write-Host "`nActive Network Interfaces:" -ForegroundColor Cyan
    Get-NetAdapter | Where-Object {$_.Status -eq "Up"} |
        Format-Table Name, MacAddress, LinkSpeed
    Pause
}

function Get-USBHistory {
    Clear-Host
    Write-Host "`nRecently Connected USB Devices:" -ForegroundColor Cyan
    $usbEvents = Get-WinEvent -LogName Microsoft-Windows-DriverFrameworks-UserMode/Operational -ErrorAction SilentlyContinue |
                 Where-Object { $_.Id -eq 2003 } |
                 Select-Object TimeCreated, Message -First 10
    if ($usbEvents) {
        $usbEvents | Format-Table -AutoSize
    } else {
        Write-Host "No recent USB connection events found." -ForegroundColor Yellow
    }
    Pause
}

function Start-DefenderQuickScan {
    Clear-Host
    Write-Host "`nStarting Windows Defender Quick Scan..." -ForegroundColor Cyan
    Start-MpScan -ScanType QuickScan
    Write-Host "Scan initiated. Check Windows Defender for progress." -ForegroundColor Green
    Pause
}

function Get-SuspiciousProcesses {
    Clear-Host
    Write-Host "`nSuspicious Non-Microsoft Processes with Network Access:" -ForegroundColor Yellow
    $suspicious = @()
    $conns = Get-NetTCPConnection -State Established
    foreach ($conn in $conns) {
        try {
            $proc = Get-Process -Id $conn.OwningProcess -ErrorAction Stop
            if ($proc.Path -and $proc.Path -notlike "*Microsoft*") {
                $suspicious += [PSCustomObject]@{
                    Process = $proc.ProcessName
                    PID     = $proc.Id
                    Path    = $proc.Path
                }
            }
        } catch {}
    }
    if ($suspicious.Count -gt 0) {
        $suspicious | Format-Table -AutoSize
    } else {
        Write-Host "No suspicious processes found." -ForegroundColor Green
    }
    Pause
}

function Scan-NetworkConnections {
    Clear-Host
    $privateRanges = @("^10\\.", "^172\\.(1[6-9]|2[0-9]|3[0-1])\\.", "^192\\.168\\.")
    $whitelist = @("8.8.8.8", "1.1.1.1")
    function Is-PrivateIP($ip) {
        foreach ($range in $privateRanges) {
            if ($ip -match $range) { return $true }
        }
        return $false
    }
    Write-Host "`n[+] Scanning for public connections..." -ForegroundColor Cyan
    $conns = Get-NetTCPConnection -State Established | Where-Object {
        $_.RemoteAddress -ne '::' -and $_.RemoteAddress -ne '0.0.0.0'
    }
    $result = foreach ($conn in $conns) {
        $ip = $conn.RemoteAddress
        if (-not (Is-PrivateIP $ip) -and $ip -notin $whitelist) {
            $proc = Get-Process -Id $conn.OwningProcess -ErrorAction SilentlyContinue
            [PSCustomObject]@{
                RemoteAddress = $ip
                RemotePort    = $conn.RemotePort
                Process       = $proc.ProcessName
                PID           = $conn.OwningProcess
            }
        }
    }
    if ($result) {
        $result | Format-Table -AutoSize
    } else {
        Write-Host "No suspicious network connections found." -ForegroundColor Green
    }
    Pause
}

function Scan-NewExeFiles {
    Clear-Host
    Write-Host "`n[+] Choose EXE scan range:" -ForegroundColor Cyan
    Write-Host "1. Last 5 hours"
    Write-Host "2. Last 24 hours"
    Write-Host "3. Last 7 days"
    $rangeChoice = Read-Host "Select an option (1-3)"
    switch ($rangeChoice) {
        '1' { $timeLimit = (Get-Date).AddHours(-5) }
        '2' { $timeLimit = (Get-Date).AddDays(-1) }
        '3' { $timeLimit = (Get-Date).AddDays(-7) }
        default { Write-Host "Invalid choice, defaulting to last 24 hours"; $timeLimit = (Get-Date).AddDays(-1) }
    }
    $searchPaths = @("C:\Users", "C:\ProgramData", "C:\Windows\Temp")
    Write-Host "`n[+] Searching for EXE files created since $timeLimit..." -ForegroundColor Cyan
    $result = foreach ($path in $searchPaths) {
        Get-ChildItem -Path $path -Recurse -Include *.exe -ErrorAction SilentlyContinue |
            Where-Object { $_.CreationTime -gt $timeLimit } |
            Select-Object FullName, CreationTime
    }
    if ($result) {
        $result | Format-Table -AutoSize
    } else {
        Write-Host "No new EXE files found in the selected range." -ForegroundColor Green
    }
    Pause
}

function Scan-SuspiciousFiles {
    Clear-Host
    $exts = @("*.ps1", "*.vbs", "*.bat", "*.js")
    $dirs = @("$env:USERPROFILE\Downloads", "$env:USERPROFILE\Desktop")
    Write-Host "`n[+] Checking for suspicious scripts in user folders..." -ForegroundColor Cyan
    $result = foreach ($dir in $dirs) {
        foreach ($ext in $exts) {
            Get-ChildItem -Path $dir -Recurse -Include $ext -ErrorAction SilentlyContinue |
                Select-Object FullName, LastWriteTime
        }
    }
    if ($result) {
        $result | Format-Table -AutoSize
    } else {
        Write-Host "No suspicious script files found in user folders." -ForegroundColor Green
    }
    Pause
}

function Scan-LoadedDLLs {
    Clear-Host
    Write-Host "`n[+] Dumping DLLs loaded by processes..." -ForegroundColor Cyan
    $result = foreach ($proc in Get-Process) {
        try {
            foreach ($mod in $proc.Modules) {
                if ($mod.ModuleName -like "*.dll") {
                    [PSCustomObject]@{
                        ProcessName = $proc.ProcessName
                        PID         = $proc.Id
                        DLL         = $mod.ModuleName
                        Path        = $mod.FileName
                    }
                }
            }
        } catch {}
    }
    if ($result) {
        $result | Format-Table -AutoSize
    } else {
        Write-Host "No DLLs found loaded by processes." -ForegroundColor Green
    }
    Pause
}

function Show-DefenderExclusions {
    Clear-Host
    Write-Host "`n[+] Current Windows Defender Exclusions:" -ForegroundColor Cyan
    $exclusions = Get-MpPreference | Select-Object -ExpandProperty ExclusionPath
    if ($exclusions) {
        $exclusions | ForEach-Object { Write-Host $_ -ForegroundColor Yellow }
    } else {
        Write-Host "No exclusions found." -ForegroundColor Green
    }
    Pause
}

# ----- Main Menu Loop -----
do {
    Show-Menu
    $choice = Read-Host "`nSelect an option (0-12)"
    switch ($choice) {
        '1'  { Get-SuspiciousConnections }
        '2'  { Get-ARPTable }
        '3'  { Get-ActiveAdapters }
        '4'  { Get-USBHistory }
        '5'  { Start-DefenderQuickScan }
        '6'  { Get-SuspiciousProcesses }
        '7'  { Scan-NetworkConnections }
        '8'  { Scan-NewExeFiles }
        '9'  { Scan-SuspiciousFiles }
        '10' { Scan-LoadedDLLs }
        '11' {
            Get-SuspiciousConnections
            Get-ARPTable
            Get-ActiveAdapters
            Get-USBHistory
            Start-DefenderQuickScan
            Get-SuspiciousProcesses
            Scan-NetworkConnections
            Scan-NewExeFiles
            Scan-SuspiciousFiles
            Scan-LoadedDLLs
        }
        '12' { Show-DefenderExclusions }
        '0'  { Write-Host "`nGoodbye, Aariz! Stay secure." -ForegroundColor Green }
        default { Write-Host "Invalid choice. Try again." -ForegroundColor Red; Pause }
    }
} while ($choice -ne '0')
