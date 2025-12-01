# Run as Administrator

# List of common scheduled task keywords considered unnecessary for most users
$taskKeywords = @(
    "Xbl",                 # Xbox Live
    "Consolidator",        # Telemetry
    "Customer Experience", # CEIP
    "ProgramDataUpdater",  # Microsoft Compatibility
    "Microsoft Compatibility Appraiser",
    "OfficeTelemetryAgent",# Office telemetry
    "Feedback",            # Feedback triggers
    "Bing",                # Bing search
    "MapsUpdateTask",      # Maps updates
    "Proxy",               # Network proxy info
    "Diagnosis",           # Device diagnostics
    "Shell",               # Background Shell tasks
    "Autochk",             # Drive checker
    "EDP",                 # Enterprise Data Protection
    "LanguageComponents",  # Language features
    "OfficeClickToRun",    # Office update telemetry
    "UpdateModel",         # Update assistant
    "UPnP",                # UPnP cache refresh
    "WPD",                 # Windows Portable Devices
    "USB",                 # USB-related background tasks
    "BluetoothUninstall",  # Removes unused BT devices
    "ErrorDetailsUpdate",  # Error report updates
    "OfficeBackgroundTaskHandler"  # Office idle updater
)

Write-Host "`nScanning for potentially unnecessary scheduled tasks..." -ForegroundColor Green

foreach ($keyword in $taskKeywords) {
    $tasks = Get-ScheduledTask | Where-Object { $_.TaskName -like "*$keyword*" }

    foreach ($task in $tasks) {
        Write-Host "Found Task: [$($task.TaskPath)$($task.TaskName)]" -ForegroundColor Yellow
        Write-Host ('  To disable: Disable-ScheduledTask -TaskName "' + $task.TaskName + '" -TaskPath "' + $task.TaskPath + '"') -ForegroundColor Gray
    }
}

Write-Host "`nDone scanning." -ForegroundColor Green
