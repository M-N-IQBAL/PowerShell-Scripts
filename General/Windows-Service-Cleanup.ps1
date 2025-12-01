<#
===========================================
Windows Service Cleanup Script
===========================================

Author: Aariz

Description:
This script helps you identify and optionally disable or stop unnecessary Windows services 
to optimize system performance or prepare a lab/VM environment. 

Features:
1. Lists all disabled services.
2. Lists specified system services targeted for cleanup.
3. Offers the option to stop and disable these services safely.

Requirements:
- Must be run as Administrator.
- Tested on Windows 10 and Windows 11.

Caution:
Disabling some services may affect Windows functionality (like printing, remote access, etc.).
Check each service before disabling in production environments.
#>

# -------------------------------
# Check for Admin Privileges
# -------------------------------
function Test-Admin {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Write-Host "ERROR: This script must be run as Administrator!" -ForegroundColor Red
        Write-Host "Right-click PowerShell and select 'Run as Administrator'." -ForegroundColor Yellow
        exit
    }
}

# Run admin check
Test-Admin

# -------------------------------
# List all currently disabled services
# -------------------------------
Write-Host "Listing all currently disabled services..." -ForegroundColor Cyan
Get-Service | Where-Object {$_.StartType -eq 'Disabled'} | 
    Select-Object Name, DisplayName, Status, StartType | Format-Table -AutoSize

# -------------------------------
# Services to target for cleanup/disable
# -------------------------------
$servicesToDisable = @(
    "AppVClient","brlapi","CDPSvc","DiagTrack","DialogBlockingService","Fax",
    "FDResPub","HfcDisableService","LibreOfficeMaintenance","MapsBroker","McpManagementService",
    "MsKeyboardFilter","NetTcpPortSharing","ovpnhelper_service","PhoneSvc","PrintNotify",
    "RemoteAccess","RemoteRegistry","seclogon","Sense","shpamsvc","Spooler","ssh-agent",
    "SysMain","TabletInputService","TermService","TrkWks","tzautoupdate","UevAgentService",
    "uhssvc","ushupgradesvc","WbioSrvc","WerSvc","wisvc","WMPNetworkSvc","WpcMonSvc",
    "WSearch","XblAuthManager","XblGameSave","XboxGipSvc","XboxNetApiSvc"
)

Write-Host "`nThe following services will be stopped and disabled:" -ForegroundColor Yellow
$servicesToDisable | ForEach-Object { Write-Host $_ }

$confirm = Read-Host "`nDo you want to proceed with stopping and disabling these services? (Y/N)"
if ($confirm -match '^[Yy]$') {

    foreach ($svc in $servicesToDisable) {
        try {
            $service = Get-Service -Name $svc -ErrorAction Stop
            if ($service.Status -ne 'Stopped') {
                Stop-Service -Name $svc -Force
                Write-Host "Stopped: $svc" -ForegroundColor Green
            }
            Set-Service -Name $svc -StartupType Disabled
            Write-Host "Disabled: $svc" -ForegroundColor Green
        } catch {
            Write-Host "Could not modify: $svc (may not exist or requires admin)" -ForegroundColor Red
        }
    }

    Write-Host "`nAll done. Review services before restarting your PC." -ForegroundColor Cyan
} else {
    Write-Host "`nNo changes were made." -ForegroundColor Cyan
}
