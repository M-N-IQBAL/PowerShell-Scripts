<#
-------------------------------
 OpenSSH Capability Checker (Admin Check Built-in)
-------------------------------

What This Script Does:

Test-Admin function checks if the script is running as administrator.

If not, it re-launches the script elevated using Start-Process -Verb RunAs.

1. Checks if OpenSSH Client & Server are installed.

2. Gives the user the option to install them if missing.

3. Starts sshd service and ensures it auto-starts if the server is installed.

4. Provides color-coded informational messages for clarity.
#>


# Function to check if running as admin
function Test-Admin {
    $currentUser = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $currentUser.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Restart script as admin if not running elevated
if (-not (Test-Admin)) {
    Write-Warning "[WARN] This script requires Administrator privileges!"
    $args = "-File `"$PSCommandPath`""
    Start-Process powershell -Verb RunAs -ArgumentList $args
    exit
}

# --- Check OpenSSH Capabilities ---
$client = Get-WindowsCapability -Online | Where-Object Name -like 'OpenSSH.Client*'
$server = Get-WindowsCapability -Online | Where-Object Name -like 'OpenSSH.Server*'

# Function to install capability
function Install-Capability($capabilityName) {
    Write-Host "[INFO] Installing $capabilityName..." -ForegroundColor Cyan
    Add-WindowsCapability -Online -Name $capabilityName
}

# Function to start OpenSSH Server service
function Start-OpenSSHServer {
    Write-Host "[INFO] Starting sshd (OpenSSH Server) service..." -ForegroundColor Cyan
    Start-Service sshd
    Set-Service -Name sshd -StartupType Automatic
    Write-Host "[OK] Service 'sshd' is now running and set to auto-start." -ForegroundColor Green
}

# --- Display current status ---
Write-Host "[INFO] OpenSSH Client Status: $($client.State)" -ForegroundColor Yellow
Write-Host "[INFO] OpenSSH Server Status: $($server.State)" -ForegroundColor Yellow

# --- Ask to install Client if not present ---
if ($client.State -ne 'Installed') {
    $installClient = Read-Host "`nOpenSSH Client is not installed. Install now? (Y/N)"
    if ($installClient -match '^[Yy]$') {
        Install-Capability -capabilityName $client.Name
    }
}

# --- Ask to install Server if not present ---
if ($server.State -ne 'Installed') {
    $installServer = Read-Host "`nOpenSSH Server is not installed. Install now? (Y/N)"
    if ($installServer -match '^[Yy]$') {
        Install-Capability -capabilityName $server.Name
    }
}

# --- Start sshd service if server is now installed ---
$server = Get-WindowsCapability -Online | Where-Object Name -like 'OpenSSH.Server*'
if ($server.State -eq 'Installed') {
    $sshdStatus = Get-Service sshd -ErrorAction SilentlyContinue
    if ($sshdStatus -and $sshdStatus.Status -ne 'Running') {
        $startNow = Read-Host "`nStart the OpenSSH Server (sshd) service now? (Y/N)"
        if ($startNow -match '^[Yy]$') {
            Start-OpenSSHServer
        }
    } elseif ($sshdStatus.Status -eq 'Running') {
        Write-Host "[OK] OpenSSH Server (sshd) is already running." -ForegroundColor Green
    }
}

Write-Host "[DONE] Good Bye." -ForegroundColor Green
