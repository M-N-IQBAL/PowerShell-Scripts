<#
.SYNOPSIS
    System Audit Monitor - Windows Services & Recent File Auditor

.DESCRIPTION
    This script performs a comprehensive system audit by:
    1. Enumerating all Windows services, including executable paths, state, and start mode.
    2. Listing the 30 most recently created or modified files in critical system folders:
       System32, System32\drivers, and ProgramFiles.
    Useful for security auditing, detecting suspicious services, and monitoring system changes.

.NOTES
    Author: Aariz
    Requires: PowerShell 5.1 or higher
#>

# -----------------------------
# PARAMETERS
# -----------------------------
param(
    [switch]$ShowAllServices,      # Show all services, including those without executable path
    [int]$RecentFilesCount = 30    # Number of recent files to display per folder
)

# -----------------------------
# SERVICES AUDIT FUNCTION
# -----------------------------
function Get-ServicesAudit {
    param([switch]$ShowAll)

    Write-Host "`n===== Windows Services Audit =====`n" -ForegroundColor Cyan

    $services = Get-CimInstance Win32_Service | Select-Object Name, DisplayName, StartMode, State, PathName

    if (-not $ShowAll) {
        $services = $services | Where-Object { $_.PathName -and (Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Services\$($_.Name)" -ErrorAction SilentlyContinue).ImagePath }
    }

    $services | Format-Table -AutoSize
}

# -----------------------------
# RECENT FILES AUDIT FUNCTION
# -----------------------------
function Get-RecentFilesAudit {
    param(
        [int]$TopN = 30
    )

    Write-Host "`n===== Recent Files Audit =====`n" -ForegroundColor Cyan

    $targets = @("$env:windir\System32", "$env:windir\System32\drivers", "$env:ProgramFiles\*")

    foreach ($t in $targets) {
        Write-Host "`n-- Scanning folder: $t --`n" -ForegroundColor Yellow

        $recentFiles = Get-ChildItem -Path $t -Recurse -File -ErrorAction SilentlyContinue |
            Select-Object FullName, Length, CreationTime, LastWriteTime |
            Sort-Object CreationTime -Descending |
            Select-Object -First $TopN

        if ($recentFiles.Count -eq 0) {
            Write-Host "No files found in $t" -ForegroundColor Gray
        } else {
            $recentFiles | Format-Table -AutoSize
        }
    }
}

# -----------------------------
# MAIN EXECUTION
# -----------------------------
try {
    Write-Host "`n===== System Audit Monitor =====`n" -ForegroundColor Green

    # Services audit
    Get-ServicesAudit -ShowAll:$ShowAllServices

    # Recent files audit
    Get-RecentFilesAudit -TopN $RecentFilesCount

    Write-Host "`nSystem audit completed successfully.`n" -ForegroundColor Green

} catch {
    Write-Error "Script execution failed: $($_.Exception.Message)"
    exit 1
}
