#Requires -RunAsAdministrator
<#
.SYNOPSIS
    SSH Environment Readiness & Configuration Checker

.DESCRIPTION
    This script checks whether Windows is properly configured for OpenSSH.
    It validates:
        - SSH Client installation
        - SSH Server installation
        - SSHD service state and startup type
        - Port 22 listening status
        - Firewall inbound rules for SSH
    If something is missing or misconfigured, the script can fix it based on user confirmation.

.NOTES
    Author: Aariz
    Requires: Windows 10/11 or Server with OpenSSH optional features
#>

function Prompt-Fix($message, [ScriptBlock]$action) {
    $choice = Read-Host "$message (y/n)"
    if ($choice -eq 'y') {
        & $action
        return $true
    } else {
        Write-Host "[>] Skipped." -ForegroundColor Yellow
        return $false
    }
}

# Detect PowerShell version
$psMajor = $PSVersionTable.PSVersion.Major
if ($psMajor -ge 7) {
    Import-Module NetSecurity -ErrorAction SilentlyContinue
}

Write-Host "`n[CHECK] SSH Client installation..."

# Client detect
if ($psMajor -lt 7) {
    $clientInstalled = Get-WindowsCapability -Online | Where-Object Name -like 'OpenSSH.Client*'
} else {
    $clientInstalled = Get-WindowsOptionalFeature -Online -FeatureName OpenSSH.Client
}

if ($clientInstalled.State -in @('Installed','Enabled')) {
    Write-Host "[OK] SSH Client is installed." -ForegroundColor Green
} else {
    Write-Host "[X] SSH Client is not installed." -ForegroundColor Red
    $installed = Prompt-Fix "[>] Install SSH Client?" {
        Add-WindowsCapability -Online -Name OpenSSH.Client~~~~0.0.1.0
    }
    if (-not $installed) {
        Write-Host "[!] Skipping all SSH Client checks." -ForegroundColor Yellow
    }
}

# -------------------------------
# SSH SERVER
# -------------------------------
Write-Host "`n[CHECK] SSH Server installation..."

if ($psMajor -lt 7) {
    $serverInstalled = Get-WindowsCapability -Online | Where-Object Name -like 'OpenSSH.Server*'
} else {
    $serverInstalled = Get-WindowsOptionalFeature -Online -FeatureName OpenSSH.Server
}

if ($serverInstalled.State -in @('Installed','Enabled')) {
    Write-Host "[OK] SSH Server is installed." -ForegroundColor Green
} else {
    Write-Host "[X] SSH Server is not installed." -ForegroundColor Red
    $installed = Prompt-Fix "[>] Install SSH Server?" {
        Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
    }
    if (-not $installed) {
        Write-Host "[!] SSH Server not installed, cannot continue with service/port/firewall checks." -ForegroundColor Yellow
        return
    }
}

# -------------------------------
# SSHD SERVICE CHECK
# -------------------------------
Write-Host "`n[CHECK] SSH Server service status..."

$sshService = Get-Service -Name 'sshd' -ErrorAction SilentlyContinue

if (-not $sshService) {
    Write-Host "[X] SSHD service not found." -ForegroundColor Red
    return
}

Write-Host "[OK] SSHD service found." -ForegroundColor Green
Write-Host "     Status: $($sshService.Status)"
Write-Host "     StartType: $($sshService.StartType)"

if ($sshService.Status -ne 'Running') {
    $started = Prompt-Fix "[>] Start SSHD service?" {
        Start-Service sshd
    }
    if (-not $started) {
        Write-Host "[!] Skipping SSHD start check." -ForegroundColor Yellow
    }
}

if ($sshService.StartType -ne 'Automatic') {
    Prompt-Fix "[>] Set SSHD to Automatic startup?" {
        Set-Service -Name sshd -StartupType Automatic
    } | Out-Null
}

# -------------------------------
# PORT 22 CHECK
# -------------------------------
Write-Host "`n[CHECK] Port 22 status..."

$portListening = netstat -an | Select-String "0.0.0.0:22|:22\s+LISTENING"

if ($portListening) {
    Write-Host "[OK] Port 22 is open and listening." -ForegroundColor Green
} else {
    Write-Host "[X] Port 22 is not listening." -ForegroundColor Red
}

# -------------------------------
# FIREWALL CHECK
# -------------------------------
Write-Host "`n[CHECK] Firewall rules for SSH..."

$firewallRule = Get-NetFirewallRule -DisplayName "*ssh*" -ErrorAction SilentlyContinue |
                Where-Object { $_.Enabled -eq 'True' -and $_.Direction -eq 'Inbound' }

if ($firewallRule) {
    Write-Host "[OK] Firewall rule exists for SSH." -ForegroundColor Green
} else {
    Write-Host "[X] No active inbound firewall rule for SSH." -ForegroundColor Red
    Prompt-Fix "[>] Create inbound firewall rule for port 22?" {
        New-NetFirewallRule -Name "OpenSSH-Inbound" -DisplayName "OpenSSH Inbound" `
            -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22
    } | Out-Null
}

Write-Host "`n[SUMMARY] SSH readiness & configuration check complete." -ForegroundColor Cyan
