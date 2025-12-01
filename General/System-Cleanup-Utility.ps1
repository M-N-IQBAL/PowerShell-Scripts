<#
  Windows Debloat and Privacy Script
  Author: Aariz

  Description:
  This script removes common Windows bloatware applications, disables privacy-invasive
  telemetry settings, and turns off optional legacy Windows features. It gives the user
  three choices: remove apps only, apply system privacy tweaks only, or run both actions.
  
  What this script does:
  - Removes Xbox, 3D, Social, Kids, Bing, Office Hub, and other built-in apps
  - Removes apps like Spotify, Facebook, Disney Plus, Minecraft, Solitaire, Tips, and more
  - Disables Cortana, Bing web search integration, and feedback/telemetry features
  - Disables optional Windows features such as Internet Explorer and XPS services
  - Provides a menu so the user can choose which operations to run

  Requirements:
  - Must be run as Administrator
  - Works on Windows 10 and Windows 11
#>

Write-Host "======================" -ForegroundColor Cyan
Write-Host " Windows Debloat Tool" -ForegroundColor Green
Write-Host "======================" -ForegroundColor Cyan
Write-Host ""
Write-Host "This script will perform the following actions:" -ForegroundColor Yellow
Write-Host "1. Remove Xbox, 3D, Office Hub, Social, Kids, and Bing apps"
Write-Host "2. Remove Spotify, Facebook, Disney+, Minecraft, and more"
Write-Host "3. Disable Cortana and web search integration"
Write-Host "4. Disable telemetry and feedback prompts"
Write-Host "5. Disable Internet Explorer and XPS features"
Write-Host ""
Write-Host "What do you want to do?" -ForegroundColor Cyan
Write-Host "1. Run ALL (Debloat + Privacy + Optional Features)"
Write-Host "2. Only Remove Apps"
Write-Host "3. Only System Tweaks (Privacy + Feature Removal)"
Write-Host ""

$choice = Read-Host "Enter your choice (1/2/3)"

function Remove-BloatApps {
    Write-Host "`n Removing bloatware apps..." -ForegroundColor Magenta

    # Xbox and Gaming
    Get-AppxPackage *Xbox* | Remove-AppxPackage
    Get-AppxPackage *GamingApp* | Remove-AppxPackage
    Get-AppxPackage *XboxGamingOverlay* | Remove-AppxPackage
    Get-AppxPackage *Microsoft.MinecraftUWP* | Remove-AppxPackage
    Get-AppxPackage *CandyCrush* | Remove-AppxPackage

    # 3D and Creative
    Get-AppxPackage *3DBuilder* | Remove-AppxPackage
    Get-AppxPackage *Microsoft3DViewer* | Remove-AppxPackage
    Get-AppxPackage *Paint3D* | Remove-AppxPackage

    # Communication
    Get-AppxPackage *YourPhone* | Remove-AppxPackage
    Get-AppxPackage *OneConnect* | Remove-AppxPackage
    Get-AppxPackage *Messaging* | Remove-AppxPackage
    Get-AppxPackage *SkypeApp* | Remove-AppxPackage
    Get-AppxPackage *People* | Remove-AppxPackage

    # Office-related
    Get-AppxPackage *OneNote* | Remove-AppxPackage
    Get-AppxPackage *OfficeHub* | Remove-AppxPackage

    # Entertainment and Social
    Get-AppxPackage *ZuneMusic* | Remove-AppxPackage
    Get-AppxPackage *ZuneVideo* | Remove-AppxPackage
    Get-AppxPackage *SolitaireCollection* | Remove-AppxPackage
    Get-AppxPackage *Spotify* | Remove-AppxPackage
    Get-AppxPackage *Facebook* | Remove-AppxPackage
    Get-AppxPackage *Disney* | Remove-AppxPackage

    # Education and Kids
    Get-AppxPackage *Microsoft.EDU* | Remove-AppxPackage
    Get-AppxPackage *Microsoft.KidsMode* | Remove-AppxPackage

    # Business/Productivity
    Get-AppxPackage *Microsoft.Whiteboard* | Remove-AppxPackage
    Get-AppxPackage *Microsoft.PowerAutomateDesktop* | Remove-AppxPackage

    # Bing Web Apps
    Get-AppxPackage *Microsoft.BingNews* | Remove-AppxPackage
    Get-AppxPackage *Microsoft.BingFinance* | Remove-AppxPackage
    Get-AppxPackage *Microsoft.BingSports* | Remove-AppxPackage
    Get-AppxPackage *Microsoft.BingFoodAndDrink* | Remove-AppxPackage
    Get-AppxPackage *Microsoft.BingTravel* | Remove-AppxPackage

    # Miscellaneous
    Get-AppxPackage *BingWeather* | Remove-AppxPackage
    Get-AppxPackage *WindowsMaps* | Remove-AppxPackage
    Get-AppxPackage *FeedbackHub* | Remove-AppxPackage
    Get-AppxPackage *Microsoft.Todos* | Remove-AppxPackage
    Get-AppxPackage *Tips* | Remove-AppxPackage
    Get-AppxPackage *GetHelp* | Remove-AppxPackage
    Get-AppxPackage *MixedReality* | Remove-AppxPackage
    Get-AppxPackage *Microsoft.Advertising.Xaml* | Remove-AppxPackage
    Get-AppxPackage *StorePurchaseApp* | Remove-AppxPackage

    Write-Host "`nApp removal complete." -ForegroundColor Green
}

function Apply-SystemTweaks {
    Write-Host "`n Applying privacy and feature tweaks..." -ForegroundColor Magenta

    # Disable Cortana
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" -Name "AllowCortana" -Value 0 -Type DWord -Force

    # Disable web search
    Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search" -Name "BingSearchEnabled" -Value 0 -Force
    Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search" -Name "CortanaConsent" -Value 0 -Force

    # Disable telemetry
    New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Force | Out-Null
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Name "AllowTelemetry" -Value 0 -Type DWord -Force

    # Disable feedback prompts
    New-Item -Path "HKCU:\Software\Microsoft\Siuf\Rules" -Force | Out-Null
    Set-ItemProperty -Path "HKCU:\Software\Microsoft\Siuf\Rules" -Name "NumberOfSIUFInPeriod" -Value 0 -Type DWord -Force

    # Disable optional features
    Disable-WindowsOptionalFeature -FeatureName "Internet-Explorer-Optional-amd64" -Online -NoRestart
    Disable-WindowsOptionalFeature -FeatureName "Printing-XPSServices-Features" -Online -NoRestart

    Write-Host "`n System tweaks complete." -ForegroundColor Green
}

switch ($choice) {
    "1" {
        Remove-BloatApps
        Apply-SystemTweaks
    }
    "2" {
        Remove-BloatApps
    }
    "3" {
        Apply-SystemTweaks
    }
    Default {
        Write-Host "`n Invalid option. Exiting." -ForegroundColor Red
    }
}

Write-Host "`n All done. Restart your PC to apply changes." -ForegroundColor Cyan
