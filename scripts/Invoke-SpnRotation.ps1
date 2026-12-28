[CmdletBinding()]
param(
    [ValidateSet('Mock')]
    [string]$Mode = 'Mock',
    [string]$ConfigPath = './config/sample-config.json',
    [string]$OutputPath = './out'
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$config = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json
if ($Mode -ne 'Mock' -or $config.mode -ne 'Mock') {
    throw 'Only Mock mode is implemented. Live mode is intentionally unavailable.'
}
New-Item -ItemType Directory -Path $OutputPath -Force | Out-Null
$now = [DateTimeOffset]::UtcNow
$inventory = @(
    [pscustomobject]@{ ApplicationName='sample-api'; CredentialId='sample-key-a'; CreatedAt=$now.AddDays(-155); ExpiresAt=$now.AddDays(25) },
    [pscustomobject]@{ ApplicationName='sample-worker'; CredentialId='sample-key-b'; CreatedAt=$now.AddDays(-350); ExpiresAt=$now.AddDays(15) },
    [pscustomobject]@{ ApplicationName='sample-reporting'; CredentialId='sample-key-c'; CreatedAt=$now.AddDays(-60); ExpiresAt=$now.AddDays(305) }
)
$report = foreach ($item in $inventory) {
    $remaining = [math]::Floor(($item.ExpiresAt - $now).TotalDays)
    $status = if ($remaining -lt 0) { 'Expired' } elseif ($remaining -le 30) { 'ExpiringSoon' } else { 'Healthy' }
    [pscustomobject]@{
        ApplicationName=$item.ApplicationName
        CredentialId=$item.CredentialId
        CreatedAtUtc=$item.CreatedAt.ToString('o')
        ExpiresAtUtc=$item.ExpiresAt.ToString('o')
        DaysRemaining=$remaining
        Status=$status
    }
}
$csvPath = Join-Path $OutputPath 'expiry-report.csv'
$jsonPath = Join-Path $OutputPath 'audit.jsonl'
$report | Export-Csv -LiteralPath $csvPath -NoTypeInformation
$event = [ordered]@{
    timestampUtc=[DateTimeOffset]::UtcNow.ToString('o')
    event='mock_inventory_report_generated'
    mode='Mock'
    itemCount=@($report).Count
    report='expiry-report.csv'
}
$event | ConvertTo-Json -Compress | Add-Content -LiteralPath $jsonPath
Import-Module (Join-Path $PSScriptRoot '../modules/MockNotifications.psm1') -Force
$notification = New-MockNotificationBundle -Report $report -OutputPath $OutputPath -GeneratedAtUtc $now
Write-Host "Email preview created: $($notification.EmailPreviewPath)"
Write-Host "Teams card preview created: $($notification.TeamsPreviewPath)"
Write-Host "Notification delivery status: $($notification.DeliveryMode) (nothing sent)"
Write-Host "Mock report created: $csvPath"
Write-Host "Audit log updated: $jsonPath"
Write-Host "Processed $(@($report).Count) synthetic credentials. No Azure calls were made."