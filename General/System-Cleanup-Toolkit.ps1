<# 
===========================================
System Cleanup Toolkit
===========================================
Name: System-Cleanup-Toolkit.ps1

Description:
This script performs a safe system cleanup that focuses on temp files, browser caches, Windows Update leftovers, and Windows Error Reporting dumps. It also includes an optional section to clear Windows log files which is useful when running labs, SOC investigations, or testing malware behavior in a controlled environment.

Main Features:
1. Clears user temp folder.
2. Clears Windows temp folder.
3. Empties Recycle Bin.
4. Cleans Windows Update cache.
5. Removes Windows Error Reporting (WER) crash dumps.
6. Cleans browser cache (Edge, Chrome, Brave, Firefox).
7. Runs DISM component cleanup.
8. Shows disk usage before and after cleanup.
9. Optional: Clears Windows event logs to start with a fresh system state for lab work.

Use Case:
Useful for cybersecurity labs, system maintenance, Windows testing, and scenarios where you want a clean baseline to observe suspicious activity or performance changes.
#>


# Log file
$LogFile = "$env:TEMP\CleanupLog.txt"
"Cleanup started: $(Get-Date)" | Out-File $LogFile -Force

Write-Output "Disk space before cleanup:" | Tee-Object -FilePath $LogFile -Append
Get-PSDrive C | Tee-Object -FilePath $LogFile -Append

# -------------------------------
# Clear user temp folder
# -------------------------------
Remove-Item "$env:TEMP\*" -Recurse -Force -ErrorAction SilentlyContinue
"Cleared user temp folder." | Out-File $LogFile -Append

# -------------------------------
# Clear Windows temp folder
# -------------------------------
Remove-Item "C:\Windows\Temp\*" -Recurse -Force -ErrorAction SilentlyContinue
"Cleared Windows temp folder." | Out-File $LogFile -Append

# -------------------------------
# Clear Recycle Bin
# -------------------------------
Clear-RecycleBin -Force -ErrorAction SilentlyContinue
"Cleared Recycle Bin." | Out-File $LogFile -Append

# -------------------------------
# Clean Windows Update cache
# -------------------------------
Stop-Service wuauserv -Force -ErrorAction SilentlyContinue
Remove-Item "C:\Windows\SoftwareDistribution\Download\*" -Recurse -Force -ErrorAction SilentlyContinue
Start-Service wuauserv
"Cleaned Windows Update cache directory." | Out-File $LogFile -Append

# -------------------------------
# Clean Windows Error Reporting (WER) Dumps
# -------------------------------
Remove-Item "C:\ProgramData\Microsoft\Windows\WER\*" -Recurse -Force -ErrorAction SilentlyContinue
"Cleaned Windows Error Reporting (WER) dumps." | Out-File $LogFile -Append

# -------------------------------
# Clear Legacy IE/Edge Cache
# -------------------------------
RunDll32.exe InetCpl.cpl,ClearMyTracksByProcess 255
"Cleared Legacy IE/Edge cache." | Out-File $LogFile -Append

# -------------------------------
# Browser Cache Cleanup
# -------------------------------

# Chromium browsers (Edge, Chrome, Brave)
$ChromiumPaths = @(
    "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache\*",
    "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache\*",
    "$env:LOCALAPPDATA\BraveSoftware\Brave-Browser\User Data\Default\Cache\*"
)

foreach ($Path in $ChromiumPaths) {
    Remove-Item $Path -Recurse -Force -ErrorAction SilentlyContinue
}

"Cleared Chromium-based browser caches." | Out-File $LogFile -Append

# Firefox cache
#$FirefoxProfiles = Get-ChildItem "$env:APPDATA\Mozilla\Firefox\Profiles" -Directory -ErrorAction SilentlyContinue

#foreach ($Profile in $FirefoxProfiles) {
#    Remove-Item "$($Profile.FullName)\cache2\*" -Recurse -Force -ErrorAction SilentlyContinue
#}

#"Cleared Firefox cache." | Out-File $LogFile -Append

# -------------------------------
# Windows Component Cleanup (DISM)
# -------------------------------
Dism.exe /online /Cleanup-Image /StartComponentCleanup /Quiet
"Ran DISM component cleanup." | Out-File $LogFile -Append

# -------------------------------
# Disk usage report after cleanup
# -------------------------------
Write-Output "Disk space after cleanup:" | Tee-Object -FilePath $LogFile -Append
Get-PSDrive C | Tee-Object -FilePath $LogFile -Append

"Cleanup completed: $(Get-Date)" | Out-File $LogFile -Append
