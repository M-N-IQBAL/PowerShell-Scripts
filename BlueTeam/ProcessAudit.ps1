# ===== Settings =====
$MinMB = 100           # Minimum Working Set MB to display
$IncludeUser = $true   # Change to $false if you don’t want user info
$IncludeCommandLine = $true  # Change to $false if you don’t want command line

# ===== Script =====
$procs = Get-CimInstance Win32_Process

$results = foreach ($p in $procs) {
    $wsMB  = [math]::Round(($p.WorkingSetSize/1MB), 1)
    $privMB = [math]::Round(($p.PrivatePageCount/1MB), 1)

    if ($wsMB -lt $MinMB) { continue }

    $user = $null
    if ($IncludeUser) {
        try {
            $own = Invoke-CimMethod -InputObject $p -MethodName GetOwner -ErrorAction Stop
            if ($own.ReturnValue -eq 0 -and $own.User) { 
                $user = "$($own.Domain)\$($own.User)" 
            }
        } catch { 
            $user = $null 
        }
    }

    [pscustomobject]@{
        Name           = $p.Name
        PID            = $p.ProcessId
        WorkingSetMB   = $wsMB
        PrivateBytesMB = $privMB
        CPUTimeSec     = [math]::Round(($p.KernelModeTime + $p.UserModeTime)/10000000,1)
        Handles        = $p.HandleCount
        StartTime      = $(
                            try { 
                                [Management.ManagementDateTimeConverter]::ToDateTime($p.CreationDate) 
                            } catch { 
                                $null 
                            }
                         )
        User           = $user
        CommandLine    = $(if ($IncludeCommandLine) { $p.CommandLine } else { $null })
    }
}

$results | Sort-Object WorkingSetMB -Descending | Format-Table -AutoSize
