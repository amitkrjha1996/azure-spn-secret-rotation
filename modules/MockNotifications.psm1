Set-StrictMode -Version Latest

function New-MockNotificationBundle {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object[]]$Report,
        [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$OutputPath,
        [datetimeoffset]$GeneratedAtUtc = [DateTimeOffset]::UtcNow
    )
    $alerts = @($Report | Where-Object { $_.Status -in @('Expired', 'ExpiringSoon') } | Sort-Object DaysRemaining, ApplicationName)
    $summary = [pscustomobject]@{
        GeneratedAtUtc = $GeneratedAtUtc.ToString('o')
        Mode = 'Mock'
        TotalCredentials = @($Report).Count
        Expired = @($Report | Where-Object Status -eq 'Expired').Count
        ExpiringSoon = @($Report | Where-Object Status -eq 'ExpiringSoon').Count
        Healthy = @($Report | Where-Object Status -eq 'Healthy').Count
        Alerts = $alerts
    }
    New-Item -ItemType Directory -Path $OutputPath -Force | Out-Null

    $lines = @(
        'Subject: [MOCK] Azure service principal credential expiry summary'
        'To: [not configured]'
        ''
        'This is a simulated notification. No email was sent.'
        "Generated (UTC): $($summary.GeneratedAtUtc)"
        "Credentials checked: $($summary.TotalCredentials)"
        "Expired: $($summary.Expired)"
        "Expiring soon: $($summary.ExpiringSoon)"
        "Healthy: $($summary.Healthy)"
        ''
        'Credentials requiring attention:'
    )
    if ($alerts.Count -eq 0) {
        $lines += '- None'
    } else {
        foreach ($item in $alerts) {
            $lines += "- $($item.ApplicationName): $($item.Status), $($item.DaysRemaining) day(s) remaining (credential reference: $($item.CredentialId))"
        }
    }
    $emailPath = Join-Path $OutputPath 'notification-email-preview.txt'
    Set-Content -LiteralPath $emailPath -Value $lines -Encoding utf8

    $card = [ordered]@{
        type = 'message'
        attachments = @(
            [ordered]@{
                contentType = 'application/vnd.microsoft.card.adaptive'
                content = [ordered]@{
                    '$schema' = 'https://adaptivecards.io/schemas/adaptive-card.json'
                    type = 'AdaptiveCard'
                    version = '1.4'
                    body = @(
                        [ordered]@{ type='TextBlock'; size='Large'; weight='Bolder'; text='SPN credential expiry summary (MOCK)' },
                        [ordered]@{ type='TextBlock'; text="Checked: $($summary.TotalCredentials) | Expired: $($summary.Expired) | Expiring soon: $($summary.ExpiringSoon)"; wrap=$true },
                        [ordered]@{ type='TextBlock'; text='No Teams message was sent. This is a local preview only.'; wrap=$true; isSubtle=$true }
                    )
                }
            }
        )
    }
    $teamsPath = Join-Path $OutputPath 'teams-card-preview.json'
    $card | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $teamsPath -Encoding utf8

    $delivery = [ordered]@{
        timestampUtc = $GeneratedAtUtc.ToString('o')
        mode = 'Mock'
        event = 'notification_previews_generated'
        email = 'preview_only_not_sent'
        teams = 'preview_only_not_sent'
        alertCount = $alerts.Count
        credentialValuesIncluded = $false
    }
    $deliveryPath = Join-Path $OutputPath 'notification-delivery.json'
    $delivery | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $deliveryPath -Encoding utf8

    [pscustomobject]@{
        EmailPreviewPath = $emailPath
        TeamsPreviewPath = $teamsPath
        DeliveryStatusPath = $deliveryPath
        AlertCount = $alerts.Count
        DeliveryMode = 'PreviewOnly'
    }
}

Export-ModuleMember -Function New-MockNotificationBundle
