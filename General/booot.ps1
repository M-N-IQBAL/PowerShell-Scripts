<#
This script:

- Checks when Windows last booted.
- Looks through C:\Windows\System32 for all files.
- Finds files that were created or modified since the last boot.
- Lists their full path, creation time, and last modification time.
- Sorts them so the most recently changed files appear at the top.

Use case:

- Useful for post-boot monitoring, like checking if malware or suspicious scripts created/modified system files during startup.
- Can also help troubleshoot services or drivers that modify files during boot.
#>

# Get last boot time
$bootTime = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime

# Get all files in System32 and filter for files created or modified since last boot
Get-ChildItem -Path $env:windir\System32 -Recurse -ErrorAction SilentlyContinue |
  Where-Object { $_.CreationTime -gt $bootTime -or $_.LastWriteTime -gt $bootTime } |
  Select-Object FullName, CreationTime, LastWriteTime |
  Sort-Object LastWriteTime -Descending
