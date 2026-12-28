[CmdletBinding()]
param(
    [ValidateRange(1,365)][int]$WarningDays = 30
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '../modules/LiveNotifications.psm1') -Force
$result = Invoke-SpnLiveNotifications -WarningDays $WarningDays
Write-Host "Live expiry notification run completed."
Write-Host "Credentials checked: $($result.CredentialsChecked)"
Write-Host "Expired: $($result.Expired)"
Write-Host "Expiring soon: $($result.ExpiringSoon)"
Write-Host "Healthy: $($result.Healthy)"
Write-Host "Alerts: $($result.Alerts)"
Write-Host "Channels sent: $($result.ChannelsSent -join ', ')"
Write-Host "No credentials were created, changed, or deleted."
